#!/usr/bin/env python3
"""Which Studio model writes the best European Portuguese for phrase notes.

    python3 tool/championship/lang_bench/bench.py <model id> [<model id> ...] [--limit N]   # appends to results.jsonl
    python3 tool/championship/lang_bench/bench.py --report                                  # table from results.jsonl
    --ptlist    add a pt-PT word list to the phrase prompts (to_pt, fix only); rows are labelled <model>+ptlist
    --glossary  Hy-MT3 model-card terminology prompt with glossary pairs; rows are labelled <model>+glossary
Both flags are off by default so old rows stay comparable.

Each model is loaded at the worker's context (tool/championship/model_bench/studio_load.py) and runs data.jsonl through the
worker's own calls: phrase_notes.to_portuguese / correct and transcribe_worker.translate. Scores are automatic:
- to_pt   sim = word similarity to the course line; must = share of expected pt-PT forms present;
          br = Brazilian forms found (fixed list below).
- fix     fixed = share of planted errors corrected; kept = similarity to the correct line (over-editing lowers it).
- from_pt sim to the reference translation (characters for ru, words for en).
A window whose reply is not usable JSON is counted (bad) and its lines are asked again one by one.
"""
import difflib, json, os, re, subprocess, sys, time, unicodedata, urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
import phrase_notes  # noqa: E402
import transcribe_worker as worker  # noqa: E402

RESULTS = HERE / "results.jsonl"
WINDOW = 10
BRAZILIAN = phrase_notes.BRAZILIAN


def words(text):
    return re.findall(r"[\w'-]+", unicodedata.normalize("NFC", text.lower()))


def sim(a, b, chars=False):
    a, b = (" ".join(words(a)), " ".join(words(b))) if chars else (words(a), words(b))
    return round(difflib.SequenceMatcher(None, a, b).ratio(), 3)


def has(term, text):
    return f" {' '.join(words(term))} " in f" {' '.join(words(text))} "


def score(item, out):
    if item["task"] == "to_pt":
        must = item["must"]
        return {"sim": sim(out, item["ref"]), "br": len(BRAZILIAN.findall(out.lower())),
                "must": round(sum(has(term, out) for term in must) / len(must), 3) if must else None}
    if item["task"] == "fix":
        errors = item["errors"]
        return {"kept": sim(out, item["ref"]), "br": len(BRAZILIAN.findall(out.lower())),
                "fixed": round(sum(has(right, out) and not has(wrong, out) for wrong, right in errors) / len(errors), 3)
                if errors else None}
    return {"sim": sim(out, item["ref"], chars=item["target"] == "ru")}


PT_LIST = phrase_notes.PT_LIST  # the worker ships the list now; the default run removes it to stay comparable
# (en, ru, pt) term triples; the model card lists them as "<source> translates to <target>" before the instruction.
GLOSSARY = [("mobile phone", "мобильный телефон", "telemóvel"), ("breakfast", "завтрак", "pequeno-almoço"),
            ("bathroom", "ванная", "casa de banho")]


def ptlist_chat(chat, keep=True):
    def wrapped(messages, json_mode=False):
        text = messages[0]["content"].replace(PT_LIST, "")
        first = {**messages[0], "content": text + (PT_LIST if keep else "")}
        return chat([first, *messages[1:]], json_mode=json_mode)
    return wrapped


def hy_mt_prompt(text, target, source=None):
    target_name = {"pt": "European Portuguese", "ru": "Russian", "en": "English"}[target]
    if source:  # terminology prompt of the Hy-MT3 model card
        col = {"en": 0, "ru": 1, "pt": 2}
        pairs = "".join(f"{term[col[source]]} translates to {term[col[target]]}\n" for term in GLOSSARY)
        return (f"Reference the following translations:\n{pairs}\nTranslate the following text into {target_name}. "
                f"Note that you must ONLY output the translated result without any additional explanation:\n\n{text}")
    return (f"Translate the following text into {target_name}. Note that you should only output the translated result "
            f"without any additional explanation:\n\n{text}")


