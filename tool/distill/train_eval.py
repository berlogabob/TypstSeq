"""QLoRA one learning-curve point, then eval on the held-out and check days. Runs on the Studio (Unsloth venv), not the Mac.

    python train_eval.py --model unsloth/gemma-4-E2B-it --n 100 --epochs 5 --tag e2b-100 [--data DIR] [--limit-eval N]

Data DIR holds train.jsonl / heldout.jsonl / check.jsonl from build_dataset.py (private, Studio profile only).
Writes DIR/runs/<tag>/metrics.json (numbers only) and outputs.jsonl (raw replies: private, never leaves the Studio).
"""
import argparse, json, os, sys, time
from pathlib import Path

os.environ.setdefault("UNSLOTH_RETURN_LOGITS", "0")
sys.path.insert(0, str(Path(__file__).resolve().parent))
import torch  # noqa: E402
from unsloth import FastModel  # noqa: E402  (before transformers)
from common import score  # noqa: E402


def read(path, limit=None):
    rows = [json.loads(line) for line in open(path, encoding="utf-8")]
    return rows[:limit] if limit else rows


def encode(tok, row, max_len):
    kw = {"enable_thinking": False}
    prompt = tok.apply_chat_template(row["messages"], tokenize=False, add_generation_prompt=True, **kw)
    full = tok.apply_chat_template(row["messages"] + [{"role": "assistant", "content": row["answer"]}], tokenize=False, **kw)
    completion = full[len(prompt):] if full.startswith(prompt) else row["answer"] + tok.eos_token
    p = tok(prompt, add_special_tokens=False)["input_ids"]
    c = tok(completion, add_special_tokens=False)["input_ids"]
    if len(p) + len(c) > max_len:
        return None
    return {"input_ids": p + c, "labels": [-100] * len(p) + c, "attention_mask": [1] * (len(p) + len(c))}


def generate(model, tok, rows, batch, max_new):
    model_tok = tok
    model_tok.padding_side = "left"
    order = sorted(range(len(rows)), key=lambda i: len(rows[i]["messages"][1]["content"]))
    replies, started = [None] * len(rows), time.monotonic()
    for start in range(0, len(order), batch):
        idx = order[start:start + batch]
        prompts = [tok.apply_chat_template(rows[i]["messages"], tokenize=False, add_generation_prompt=True, enable_thinking=False) for i in idx]
        enc = tok(prompts, return_tensors="pt", padding=True, add_special_tokens=False).to("cuda")
        with torch.no_grad():
            out = model.generate(**enc, max_new_tokens=max_new, do_sample=False)
        for i, seq in zip(idx, out):
            replies[i] = tok.decode(seq[enc["input_ids"].shape[1]:], skip_special_tokens=True)
    return replies, time.monotonic() - started


def timed_single(model, tok, rows, max_new):
    tok.padding_side = "left"
    spent = 0.0
    for row in rows:
        prompt = tok.apply_chat_template(row["messages"], tokenize=False, add_generation_prompt=True, enable_thinking=False)
        enc = tok(prompt, return_tensors="pt", add_special_tokens=False).to("cuda")
        torch.cuda.synchronize(); t = time.monotonic()
        with torch.no_grad():
            model.generate(**enc, max_new_tokens=max_new, do_sample=False)
        torch.cuda.synchronize(); spent += time.monotonic() - t
    return spent / len(rows)


