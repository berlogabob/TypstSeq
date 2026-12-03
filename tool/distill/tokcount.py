"""Tokens per character of the held-out inputs for candidate bases (counts only). Runs on the Studio."""
import json, sys
from transformers import AutoTokenizer
rows = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8")][:100]
text = [r["messages"][1]["content"] for r in rows]
chars = sum(map(len, text))
for name in sys.argv[2:]:
    tok = AutoTokenizer.from_pretrained(name)
    n = sum(len(tok(t, add_special_tokens=False)["input_ids"]) for t in text)
    print(name, "vocab", len(tok), "tokens/char", round(n / chars, 3))
