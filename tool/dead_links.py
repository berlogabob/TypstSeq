"""Dead-link classifier: categorize broken note links by cause."""
import argparse
import gzip
import json
import os
import re
import sys

GROUP_ORDER = ["anchor", "md_path", "namespace", "suffix_id", "case_only", "plain_name"]
SUFFIX = re.compile(r'-\d+$')
MARKER = "unresolved link: "


def load_index(path):
    with open(path, "rb") as fh:
        head = fh.read(2)
    opener = gzip.open if head == b"\x1f\x8b" else open
    with opener(path, "rt", encoding="utf-8") as fh:
        return json.load(fh)


def _known(index):
    names, ids = [], []
    for note in index.get("notes", []):
        names += [note["id"], note.get("title") or "", *(note.get("aliases") or [])]
        stem = os.path.basename(note["path"])
        if stem.endswith(".typ"):
            stem = stem[:-4]
        names.append(stem)
        ids.append(note["id"])
    return names, ids


def _classify(target, known, ids):
    if "#" in target:
        return "anchor"
    if target.lower().endswith(".md"):
        return "md_path"
    if "/" in target:
        return "namespace"
    m = SUFFIX.search(target)
    if m and (target.startswith(("md-", "obs-", "lsq-")) or target[:m.start()] in ids):
        return "suffix_id"
    if target.casefold() in known:
        return "case_only"
    return "plain_name"


def classify(index):
    names, ids = _known(index)
    known, ids = {n.casefold() for n in names}, set(ids)
    targets = {}
    for problem in index.get("problems", []):
        if problem.get("code") != "broken-link":
            continue
        msg = problem.get("message", "")
        if not msg.startswith(MARKER):
            continue
        target = msg[len(MARKER):]
        targets[target] = targets.get(target, 0) + 1

    groups = {g: {"refs": 0, "targets": {}} for g in GROUP_ORDER}
    for target, refs in targets.items():
        g = _classify(target, known, ids)
        groups[g]["refs"] += refs
        groups[g]["targets"][target] = refs

    return {
        "total_refs": sum(targets.values()),
        "unique_targets": len(targets),
        "groups": groups,
    }


def main(argv):
    parser = argparse.ArgumentParser()
    parser.add_argument("index")
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--top", type=int, default=10)
    args = parser.parse_args(argv)

    result = classify(load_index(args.index))

    if args.json:
        print(json.dumps(result, ensure_ascii=False))
        return 0

    for group in GROUP_ORDER:
        data = result["groups"][group]
        print(f"{group} {data['refs']} {len(data['targets'])}")
        for target, refs in sorted(data["targets"].items(), key=lambda kv: (-kv[1], kv[0]))[: args.top]:
            print(f"  {refs}  {target}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
