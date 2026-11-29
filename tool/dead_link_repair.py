"""Plan conservative repairs for unresolved TyLog note links."""
import os
import re
import sys

# `python3 -I` drops the script directory from sys.path; the siblings live there.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

MARKER = "unresolved link: "
DATE = re.compile(r"\d{4}-\d{2}-\d{2}\Z")
DEAD_ID = re.compile(r"^(?:md|obs|lsq)-[0-9a-f]+$")
SUFFIX = re.compile(r"-\d+$")


def _escape(value):
    return value.replace("\\", "\\\\").replace('"', '\\"')


def _names(note):
    stem = os.path.basename(note["path"])
    if stem.endswith(".typ"):
        stem = stem[:-4]
    return [note.get("id", ""), note.get("title") or "", *(note.get("aliases") or []), stem]


def _unique(notes, target, fields=None):
    found = {n["id"]: n for n in notes if any(
        value == target for value in (_names(n) if fields is None else fields(n))
    )}
    return next(iter(found.values())) if len(found) == 1 else None


def _calls(text, target):
    # The index holds the decoded target; the file holds its Typst string form.
    prefix = '#tylog.ref-note("' + _escape(target) + '")['
    pos = 0
    while True:
        start = text.find(prefix, pos)
        if start < 0:
            return
        label_start = start + len(prefix)
        depth, i = 1, label_start
        while i < len(text) and depth:
            if text[i] == "\\":
                i += 2
                continue
            if text[i] == "[":
                depth += 1
            elif text[i] == "]":
                depth -= 1
            i += 1
        if depth == 0:
            yield text[start:i], text[label_start:i - 1]
            pos = i
        else:
            return


def _heading(text, heading):
    normalized = re.sub(r"\\(?=[^\w\s])", "", heading).strip()
    for line in text.splitlines():
        match = re.match(r"^=+\s+(.*?)\s*$", line)
        if match and re.sub(r"\\(?=[^\w\s])", "", match.group(1)).strip() == normalized:
            return normalized
    return None


def _count(left, group, target, refs):
    bucket = left.setdefault(group, {})
    bucket[target] = bucket.get(target, 0) + refs


def plan_repairs(index, read_text, id_map=None):
    """`id_map`: dead id -> live id, checked by hand (a page whose id changed)."""
    id_map = id_map or {}
    notes = index.get("notes", [])
    by_path = {n.get("path"): n for n in notes}
    grouped = {}
    for problem in index.get("problems", []):
        message = problem.get("message", "")
        if problem.get("code") == "broken-link" and message.startswith(MARKER):
            key = (problem.get("subject", ""), message[len(MARKER):])
            grouped[key] = grouped.get(key, 0) + 1

    repairs, left, seen = [], {}, set()
    text_cache = {}
    for (path, target), refs in grouped.items():
        if path not in text_cache:
            text_cache[path] = read_text(path)
        content = text_cache[path]
        subject_note = by_path.get(path)
        group, replacement = None, None
        if path.startswith("projects/thesis/"):
            group = "thesis"
        elif target == "":
            group = "empty"
            # Replaced per occurrence because labels determine the new text.
        elif target.startswith("#"):
            group = "anchor"
            heading = _heading(content, target[1:])
            if heading and subject_note:
                replacement = lambda label: f'#tylog.ref-note("{_escape(subject_note["id"])}", heading: "{_escape(heading)}")[{label}]'
        elif "#" in target:
            group = "anchor"
            page, heading_target = target.split("#", 1)
            note = _unique(notes, page)
            # The heading lives in the page the link points at.
            heading = note and _heading(read_text(note["path"]), heading_target)
            if note and heading:
                replacement = lambda label: f'#tylog.ref-note("{_escape(note["id"])}", heading: "{_escape(heading)}")[{label}]'
        elif target.lower().endswith(".md"):
            group = "md_path"
            basename = target.rsplit("/", 1)[-1]
            name = re.sub(r"(?:\.md)+$", "", basename, flags=re.I)
            note = _unique(notes, name, lambda n: [n.get("title") or "", os.path.splitext(os.path.basename(n["path"]))[0], *(n.get("aliases") or [])])
            if note:
                replacement = lambda label: f'#tylog.ref-note("{_escape(note["id"])}")[{label}]'
        elif DATE.fullmatch(target) and not any(target == n.get("id") or target == n.get("title") for n in notes):
            group, replacement = "date", lambda label: f'#tylog.date-ref("{_escape(target)}")[{label}]'
        else:
            match = SUFFIX.search(target)
            if match and any(n.get("id") == target[:match.start()] for n in notes):
                # Not a variant: on the real vault (2026-11-29) all 212 `<id>-N`
                # links name a different page than `<id>` (an X post vs an
                # article), so they are listed, never repointed.
                group = "suffix_id"
            else:
                matches = {n["id"]: n for n in notes if any(v.casefold() == target.casefold() for v in _names(n) if v)}
                if len(matches) == 1:
                    note = next(iter(matches.values()))
                    group, replacement = "case_only", lambda label: f'#tylog.ref-note("{_escape(note["id"])}")[{label}]'
                else:
                    group = "namespace" if "/" in target else "dead_id" if DEAD_ID.fullmatch(target) else "plain_name"
                    live = id_map.get(target)
                    if group == "dead_id" and any(n.get("id") == live for n in notes):
                        replacement = lambda label, live=live: f'#tylog.ref-note("{_escape(live)}")[{label}]'

        found_calls = list(_calls(content, target))
        if group == "empty":
            for old, label in found_calls:
                new = label
                if not label:
                    new = ""
                key = (path, old)
                if key not in seen:
                    repairs.append({"path": path, "old": old, "new": new, "group": group})
                    seen.add(key)
            if not found_calls:
                _count(left, group, target, refs)
        elif replacement and found_calls:
            for old, label in found_calls:
                key = (path, old)
                if key not in seen:
                    repairs.append({"path": path, "old": old, "new": replacement(label), "group": group})
                    seen.add(key)
        else:
            _count(left, group, target, refs)
    return {"repairs": repairs, "left": left}


