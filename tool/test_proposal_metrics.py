import json
import subprocess
import sys

import proposal_metrics as pm


def _row(at, decision, entity, context=None, **extra):
    return {
        "at": at,
        "decision": decision,
        "surface": "review",
        "entity": entity,
        "note": "",
        "context": context or [],
        **extra,
    }


def _rows():
    return [
        _row("2026-01-05T09:00:00Z", "shown", "proposed:alpha"),
        _row("2026-01-05T09:10:00Z", "shown", "proposed:alpha"),  # duplicate key
        _row("2026-01-06T09:00:00Z", "accept", "proposed:alpha",
             ["type:page", "src:manual"]),
        _row("2026-01-06T10:00:00Z", "accept", "proposed:alpha",
             ["type:page", "src:manual"]),  # distinct count, row attribution
        _row("2026-01-07T09:00:00Z", "reject", "proposed:beta"),
        _row("2026-01-12T09:00:00Z", "shown", "proposed:gamma"),
        _row("2026-01-13T09:00:00Z", "accept", "proposed:gamma",
             ["type:note", "src:import", "src:manual"]),
        _row("2026-01-13T10:00:00Z", "reject", "proposed:delta"),
        _row("2026-01-13T11:00:00Z", "shown", "ordinary:entity"),
    ]


def test_metrics_weekly_counts_and_attribution():
    assert pm.metrics(_rows()) == [
        {
            "week": "2026-W02",
            "shown": 1,
            "accepted": 1,
            "rejected": 1,
            "decided": 2,
            "pending": 0,
            "accept_rate": 0.5,
            "pages": 1,
            "by_source": {"manual": 2},
        },
        {
            "week": "2026-W03",
            "shown": 1,
            "accepted": 1,
            "rejected": 1,
            "decided": 2,
            "pending": 0,
            "accept_rate": 0.5,
            "pages": 1,
            "by_source": {"import": 1, "manual": 1},
        },
    ]


def test_load_skips_broken_lines_and_non_proposals(tmp_path):
    ledger = tmp_path / "_system" / "enrich" / "feedback"
    ledger.mkdir(parents=True)
    (ledger / "one.jsonl").write_text(
        json.dumps(_row("2026-01-05T09:00:00Z", "shown", "proposed:a"))
        + "\nnot json\n"
        + json.dumps(_row("2026-01-05T09:00:00Z", "shown", "ordinary:a"))
        + "\n",
        encoding="utf-8",
    )
    (ledger / "two.jsonl").write_text(
        json.dumps(_row("2026-01-06T09:00:00Z", "reject", "proposed:b")) + "\n",
        encoding="utf-8",
    )

    assert pm.metrics(pm.load(tmp_path)) == [
        {
            "week": "2026-W02",
            "shown": 1,
            "accepted": 0,
            "rejected": 1,
            "decided": 1,
            "pending": 1,
            "accept_rate": 0.0,
            "pages": 0,
            "by_source": {},
        }
    ]


def test_accept_rate_is_none_without_decisions():
    assert pm.metrics([_row("2026-01-05T09:00:00Z", "shown", "proposed:a")]) == [
        {
            "week": "2026-W02",
            "shown": 1,
            "accepted": 0,
            "rejected": 0,
            "decided": 0,
            "pending": 1,
            "accept_rate": None,
            "pages": 0,
            "by_source": {},
        }
    ]


def test_cli_json_output(tmp_path):
    ledger = tmp_path / "_system" / "enrich" / "feedback"
    ledger.mkdir(parents=True)
    (ledger / "feedback.jsonl").write_text(
        json.dumps(_row("2026-01-12T09:00:00Z", "accept", "proposed:a",
                        ["type:page", "src:voice"])) + "\n",
        encoding="utf-8",
    )
    result = subprocess.run(
        [sys.executable, str(pm.__file__), str(tmp_path), "--json"],
        check=True,
        capture_output=True,
        text=True,
    )
    assert json.loads(result.stdout) == [
        {
            "week": "2026-W03",
            "shown": 0,
            "accepted": 1,
            "rejected": 0,
            "decided": 1,
            "pending": 0,
            "accept_rate": 1.0,
            "pages": 1,
            "by_source": {"voice": 1},
        }
    ]


def test_load_reads_shown_folder(tmp_path):
    shown = tmp_path / "_system" / "enrich" / "shown"
    shown.mkdir(parents=True)
    (shown / "dev.jsonl").write_text(
        json.dumps(_row("2026-01-05T09:00:00Z", "shown", "proposed:a")) + "\n",
        encoding="utf-8",
    )
    assert pm.metrics(pm.load(tmp_path))[0]["shown"] == 1


def test_undecided_shown_proposals_are_pending_not_hidden():
    rows = [_row(f"2026-01-05T09:{i:02d}:00Z", "shown", f"proposed:p{i}") for i in range(10)]
    rows += [_row("2026-01-06T09:00:00Z", "accept", "proposed:p0"),
             _row("2026-01-06T09:01:00Z", "reject", "proposed:p1")]
    [week] = pm.metrics(rows)
    assert (week["shown"], week["decided"], week["pending"]) == (10, 2, 8)
    assert "50.0% of 2 decided" in pm.render([week])
