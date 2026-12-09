"""Contract tests for thesis_convert's CLI and conversion behavior."""

import hashlib
import importlib.util
import json
import os
import subprocess
import sys
import time
from pathlib import Path

import pytest


SCRIPT = Path(__file__).with_name("thesis_convert.py")
SPEC = importlib.util.spec_from_file_location("thesis_convert", SCRIPT)
thesis_convert = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(thesis_convert)


def run_cli(root, *args):
    return subprocess.run(
        [sys.executable, str(SCRIPT), str(root), *map(str, args)],
        text=True,
        capture_output=True,
    )


def make_thesis(root, files):
    for relpath, content in files.items():
        path = root / relpath
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content.encode())
        os.utime(path, (1_600_000_000, 1_600_000_000))
    subprocess.run(["git", "init", "-q", str(root)], check=True)
    subprocess.run(["git", "-C", str(root), "add", "."], check=True)
    subprocess.run(
        ["git", "-C", str(root), "-c", "user.name=Test", "-c",
         "user.email=test@example.com", "commit", "-qm", "fixture"],
        check=True,
    )
    return root


def tree_hash(root):
    digest = hashlib.sha256()
    for path in sorted(p for p in root.rglob("*") if p.is_file() and ".git" not in p.parts):
        digest.update(path.relative_to(root).as_posix().encode())
        digest.update(path.read_bytes())
    return digest.hexdigest()


@pytest.fixture
def thesis(tmp_path):
    return make_thesis(tmp_path / "thesis", {
        "notes/2024-02-03-Hello_World.typ": "= A \"quoted\" title\nbody\\tail\n",
        "notes/no-heading.typ": "plain note\n",
        "notes/already.typ": "<tylog-note>\nkeep\n",
        "thesis/chapters/03-method-design.typ": "= Methods\nchapter body\n",
        "thesis/chapters/04-done.typ": "#let x = tylog.note\nkeep\n",
        "thesis/main.typ": '#let thesis = thesis.with(title: "My Thesis")\n',
        "thesis/template.typ": "// template\n",
        "unrelated.typ": "untouched\n",
        "notes/readme.md": "untouched\n",
    })


def test_module_exposes_entry_points():
    for fn in (thesis_convert.convert_file, thesis_convert.convert_thesis, thesis_convert.main):
        assert callable(fn)


def test_dry_run_shows_unified_diffs_without_writing(thesis):
    before = tree_hash(thesis)
    result = run_cli(thesis)
    assert result.returncode == 0
    assert "---" in result.stdout and "+++" in result.stdout
    assert "5 files, +" in result.stdout
    assert tree_hash(thesis) == before


def test_notes_header_fields_and_exact_body_preservation(thesis):
    run_cli(thesis, "--apply", "--allow-dirty")
    converted = (thesis / "notes/2024-02-03-Hello_World.typ").read_bytes()
    original = b'= A "quoted" title\nbody\\tail\n'
    header = converted[: converted.index(original)]
    assert b'#import "/_system/tylog.typ" as tylog\n' in header
    expected_mtime = time.strftime("%Y%m%d-%H%M%S", time.localtime(1_600_000_000))
    assert f'id: "{expected_mtime}-hello-world"'.encode() in header
    assert b'title: "A \\"quoted\\" title"' in header
    assert b'date: "2024-02-03"' in header
    assert b'kind: "note"' in header and b'project: "thesis"' in header
    assert converted[len(header):] == original