def plan_drops(plan, read_text, groups):
    """Links in `left[group]` for `groups`, removed: a list line that is only the
    link goes away whole, a link inside other text becomes its label."""
    targets = {t for g in groups for t in plan["left"].get(g, {})}
    paths = {}
    for problem in plan.get("_problems", []):
        target = problem["message"][len(MARKER):]
        if target in targets and not problem["subject"].startswith("projects/thesis/"):
            paths.setdefault(problem["subject"], set()).add(target)
    seen = {(r["path"], r["old"]) for r in plan["repairs"]}
    for path, found in sorted(paths.items()):
        text = read_text(path)
        for target in sorted(found):
            for call, label in _calls(text, target):
                for line in text.splitlines(keepends=True):
                    if call in line and re.fullmatch(r"\s*[-+]\s*" + re.escape(call) + r"\s*", line):
                        old, new = line, ""
                        break
                else:
                    old, new = call, label
                if (path, old) not in seen:
                    seen.add((path, old))
                    plan["repairs"].append({"path": path, "old": old, "new": new, "group": "dropped"})
    for g in groups:
        plan["left"].pop(g, None)
    return plan


def apply_repairs(vault, plan, backup_dir, write=False):
    import vault_dedupe

    vault_path = os.path.abspath(vault)
    groups = {}
    for repair in plan.get("repairs", []):
        groups.setdefault(repair["path"], []).append(repair)

    stats = {"files": 0, "replaced": 0, "missing": 0, "skipped_thesis": 0}
    for path, repairs in groups.items():
        if path.startswith("projects/thesis/"):
            stats["skipped_thesis"] += len(repairs)
            continue
        src = os.path.join(vault_path, path)
        with open(src, "r", encoding="utf-8") as fh:
            text = fh.read()
        changed = False
        for repair in repairs:
            old, new = repair["old"], repair["new"]
            n = text.count(old)
            if n == 0:
                stats["missing"] += 1
            else:
                text = text.replace(old, new)
                stats["replaced"] += n
                changed = True
        if changed:
            stats["files"] += 1
            if write:
                vault_dedupe.backup_file(vault, path, backup_dir)
                vault_dedupe.atomic_write(src, text)
    return stats


def main(argv=None):
    import argparse
    import json

    import dead_links
    import vault_dedupe

    parser = argparse.ArgumentParser()
    parser.add_argument("vault")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--backup")
    parser.add_argument("--real", action="store_true")
    parser.add_argument("--json")
    parser.add_argument("--id-map", help="JSON object: dead id -> live id")
    parser.add_argument("--drop-groups", help="comma list of left groups to remove, e.g. suffix_id,dead_id")
    args = parser.parse_args(argv)

    if args.apply and "/Nextcloud/" in os.path.realpath(args.vault) + "/" and not args.real:
        print("refusing to touch the real vault without --real", file=sys.stderr)
        return 2

    if args.apply and not args.backup:
        print("--apply requires --backup", file=sys.stderr)
        return 2

    index = dead_links.load_index(os.path.join(args.vault, "_index", "index.json"))

    def read_text(rel):
        with open(os.path.join(os.path.abspath(args.vault), rel), "r", encoding="utf-8") as fh:
            return fh.read()

    id_map = None
    if args.id_map:
        with open(args.id_map, encoding="utf-8") as fh:
            id_map = json.load(fh)
    plan = plan_repairs(index, read_text, id_map)
    if args.drop_groups:
        plan["_problems"] = [p for p in index.get("problems", []) if p.get("code") == "broken-link" and p.get("message", "").startswith(MARKER)]
        plan_drops(plan, read_text, args.drop_groups.split(","))
        plan.pop("_problems")

    if args.json:
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump(plan, fh, ensure_ascii=False, indent=2)
            fh.write("\n")

    if args.apply:
        try:
            vault_dedupe.require_app_closed()
        except RuntimeError as error:
            print(str(error), file=sys.stderr)
            return 2
        os.makedirs(args.backup, exist_ok=True)
        with open(os.path.join(args.backup, "dead-link-plan.json"), "w", encoding="utf-8") as fh:
            json.dump(plan, fh, ensure_ascii=False, indent=2)
            fh.write("\n")

    counts = {}
    for repair in plan.get("repairs", []):
        counts[repair["group"]] = counts.get(repair["group"], 0) + 1
    for group, n in counts.items():
        print(f"{group} repairs={n}")
    for group, targets in plan["left"].items():
        total = sum(targets.values())
        print(f"left {group}={total}")

    stats = apply_repairs(args.vault, plan, args.backup or os.devnull, write=args.apply)
    print(json.dumps(stats, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
