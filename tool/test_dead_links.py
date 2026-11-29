"""Tests for dead link classification and reporting."""
import gzip
import json
import os
import sys

import pytest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dead_links as dl  # noqa: E402


def sample_index():
    return {
        "notes": [
            {"id": "alpha", "title": "Evaluation", "aliases": ["Alt Name"], "path": "folder/Alpha.typ"},
            {"id": "Foo", "title": "Other", "aliases": [], "path": "Foo.typ"},
            {"id": "gamma", "title": "Gamma", "aliases": ["Third"], "path": "gamma.typ"},
        ],
        "problems": [
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: #Heading"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: a/b.md"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: Page#Sec/x"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: blender/project/x"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: md-abc-2"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: Foo-2"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: Bar-2"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: evaluation"},
            {"code": "broken-link", "subject": "notes/source.typ", "message": "unresolved link: Missing"},
            {"code": "broken-link", "subject": "notes/another.typ", "message": "unresolved link: Missing"},
            {"code": "missing-file", "subject": "notes/source.typ", "message": "unresolved link: Ignored"},
        ],
    }


def test_groups_and_counts():
    result = dl.classify(sample_index())
    assert result == {
        "total_refs": 10,
        "unique_targets": 9,
        "groups": {
            "anchor": {"refs": 2, "targets": {"#Heading": 1, "Page#Sec/x": 1}},
            "md_path": {"refs": 1, "targets": {"a/b.md": 1}},
            "namespace": {"refs": 1, "targets": {"blender/project/x": 1}},
            "suffix_id": {"refs": 2, "targets": {"md-abc-2": 1, "Foo-2": 1}},
            "case_only": {"refs": 1, "targets": {"evaluation": 1}},
            "plain_name": {"refs": 3, "targets": {"Bar-2": 1, "Missing": 2}},
        },
    }


def test_first_match_wins():
    groups = dl.classify(sample_index())["groups"]
    assert groups["md_path"]["targets"]["a/b.md"] == 1
    assert "a/b.md" not in groups["namespace"]["targets"]
    assert groups["anchor"]["targets"]["Page#Sec/x"] == 1


def test_suffix_id_rules():
    groups = dl.classify(sample_index())["groups"]
    assert groups["suffix_id"]["targets"] == {"md-abc-2": 1, "Foo-2": 1}
    assert groups["plain_name"]["targets"]["Bar-2"] == 1


def test_case_only():
    groups = dl.classify(sample_index())["groups"]
    assert groups["case_only"]["targets"] == {"evaluation": 1}


def test_loads_gzip_and_plain(tmp_path):
    data = json.dumps(sample_index()).encode("utf-8")
    gzip_path = tmp_path / "gzip" / "index.json"
    plain_path = tmp_path / "plain" / "index.json"
    gzip_path.parent.mkdir()
    plain_path.parent.mkdir()
    gzip_path.write_bytes(gzip.compress(data))
    plain_path.write_bytes(data)
    expected = dl.classify(sample_index())
    assert dl.classify(dl.load_index(gzip_path)) == expected
    assert dl.classify(dl.load_index(plain_path)) == expected


def test_main_json(tmp_path, capsys):
    path = tmp_path / "index.json"
    path.write_text(json.dumps(sample_index()), encoding="utf-8")
    assert dl.main([str(path), "--json"]) == 0
    assert json.loads(capsys.readouterr().out) == dl.classify(sample_index())
