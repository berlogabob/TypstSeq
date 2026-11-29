"""W44.28: sort link targets that have no page into kinds, one small task each.

python3 -I tool/plain_names.py VAULT [--csv OUT]   prints refs per kind.
"""
import csv
import difflib
import os
import re
import sys
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dead_link_repair as repair  # noqa: E402
import dead_links  # noqa: E402

# Order is the task order: each kind is one W44.28 sub-task.
KINDS = ["code", "same_name", "journal_date", "junk", "damaged", "iade_assets", "similar", "name_like", "topic"]
CODE = re.compile(r'["$=<>{}`\\%;]|==|!=|\*/')
JOURNAL = re.compile(r"\d{4}[-_]\d{1,2}[-_]\d{1,2}( (Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)?")
NAME = re.compile(r"[A-ZА-ЯЁ][\w'’.-]+( [A-ZА-ЯЁ][\w'’.-]+){1,3}")


def norm(text):
    return re.sub(r"[\W_]+", " ", unicodedata.normalize("NFKC", text)).casefold().strip()


def kind(name, similar=""):
    if "\n" in name or "]]" in name or "[[" in name or len(name) > 80:
        return "damaged"
    if name.startswith(("IADE/", "_assets/")) or re.search(r"\.(pdf|png|jpe?g|pptx|docx|zip)$", name, re.I):
        return "iade_assets"
    if JOURNAL.fullmatch(name):
        return "journal_date"
    if CODE.search(name):
        return "code"
    if re.fullmatch(r"[\W_]*", name) or "email protected" in name:
        return "junk"
    if similar and norm(name) == norm(similar):
        return "same_name"
    if similar:
        return "similar"
    if NAME.fullmatch(name):
        return "name_like"
    return "topic"


def rows(index, read_text):
    plan = repair.plan_repairs(index, read_text)
    sample = {}
    for p in index.get("problems", []):
        if p.get("code") == "broken-link":
            sample.setdefault(p["message"][len(repair.MARKER):], p["subject"])
    titles = {}
    for n in index.get("notes", []):
        for t in [n.get("title") or "", *(n.get("aliases") or [])]:
            if t:
                titles.setdefault(t.casefold(), n.get("title") or t)
    keys = list(titles)
    out = []
    for group in ("plain_name", "namespace"):
        for name, refs in plan["left"].get(group, {}).items():
            close = difflib.get_close_matches(name.casefold(), keys, n=1, cutoff=0.8)
            similar = titles[close[0]] if close else ""
            out.append({"name": name, "refs": refs, "kind": kind(name, similar),
                        "sample_note": sample.get(name, ""), "similar_page": similar, "create": ""})
    out.sort(key=lambda r: (KINDS.index(r["kind"]), -r["refs"], r["name"].casefold()))
    return out


def plan_literal(index, read_text, kinds):
    """Each link whose target is of one of [kinds] becomes the literal `[[label]]`
    it was imported from (code like `[[ "$STATUS" == "1" ]]`, not a page)."""
    targets = {r["name"] for r in rows(index, read_text) if r["kind"] in kinds}
    repairs, seen = [], set()
    for p in index.get("problems", []):
        target = p.get("message", "")[len(repair.MARKER):]
        path = p.get("subject", "")
        if p.get("code") != "broken-link" or target not in targets or path.startswith("projects/thesis/"):
            continue
        for call, label in repair._calls(read_text(path), target):
            if (path, call) not in seen:
                seen.add((path, call))
                repairs.append({"path": path, "old": call, "new": "\\[\\[" + label + "\\]\\]", "group": "literal"})
    return {"repairs": repairs, "left": {}}


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("vault")
    parser.add_argument("--csv")
    parser.add_argument("--literal", help="comma list of kinds to turn back into literal [[text]]")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--real", action="store_true")
    parser.add_argument("--backup")
    args = parser.parse_args(argv)
    index = dead_links.load_index(os.path.join(args.vault, "_index", "index.json"))

    def read_text(rel):
        with open(os.path.join(args.vault, rel), encoding="utf-8") as fh:
            return fh.read()

    if args.literal:
        if args.apply and ("/Nextcloud/" in os.path.realpath(args.vault) + "/" and not args.real or not args.backup):
            print("--apply needs --backup, and --real for the real vault", file=sys.stderr)
            return 2
        plan = plan_literal(index, read_text, args.literal.split(","))
        for r in plan["repairs"][:8]:
            print(f"{r['path'][:50]}: {r['old'][:70]} -> {r['new'][:70]}")
        print(repair.apply_repairs(args.vault, plan, args.backup or os.devnull, write=args.apply))
        return 0
    found = rows(index, read_text)
    for k in KINDS:
        sel = [r for r in found if r["kind"] == k]
        print(f"{k:<13} names {len(sel):>4} refs {sum(r['refs'] for r in sel):>4}")
    if args.csv:
        with open(args.csv, "w", newline="", encoding="utf-8") as fh:
            writer = csv.DictWriter(fh, fieldnames=list(found[0]) if found else ["name"])
            writer.writeheader()
            writer.writerows(found)
        os.chmod(args.csv, 0o600)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
