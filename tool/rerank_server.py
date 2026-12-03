"""Qwen3-Reranker-0.6B behind POST /v1/rerank ({query, documents[, top_n]} -> {results:[{index, relevance_score}]}).
Studio-side, run with the Unsloth venv's site-packages. Device: --device cuda|cpu. Logs counts only."""
import argparse, json, torch
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from transformers import AutoModelForCausalLM, AutoTokenizer

ap = argparse.ArgumentParser(); ap.add_argument("--port", type=int, default=8890); ap.add_argument("--device", default="cuda")
ap.add_argument("--model", default="Qwen/Qwen3-Reranker-0.6B"); a = ap.parse_args()
tok = AutoTokenizer.from_pretrained(a.model, padding_side="left")
dtype = torch.bfloat16 if a.device == "cuda" else torch.float32
model = AutoModelForCausalLM.from_pretrained(a.model, torch_dtype=dtype).to(a.device).eval()
YES, NO = tok.convert_tokens_to_ids("yes"), tok.convert_tokens_to_ids("no")
PRE = '<|im_start|>system\nJudge whether the Document meets the requirements based on the Query and the Instruct provided. Note that the answer can only be "yes" or "no".<|im_end|>\n<|im_start|>user\n'
SUF = "<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n"
INSTR = "Given a mention in a personal note, decide whether the document is the page that mention refers to"


@torch.no_grad()
def score(query, docs):
    texts = [PRE + f"<Instruct>: {INSTR}\n<Query>: {query}\n<Document>: {d}" + SUF for d in docs]
    out = []
    for i in range(0, len(texts), 8):
        enc = tok(texts[i:i + 8], return_tensors="pt", padding=True, truncation=True, max_length=2048).to(a.device)
        logits = model(**enc).logits[:, -1, :]
        out += torch.softmax(torch.stack([logits[:, NO], logits[:, YES]], 1).float(), 1)[:, 1].tolist()
    return out


class H(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path.rstrip("/") not in ("/v1/rerank", "/rerank"):
            self.send_response(404); self.end_headers(); return
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        docs = [d if isinstance(d, str) else d.get("text", "") for d in body["documents"]]
        s = score(body["query"], docs)
        res = sorted(({"index": i, "relevance_score": v} for i, v in enumerate(s)), key=lambda r: -r["relevance_score"])
        data = json.dumps({"model": a.model, "results": res[: body.get("top_n") or len(res)]}).encode()
        self.send_response(200); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(data))); self.end_headers(); self.wfile.write(data)

    def log_message(self, *args):
        pass


print("ready", a.device, flush=True)
ThreadingHTTPServer(("0.0.0.0", a.port), H).serve_forever()
