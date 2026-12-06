import json
from datetime import datetime, timedelta, timezone
from io import BytesIO

import transcribe_worker as worker


def test_probe_lists_every_model_as_available(monkeypatch):
    def http(request, timeout):
        return BytesIO(b'{"data": [{"id": "loaded", "loaded": true}, '
                       b'{"id": "off", "loaded": false}, {"id": "openai"}]}')
    monkeypatch.setattr(worker, "urlopen", http)
    result = worker.probe_connection("https://studio/v1/", "secret")
    assert result.get("available") == ["loaded", "off", "openai"]
    assert result["loaded"] == ["loaded", "openai"]


def _host_file(vault, name, last_seen):
    path = vault / "_system/workers" / (name + ".json")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"host": name, "last_seen": last_seen.isoformat(),
                                "whisper_models": [], "connections": {}}))
    return path


def test_heartbeat_prunes_host_files_older_than_seven_days(tmp_path, monkeypatch):
    monkeypatch.setattr(worker.Path, "home", lambda: tmp_path)
    now = datetime(2026, 12, 6, 12, tzinfo=timezone.utc)
    old = _host_file(tmp_path, "old-mac", now - timedelta(days=8))
    recent = _host_file(tmp_path, "recent-mac", now - timedelta(days=6))
    own = _host_file(tmp_path, "own-mac", now - timedelta(days=9))
    worker.write_heartbeat(tmp_path, {}, {}, tmp_path / "state.json", now,
                           lambda: "own-mac", lambda base, key: {})
    assert not old.exists()
    assert recent.exists()
    assert own.exists()
    assert json.loads(own.read_text())["last_seen"] == now.isoformat()
