"""Weekly metrics for self-improving proposals."""

import argparse
from collections import Counter
from datetime import datetime
import json
from pathlib import Path


def metrics(rows):
    weeks = {}
    for row in rows:
        if not isinstance(row, dict):
            continue
        entity = row.get("entity")
        if not isinstance(entity, str) or not entity.startswith("proposed:"):
            continue
        try:
            year, week, _ = datetime.fromisoformat(row["at"].replace("Z", "+00:00")).isocalendar()
        except (KeyError, TypeError, ValueError, AttributeError):
            continue
        key = f"{year:04d}-W{week:02d}"
        data = weeks.setdefault(key, {
            "shown": set(), "accepted": set(), "rejected": set(),
            "pages": set(), "by_source": Counter(),
        })
        decision = row.get("decision")
        field = {"shown": "shown", "accept": "accepted", "reject": "rejected"}.get(decision)
        if field:
            data[field].add(entity)
        if decision == "accept":
            context = row.get("context")
            if not isinstance(context, list):
                context = []
            if any(isinstance(item, str) and item.startswith("type:") for item in context):
                data["pages"].add(entity)  # a page is created once, however often it is accepted
            data["by_source"].update(item[4:] for item in context
                                     if isinstance(item, str) and item.startswith("src:"))

    results = []
    for week, data in sorted(weeks.items()):
        shown, accepted, rejected = (len(data[name]) for name in ("shown", "accepted", "rejected"))
        total = accepted + rejected
        decided = data["accepted"] | data["rejected"]
        results.append({
            "week": week, "shown": shown, "accepted": accepted, "rejected": rejected,
            # a shown proposal without a decision yet is pending, not part of the accept rate
            "decided": len(decided), "pending": len(data["shown"] - decided),
            "accept_rate": accepted / total if total else None,
            "pages": len(data["pages"]), "by_source": dict(sorted(data["by_source"].items())),
        })
    return results


def load(vault):
    rows = []
    enrich = Path(vault) / "_system" / "enrich"
    # The app writes decisions to feedback/ and "shown" rows to shown/.
    for path in sorted([*(enrich / "feedback").glob("*.jsonl"), *(enrich / "shown").glob("*.jsonl")]):
        with path.open(encoding="utf-8") as ledger:
            for line in ledger:
                try:
                    rows.append(json.loads(line))
                except ValueError:
                    continue
    return rows


def render(results):
    header = "week\tshown\tdecided\tpending\taccepted\trejected\taccept_rate\tpages\tby_source"
    lines = [header]
    for row in results:
        rate = (f"{row['accept_rate']:.1%} of {row['decided']} decided"
                if row["accept_rate"] is not None else "n/a")
        sources = " ".join(f"{source}={count}" for source, count in row["by_source"].items())
        lines.append(f"{row['week']}\t{row['shown']}\t{row['decided']}\t{row['pending']}\t{row['accepted']}\t{row['rejected']}\t{rate}\t{row['pages']}\t{sources}")
    return "\n".join(lines) + "\n"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("vault", type=Path)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)
    results = metrics(load(args.vault))
    print(json.dumps(results, indent=2) if args.json else render(results), end="\n" if args.json else "")


if __name__ == "__main__":
    main()
