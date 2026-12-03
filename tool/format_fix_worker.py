"""Propose one-line fixes for Typst compile errors without editing notes.

Reads the newest health report, asks the model the user configured under
`tasks.format` of `_system/settings/ai.json` for a one-line fix of each compile
error that has no scripted fix, and writes the proposals to
`_system/format/proposals/`. The app shows a proposal and applies it only when
the user accepts; this worker never edits a note.
"""

import argparse
import hashlib
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

import enrich_worker as enrich
import transcribe_worker as tw

SYSTEM_PROMPT = (
    "You fix one line of a Typst note. Reply only with JSON {\"fix\": \"<the corrected line>\"}. "
    "Change as little as possible. Never add imports, includes, reads or evals."
)
CONTEXT = 3


def propose_fixes(vault, chat=None, limit=5, now=None):
    """Asks the vault's configured model for a one-line fix of each Typst compile
    error that the newest health report (`_system/health/YYYY-MM-DD.json`) lists
    with an int `line` and a str `message` and that has no scripted fix (no other
    issue on the same path with a non-null `fix`). Writes one proposal per note to
    `_system/format/proposals/<sha1 hex of the note path>.json`; returns how many
    it wrote. Never edits a note. `chat(messages) -> (reply, model, connection)`
    defaults to `enrich_worker.make_chat(task, connections)` over `tasks.format`
    of `_system/settings/ai.json`; without a `tasks.format` entry it returns 0
    and never calls chat (nothing leaves the machine unless the user set this up)."""
    vault = Path(vault)
    settings = tw._read_json(tw._settings_path_for(vault / "_system/settings/ai.json"))
    tasks = settings.get("tasks") if isinstance(settings.get("tasks"), dict) else {}
    task = tasks.get("format")
    if not isinstance(task, dict):
        return 0
    if chat is None:
        connections = [c for c in settings.get("connections") or [] if isinstance(c, dict)
                       and isinstance(c.get("id"), str) and isinstance(c.get("url"), str)]
        try:
            chat = enrich.make_chat(task, connections)
        except (ValueError, StopIteration) as error:
            print(f"format: no usable connection in {task.get('priority')}: {error}", file=sys.stderr)
            return 0
    reports = sorted((vault / "_system/health").glob("????-??-??.json"))
    if not reports:
        return 0
    issues = [i for i in tw._read_json(reports[-1]).get("issues") or [] if isinstance(i, dict)]
    scripted = {i.get("path") for i in issues if i.get("fix") is not None}
    when = (now or datetime.now(timezone.utc)).isoformat()
    asked = written = 0
    for issue in issues:
        path, line, message = issue.get("path"), issue.get("line"), issue.get("message")
        if (asked >= limit or issue.get("code") != "typst-compile-error" or not isinstance(path, str)
                or isinstance(line, bool) or not isinstance(line, int) or not isinstance(message, str)
                or path in scripted):
            continue
        note = vault / path
        try:
            text = note.read_text(encoding="utf-8")
        except OSError:
            continue
        lines = text.split("\n")
        if not 1 <= line <= len(lines):
            continue
        sha = enrich.content_sha(text)
        target = vault / "_system/format/proposals" / (hashlib.sha1(path.encode()).hexdigest() + ".json")
        if tw._read_json(target).get("content_sha") == sha:
            continue
        first = max(1, line - CONTEXT)
        numbered = "\n".join(f"{n}: {lines[n - 1]}" for n in range(first, min(len(lines), line + CONTEXT) + 1))
        user = f"Typst error on line {line}: {message}\n\nLines around it:\n{numbered}"
        asked += 1
        try:
            reply, model, _connection = chat([{"role": "system", "content": SYSTEM_PROMPT},
                                              {"role": "user", "content": user}])
            match = re.search(r"\{.*\}", reply, re.S)
            fix = json.loads(match.group(0)).get("fix") if match else None
        except Exception as error:
            print(f"format: {path}: {error}", file=sys.stderr)
            continue
        original = lines[line - 1]
        if not isinstance(fix, str) or not fix.strip() or fix == original or "\n" in fix or "\r" in fix:
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps({"schema": 1, "path": path, "line": line, "original": original,
                                      "fix": fix, "error": message, "model": model,
                                      "content_sha": sha, "at": when}, ensure_ascii=False), encoding="utf-8")
        written += 1
    return written


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--vault", required=True)
    parser.add_argument("--limit", type=int, default=5)
    args = parser.parse_args()
    print(f"format: {propose_fixes(args.vault, limit=args.limit)} proposal(s)")


if __name__ == "__main__":
    main()
