"""Plan conservative repairs for unresolved TyLog note links."""
import os
import re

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


def plan_repairs(index, read_text):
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