def summarize(rows, replies):
    total = {"gold": 0, "found": 0, "kept": 0, "invented": 0, "matched": 0, "valid": 0}
    for row, reply in zip(rows, replies):
        s = score(row["gold"], reply, {int(k): v for k, v in row["lines"].items()})
        for k in ("gold", "found", "kept", "invented", "matched"):
            total[k] += s[k]
        total["valid"] += s["valid_json"]
    n = len(rows)
    return {"days": n, "recall": round(total["found"] / max(total["gold"], 1), 3),
            "precision": round(total["matched"] / max(total["kept"] + total["invented"], 1), 3),
            "valid_json": round(total["valid"] / n, 3), "invented_per_day": round(total["invented"] / n, 2),
            "invented": total["invented"], **{k: total[k] for k in ("gold", "found", "kept")}}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True); ap.add_argument("--n", type=int, required=True)
    ap.add_argument("--epochs", type=float, default=2); ap.add_argument("--tag", required=True)
    ap.add_argument("--data", default=str(Path.home() / "distill")); ap.add_argument("--limit-eval", type=int)
    ap.add_argument("--max-len", type=int, default=4096); ap.add_argument("--lr", type=float, default=2e-4)
    ap.add_argument("--save", action="store_true", help="keep the LoRA adapter in DIR/runs/<tag>/adapter")
    ap.add_argument("--baseline", action="store_true", help="skip training: stock model")
    a = ap.parse_args()
    data, run = Path(a.data), Path(a.data) / "runs" / a.tag
    run.mkdir(parents=True, exist_ok=True)
    model, tok = FastModel.from_pretrained(a.model, max_seq_length=a.max_len, load_in_4bit=True, full_finetuning=False)
    tok = getattr(tok, "tokenizer", tok)
    metrics = {"model": a.model, "n": a.n, "epochs": a.epochs}
    if not a.baseline:
        model = FastModel.get_peft_model(model, finetune_vision_layers=False, finetune_language_layers=True,
                                         finetune_attention_modules=True, finetune_mlp_modules=True,
                                         r=16, lora_alpha=16, lora_dropout=0, bias="none", random_state=7)
        train = [e for e in (encode(tok, r, a.max_len) for r in read(data / "train.jsonl", a.n)) if e]
        metrics["train_examples"] = len(train)
        metrics["train_tokens"] = sum(len(e["input_ids"]) for e in train)
        from transformers import DataCollatorForSeq2Seq, Trainer, TrainingArguments
        from datasets import Dataset
        args = TrainingArguments(output_dir=str(run / "ckpt"), per_device_train_batch_size=2, gradient_accumulation_steps=4,
                                 num_train_epochs=a.epochs, learning_rate=a.lr, lr_scheduler_type="cosine", warmup_ratio=0.05,
                                 logging_steps=5, save_strategy="no", bf16=True, optim="adamw_8bit", weight_decay=0.01,
                                 seed=7, report_to="none", gradient_checkpointing=True, remove_unused_columns=False)
        trainer = Trainer(model=model, args=args, train_dataset=Dataset.from_list(train),
                          data_collator=DataCollatorForSeq2Seq(tok, padding=True, label_pad_token_id=-100))
        t = time.monotonic(); result = trainer.train(); metrics["train_s"] = round(time.monotonic() - t)
        metrics["train_loss"] = round(result.training_loss, 4)
        del trainer
        if a.save:
            model.save_pretrained(str(run / "adapter")); tok.save_pretrained(str(run / "adapter"))
    FastModel.for_inference(model)
    held = read(data / "heldout.jsonl", a.limit_eval); check = read(data / "check.jsonl", a.limit_eval)
    outputs = []
    for name, rows in (("heldout", held), ("check", check)):
        replies, spent = generate(model, tok, rows, 8, 1200)
        metrics[name] = {**summarize(rows, replies), "batch_s_per_day": round(spent / len(rows), 2)}
        outputs += [{"set": name, "note": r["note"], "reply": x} for r, x in zip(rows, replies)]
    metrics["single_s_per_day"] = round(timed_single(model, tok, held[:15], 1200), 2)
    (run / "outputs.jsonl").write_text("".join(json.dumps(o, ensure_ascii=False) + "\n" for o in outputs), encoding="utf-8")
    (run / "metrics.json").write_text(json.dumps(metrics, indent=1), encoding="utf-8")
    print("METRICS", json.dumps(metrics))


if __name__ == "__main__":
    main()