def test_chapter_main_template_headers_and_skip_rules(thesis):
    run_cli(thesis, "--apply", "--allow-dirty")
    chapter = (thesis / "thesis/chapters/03-method-design.typ").read_bytes()
    assert chapter.startswith(b'#metadata((id: "thesis-ch03-method-design", title: "Methods", kind: "chapter", project: "thesis")) <tylog-note>\n')
    assert chapter.split(b"\n", 1)[1] == b"= Methods\nchapter body\n"
    assert (thesis / "thesis/main.typ").read_text().startswith('#metadata((id: "thesis-main", title: "My Thesis", kind: "thesis", project: "thesis")) <tylog-note>\n')
    assert (thesis / "thesis/template.typ").read_text().startswith('#metadata((id: "thesis-template", title: "Thesis template", kind: "template", project: "thesis")) <tylog-note>\n')
    assert (thesis / "notes/already.typ").read_text() == "<tylog-note>\nkeep\n"
    assert (thesis / "thesis/chapters/04-done.typ").read_text() == "#let x = tylog.note\nkeep\n"
    assert (thesis / "unrelated.typ").read_text() == "untouched\n"
    assert (thesis / "notes/readme.md").read_text() == "untouched\n"


def test_apply_refuses_dirty_repository_unless_allowed(thesis):
    path = thesis / "notes/no-heading.typ"
    path.write_text("dirty\n")
    os.utime(path, (1_600_000_000, 1_600_000_000))  # dirty but not recently written (the idle guard is tested below)
    result = run_cli(thesis, "--apply")
    assert result.returncode == 2
    assert "notes/no-heading.typ" in result.stderr + result.stdout
    allowed = run_cli(thesis, "--apply", "--allow-dirty")
    assert allowed.returncode == 0


def test_apply_refuses_recently_modified_target(thesis):
    path = thesis / "notes/no-heading.typ"
    now = time.time()
    os.utime(path, (now, now))
    result = run_cli(thesis, "--apply", "--allow-dirty")
    assert result.returncode == 3


def test_backup_manifest_and_rollback_restore_every_target(thesis, tmp_path):
    before = {p.relative_to(thesis).as_posix(): p.read_bytes() for p in thesis.rglob("*.typ")}
    backup = tmp_path / "backup"
    result = run_cli(thesis, "--apply", "--backup-dir", backup)
    assert result.returncode == 0
    manifest = json.loads((backup / "manifest.json").read_text())
    assert set(manifest) == {"notes/2024-02-03-Hello_World.typ", "notes/no-heading.typ", "thesis/chapters/03-method-design.typ", "thesis/main.typ", "thesis/template.typ"}
    for relpath, original in before.items():
        if relpath not in manifest:
            continue  # skipped files (unrelated, already converted) are neither backed up nor touched
        assert manifest[relpath] == hashlib.sha256(original).hexdigest()
        assert (backup / relpath).read_bytes() == original
    rollback = run_cli(thesis, "--rollback", backup)
    assert rollback.returncode == 0
    for relpath, original in before.items():
        assert (thesis / relpath).read_bytes() == original


def test_rollback_reports_hash_mismatch(thesis, tmp_path):
    backup = tmp_path / "backup"
    run_cli(thesis, "--apply", "--backup-dir", backup)
    (backup / "notes/no-heading.typ").write_text("corrupt")
    result = run_cli(thesis, "--rollback", backup)
    assert result.returncode != 0
    assert "mismatch" in (result.stdout + result.stderr).lower()


def test_second_apply_is_idempotent(thesis):
    assert run_cli(thesis, "--apply").returncode == 0
    first = tree_hash(thesis)
    assert run_cli(thesis, "--apply").returncode == 0
    assert tree_hash(thesis) == first


def test_title_prefers_document_title_then_unwraps_text_call(tmp_path):
    notes = tmp_path / "notes"
    notes.mkdir()
    doc = notes / "brief.typ"
    doc.write_text('#set document(title: "Brief \\"x\\"", author: "A")\n= 1. Section\n')
    wrapped = notes / "wrapped.typ"
    wrapped.write_text('= #text("Supervisor meeting brief")\n')
    assert b'title: "Brief \\"x\\""' in thesis_convert.convert_file(doc, tmp_path)
    assert b'title: "Supervisor meeting brief"' in thesis_convert.convert_file(wrapped, tmp_path)
