"""Tests for the format-fix proposal worker; its first wave is test-first."""

from datetime import datetime, timezone
import hashlib
import json
import re

import pytest

import enrich_worker as enrich
import transcribe_worker as tw
import format_fix_worker as worker


CONNECTIONS = [{"id": "studio", "kind": "openai-compatible", "url": "http://studio.invalid/v1"}]


def setup_vault(tmp_path, *, settings=True, priority=None, issues=None, notes=None, date="2026-01-02"):
    notes = notes or {"notes/a.typ": "first\nsecond\nthird\nfourth\nfifth\nsixth\nseventh\neighth\nninth\n"}
    for path, text in notes.items():
        target = tmp_path / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8")
    health = tmp_path / "_system/health"
    health.mkdir(parents=True)
    (health / f"{date}.json").write_text(json.dumps({"issues": issues if issues is not None else [
        {"code": "typst-compile-error", "path": "notes/a.typ", "line": 5, "message": "bad token"}
    ]}), encoding="utf-8")
    if settings:
        path = tmp_path / "_system/settings/ai.json"
        path.parent.mkdir(parents=True)
        task = {"priority": priority or ["studio"]}
        path.write_text(json.dumps({"connections": CONNECTIONS, "tasks": {"format": task}}), encoding="utf-8")
    return tmp_path


def proposal_path(vault, note="notes/a.typ"):
    return vault / "_system/format/proposals" / (hashlib.sha1(note.encode()).hexdigest() + ".json")


def fake_chat(reply='{"fix": "#let x = 1"}', calls=None):
    calls = calls if calls is not None else []

    def chat(messages):
        calls.append(messages)
        return reply, "model-x", "studio"

    return chat


def test_missing_or_unconfigured_settings_never_call_chat(tmp_path):
    setup_vault(tmp_path, settings=False)
    calls = []
    assert worker.propose_fixes(tmp_path, chat=fake_chat(calls=calls)) == 0
    assert calls == []
    assert not (tmp_path / "_system/format").exists()

    settings = tmp_path / "_system/settings/ai.json"
    settings.parent.mkdir(parents=True)
    settings.write_text(json.dumps({"connections": CONNECTIONS, "tasks": {"translate": {"priority": ["studio"]}}}))
    assert worker.propose_fixes(tmp_path, chat=fake_chat(calls=calls)) == 0
    assert calls == []
    assert not (tmp_path / "_system/format").exists()


def test_configured_studio_connection_uses_fake_chat(tmp_path):
    setup_vault(tmp_path)
    calls = []
    assert worker.propose_fixes(tmp_path, chat=fake_chat(calls=calls)) == 1
    assert len(calls) == 1


def test_only_valid_unfixed_existing_note_issues_are_candidates(tmp_path):
    issues = [
        {"code": "typst-compile-error", "path": "notes/a.typ", "line": 5, "message": "bad"},
        {"code": "typst-compile-error", "path": "notes/b.typ", "line": 2},
        {"code": "typst-compile-error", "path": "notes/c.typ", "message": "no line"},
        {"code": "typst-compile-error", "path": "notes/d.typ", "line": 2, "message": "scripted"},
        {"code": "other", "path": "notes/e.typ", "line": 2, "message": "other"},
        {"code": "typst-compile-error", "path": "notes/missing.typ", "line": 2, "message": "gone"},
        {"code": "other", "path": "notes/d.typ", "fix": "script"},
    ]
    setup_vault(tmp_path, issues=issues, notes={f"notes/{name}.typ": "one\ntwo\nthree\nfour\nfive\n" for name in "abcd e".replace(" ", "")})
    calls = []
    worker.propose_fixes(tmp_path, chat=fake_chat(calls=calls))
    assert len(calls) == 1


def test_prompt_contains_only_error_and_numbered_seven_line_context(tmp_path):
    note = "\n".join(f"line {i}" for i in range(1, 21)) + "\n"
    setup_vault(tmp_path, notes={"notes/a.typ": note}, issues=[
        {"code": "typst-compile-error", "path": "notes/a.typ", "line": 10, "message": "unexpected token"}
    ])
    calls = []
    worker.propose_fixes(tmp_path, chat=fake_chat(calls=calls))
    messages = calls[0]
    assert {message["role"] for message in messages} >= {"system", "user"}
    user = next(message["content"] for message in messages if message["role"] == "user")
    assert "unexpected token" in user
    assert all(f"{number}: line {number}" in user for number in range(7, 14))
    # word boundaries: "line 1" is a prefix of "line 10"
    assert not re.search(r"\bline (1|6|14|20)\b", user)