def hy_mt_chat(model, glossary=False):
    provider = json.load(open(os.path.expanduser("~/.pi/agent/models.json"), encoding="utf-8"))["providers"]["studio"]
    base = provider["baseUrl"].rstrip("/")
    headers = {"Authorization": "Bearer " + provider["apiKey"], "Content-Type": "application/json"}
    is_30b = "30b-a3b" in model.lower()

    def call(lines, target, source=None):
        outputs = []
        for line in lines:
            body = {"model": model, "messages": [{"role": "user", "content": hy_mt_prompt(line, target, source if glossary else None)}],
                    "max_tokens": 512, "temperature": 0.7,
                    "top_p": 1.0 if is_30b else 0.6,
                    "repetition_penalty": 1.0 if is_30b else 1.05}
            if not is_30b:
                body["top_k"] = 20
            request = urllib.request.Request(base + "/chat/completions", data=json.dumps(body).encode("utf-8"),
                                             headers=headers)
            response = json.load(urllib.request.urlopen(request, timeout=900))
            output = response["choices"][0]["message"]["content"].strip()
            if not output:
                raise ValueError("empty Hy-MT reply")
            outputs.append(output)
        return outputs

    return call


def run_window(call, items):
    """[(item, output or None, seconds per line, error)]; a failed window is retried line by line."""
    started = time.monotonic()
    try:
        outs = call([item["src"] for item in items])
        each = (time.monotonic() - started) / len(items)
        return [(item, out, each, None) for item, out in zip(items, outs)], 0
    except (ValueError, OSError, KeyError) as error:
        if len(items) == 1:
            return [(items[0], None, time.monotonic() - started, str(error)[:200])], 1
    rows = []
    for item in items:
        rows += run_window(call, [item])[0]
    return rows, 1


def run_model(model, data, ptlist=False, glossary=False):
    started = time.monotonic()
    load = subprocess.run([sys.executable, str(HERE.parent / "model_bench/studio_load.py"), model,
                           str(worker.LLM_CONTEXT)], capture_output=True, text=True, timeout=1200)
    label = model + ("+ptlist" if ptlist else "") + ("+glossary" if glossary else "")
    meta = {"model": label, "load_s": round(time.monotonic() - started, 1), "bad_windows": 0}
    if load.returncode != 0:
        return [{**meta, "load_error": (load.stderr or load.stdout).strip()[:300]}]
    settings = {"tasks": {"translate": {"model": model}}}
    is_hy_mt = "hy-mt" in model.lower()
    if is_hy_mt:
        hy_call = hy_mt_chat(model, glossary)
    else:
        _, chat = worker.llm_chat(settings)
        chat = ptlist_chat(chat, ptlist)
    groups = {}
    for item in data:
        groups.setdefault((item["task"], item.get("src_lang") or item.get("target")), []).append(item)
    rows = []
    for (task, lang), items in groups.items():
        if ptlist and task == "from_pt":  # the word list only changes the phrase prompts
            continue
        if is_hy_mt and task == "fix":
            for item in items:
                rows.append({"model": label, "id": item["id"], "task": task, "lang": lang,
                             "out": None, "sec": 0.0, "error": "n/a"})
            print(model, task, lang, len(items), "/", len(items), flush=True)
            continue
        if is_hy_mt:
            target, source = ("pt", lang) if task == "to_pt" else (lang, "pt")
            call = lambda lines, target=target, source=source: hy_call(lines, target, source)
        else:
            call = {"to_pt": lambda lines: phrase_notes.to_portuguese(lines, lang, chat),
                    "fix": lambda lines: phrase_notes.correct(lines, chat)[0],
                    "from_pt": lambda lines: worker.translate(lines, "pt", lang, settings=settings)}[task]
        for first in range(0, len(items), WINDOW):
            done, bad = run_window(call, items[first:first + WINDOW])
            meta["bad_windows"] += bad
            for item, out, seconds, error in done:
                failed = out is None or out == worker.FAILED_TRANSLATION
                rows.append({"model": label, "id": item["id"], "task": task, "lang": lang, "out": out,
                             "sec": round(seconds, 2), "error": error or ("failed" if failed else None),
                             **({} if failed else score(item, out))})
            print(model, task, lang, first + len(done), "/", len(items), flush=True)
    return [meta] + rows


def mean(values):
    values = [value for value in values if value is not None]
    return f"{sum(values) / len(values):.2f}" if values else "-"


