import json, os, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import shadow_rerank as sr


def fake_vault(root):
    (root / "_index").mkdir(); (root / "daily/2026/12").mkdir(parents=True); (root / "_system/enrich/mentions/daily/2026/12").mkdir(parents=True)
    notes = [{"id": "ana-a", "title": "Ana Silva", "aliases": []}, {"id": "ana-b", "title": "Ana Costa", "aliases": []}, {"id": "bob", "title": "Bob", "aliases": []}]
    (root / "_index/index.json").write_text(json.dumps({"notes": notes}))
    (root / "daily/2026/12/2026-12-01.typ").write_text("= Day\nMet Ana at the lab\n")
    (root / "_system/enrich/mentions/daily/2026/12/2026-12-01.json").write_text(json.dumps({"mentions": [
        {"surface": "Ana", "line": 2, "entity": "ana-a"}, {"surface": "Bob", "line": 2, "entity": "bob"}]}))


def snapshot(root):
    return {str(p): (p.stat().st_mtime_ns, p.read_bytes()) for p in root.rglob("*.typ")}


def test_shadow_records_only_and_no_typ_change(tmp_path, monkeypatch):
    fake_vault(tmp_path)
    before = snapshot(tmp_path)
    # the stub prefers the document containing "Costa", so the pick differs from the resolver's ana-a
    monkeypatch.setattr(sr, "rerank", lambda url, q, docs: {i: (1.0 if "Costa" in d else 0.1) for i, d in enumerate(docs)})
    rows = sr.run(tmp_path, "http://stub", "2026-12-03")
    out = tmp_path / "_system/heal/shadow/2026-12-03.jsonl"
    written = [json.loads(l) for l in out.read_text().splitlines()]
    assert len(rows) == len(written) == 1  # "Bob" has one candidate: skipped
    r = written[0]
    assert (r["tier"], r["status"], r["edits"], r["evidence"]["rerank"], r["evidence"]["agree"]) == (0, "proposed", [], "ana-b", False)
    assert snapshot(tmp_path) == before
    assert not list((tmp_path / "_system/heal").glob("*.jsonl"))  # outside the Dart ledger's read path