@pytest.mark.parametrize("reply", ["not json", "{}", '{"fix": 3}', '{"fix": "fifth"}', '{"fix": "line\\nbreak"}'])
def test_invalid_or_noop_reply_writes_nothing(tmp_path, reply):
    setup_vault(tmp_path)
    assert worker.propose_fixes(tmp_path, chat=fake_chat(reply)) == 0
    assert not (tmp_path / "_system/format").exists()


@pytest.mark.parametrize("reply", ['{"fix": "#let x = 1"}', '```json\n{"fix": "#let x = 1"}\n```'])
def test_valid_reply_writes_schema_and_uses_supplied_utc_time(tmp_path, reply):
    text = "first\nsecond\nthird\nfourth\nfifth\nsixth\nseventh\neighth\nninth\n"
    setup_vault(tmp_path, notes={"notes/a.typ": text})
    when = datetime(2026, 2, 3, 4, 5, tzinfo=timezone.utc)
    assert worker.propose_fixes(tmp_path, chat=fake_chat(reply), now=when) == 1
    value = json.loads(proposal_path(tmp_path).read_text())
    assert value == {"schema": 1, "path": "notes/a.typ", "line": 5, "original": "fifth",
                     "fix": "#let x = 1", "error": "bad token", "model": "model-x",
                     "content_sha": enrich.content_sha(text), "at": when.isoformat()}


def test_fenced_reply_and_fix_equal_to_original_are_handled(tmp_path):
    setup_vault(tmp_path, notes={"notes/a.typ": "a\nb\nc\nd\noriginal\nf\ng\n"})
    assert worker.propose_fixes(tmp_path, chat=fake_chat('{"fix": "original"}')) == 0
    assert not (tmp_path / "_system/format").exists()


def test_proposals_are_idempotent_but_note_edits_replace_proposal(tmp_path):
    setup_vault(tmp_path)
    calls = []
    chat = fake_chat(calls=calls)
    assert worker.propose_fixes(tmp_path, chat=chat) == 1
    original = proposal_path(tmp_path).read_bytes()
    assert worker.propose_fixes(tmp_path, chat=chat) == 0
    assert len(calls) == 1
    note = tmp_path / "notes/a.typ"
    note.write_text(note.read_text() + "edited\n")
    assert worker.propose_fixes(tmp_path, chat=chat) == 1
    assert len(calls) == 2
    assert proposal_path(tmp_path).read_bytes() != original


def test_limit_caps_chat_calls(tmp_path):
    issues = [{"code": "typst-compile-error", "path": f"notes/{name}.typ", "line": 1, "message": "bad"}
              for name in "abc"]
    setup_vault(tmp_path, issues=issues, notes={f"notes/{name}.typ": "original\n" for name in "abc"})
    calls = []
    worker.propose_fixes(tmp_path, chat=fake_chat(calls=calls), limit=2)
    assert len(calls) == 2


def test_chat_error_skips_note_and_unknown_connection_reports_to_stderr(tmp_path, capsys):
    setup_vault(tmp_path)
    def broken(_messages):
        raise RuntimeError("offline")
    assert worker.propose_fixes(tmp_path, chat=broken) == 0
    assert not (tmp_path / "_system/format").exists()

    path = tmp_path / "_system/settings/ai.json"
    path.write_text(json.dumps({"connections": CONNECTIONS, "tasks": {"format": {"priority": ["gone"]}}}))
    assert worker.propose_fixes(tmp_path) == 0
    assert "gone" in capsys.readouterr().err


def test_note_bytes_and_mtime_are_unchanged(tmp_path):
    setup_vault(tmp_path)
    note = tmp_path / "notes/a.typ"
    before_bytes, before_mtime = note.read_bytes(), note.stat().st_mtime_ns
    worker.propose_fixes(tmp_path, chat=fake_chat())
    assert note.read_bytes() == before_bytes
    assert note.stat().st_mtime_ns == before_mtime


def test_default_timestamp_is_utc(tmp_path):
    setup_vault(tmp_path)
    worker.propose_fixes(tmp_path, chat=fake_chat())
    at = json.loads(proposal_path(tmp_path).read_text())["at"]
    assert datetime.fromisoformat(at).utcoffset().total_seconds() == 0
