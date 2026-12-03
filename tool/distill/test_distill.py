import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_dataset import split
from common import score


def test_split_holds_out_newest_and_keeps_check_apart():
    days = [f"2026-01-{d:02d}" for d in range(1, 31)]
    check = {"2026-01-30", "2026-01-05", "2025-12-31"}
    held, chk = split(days, check, holdout=5)
    assert held == {"2026-01-25", "2026-01-26", "2026-01-27", "2026-01-28", "2026-01-29"}
    assert chk == {"2026-01-30", "2026-01-05"} and not held & chk


def test_score_counts_found_invented_and_bad_json():
    gold = [{"surface": "Катю"}, {"surface": "IADE"}, {"surface": "Lisbon"}]
    lines = {1: "Встретил Катю в IADE", 2: "ok"}
    reply = json.dumps({"mentions": [{"surface": "Катю", "line": 1}, {"surface": "IADE", "line": 1},
                                     {"surface": "Berlin", "line": 1}, {"surface": "ok", "line": 9}]})
    s = score(gold, reply, lines)
    assert (s["found"], s["kept"], s["invented"], s["matched"], s["valid_json"]) == (2, 2, 2, 2, True)
    assert score(gold, "not json", lines)["valid_json"] is False