def report():
    rows = [json.loads(line) for line in RESULTS.read_text(encoding="utf-8").splitlines()]
    print("| model | to_pt sim | pt-PT forms | Brazilian | errors fixed | fix kept | ->ru | ->en | failed | bad windows "
          "| s/line | load s |\n|---|---|---|---|---|---|---|---|---|---|---|---|")
    for model in dict.fromkeys(row["model"] for row in rows):
        mine = [row for row in rows if row["model"] == model]
        meta = next(row for row in mine if "load_s" in row)
        if "load_error" in meta:
            print(f"| {model} | load failed: {meta['load_error'][:80]} |")
            continue
        items = [row for row in mine if "id" in row]
        pick = lambda task, key, lang=None: mean(row.get(key) for row in items  # noqa: E731
                                                 if row["task"] == task and lang in (None, row["lang"]))
        print(f"| {model} | {pick('to_pt', 'sim')} | {pick('to_pt', 'must')} "
              f"| {sum(row.get('br') or 0 for row in items)} | {pick('fix', 'fixed')} | {pick('fix', 'kept')} "
              f"| {pick('from_pt', 'sim', 'ru')} | {pick('from_pt', 'sim', 'en')} "
              f"| {sum(row['error'] is not None and row['error'] != 'n/a' for row in items)} | {meta['bad_windows']} "
              f"| {mean(row['sec'] for row in items)} | {meta['load_s']} |")


def selfcheck():
    assert hy_mt_prompt("Hello.", "pt") == ("Translate the following text into European Portuguese. Note that you should only output the translated result "
                                               "without any additional explanation:\n\nHello.")
    assert hy_mt_prompt("Olá.", "ru") == ("Translate the following text into Russian. Note that you should only output the translated result "
                                             "without any additional explanation:\n\nOlá.")
    assert PT_LIST in ptlist_chat(lambda messages, json_mode=False: messages[0]["content"])(
        [{"role": "system", "content": "S" + PT_LIST}]) and PT_LIST not in ptlist_chat(
        lambda messages, json_mode=False: messages[0]["content"], False)([{"role": "system", "content": "S" + PT_LIST}]) and hy_mt_prompt("Hi", "pt", "en").startswith(
        "Reference the following translations:\nmobile phone translates to telemóvel\n")
    assert hy_mt_prompt("Olá.", "en") == ("Translate the following text into English. Note that you should only output the translated result "
                                             "without any additional explanation:\n\nOlá.")
    item = {"task": "to_pt", "ref": "Estou a trabalhar num projeto novo.", "must": ["a trabalhar"]}
    assert score(item, item["ref"]) == {"sim": 1.0, "br": 0, "must": 1.0}
    assert score(item, "Estou trabalhando em um projeto novo.")["br"] == 1
    assert score(item, "Estou trabalhando em um projeto novo.")["must"] == 0.0
    assert score({"task": "to_pt", "ref": "x", "must": []}, "Me chamo Alex. Você tem um celular?")["br"] == 3
    fix = {"task": "fix", "ref": "Vim à aula.", "errors": [["a aula", "à aula"]]}
    assert score(fix, "Vim à aula.")["fixed"] == 1.0 and score(fix, "Vim a aula.")["fixed"] == 0.0
    assert score({"task": "from_pt", "target": "ru", "ref": "Хочу, но не могу."}, "Хочу, но не могу")["sim"] == 1.0


if __name__ == "__main__":
    selfcheck()
    args = sys.argv[1:]
    if args == ["--report"]:
        report()
        sys.exit(0)
    ptlist, glossary = "--ptlist" in args, "--glossary" in args
    limit = int(args.pop(args.index("--limit") + 1)) if "--limit" in args else None
    args = [arg for arg in args if arg not in ("--limit", "--ptlist", "--glossary")]
    data = [json.loads(line) for line in (HERE / "data.jsonl").read_text(encoding="utf-8").splitlines()]
    if limit:  # smoke run: the first N items of each task
        seen = {}
        data = [item for item in data if seen.setdefault(item["task"], []).append(1) or len(seen[item["task"]]) <= limit]
    for model in args:
        rows = run_model(model, data, ptlist, glossary)
        with RESULTS.open("a", encoding="utf-8") as stream:
            stream.writelines(json.dumps(row, ensure_ascii=False) + "\n" for row in rows)
