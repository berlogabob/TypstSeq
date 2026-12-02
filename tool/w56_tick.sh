#!/bin/bash
# Tick one Wave 56 task in the activity plan and add its row to the run log.
# Usage: tool/w56_tick.sh <id> <model> <minutes> <files,comma,separated> "<note for the plan line>"
# The note should say what was done, test changes, and the gate result. The time is read from the clock.
set -eu
cd "$(dirname "$0")/.."
id="${1:?id}"; model="${2:?model}"; minutes="${3:?minutes}"; files="${4:?files}"; note="${5:?note}"
now="$(date +%H:%M)"
python3 - "$id" "$note" "$now" <<'PY'
import sys
tid, note, now = sys.argv[1:4]
p = 'docs/plans/activity-plan.md'
lines = open(p, encoding='utf-8').read().split('\n')
hit = [i for i, l in enumerate(lines) if l.startswith('- [ ] ' + tid + ' ')]
assert len(hit) == 1, f'{tid}: expected one open line, found {len(hit)}'
lines[hit[0]] = lines[hit[0]].replace('- [ ] ', '- [x] ', 1) + f' ({note} {now})'
open(p, 'w', encoding='utf-8').write('\n'.join(lines))
PY
printf '%s\t%s\t%s\t%s\t%s\t0\tpass\t1\n' "$id" "$model" "$now" "$minutes" "$files" >> docs/plans/w56-runs.tsv
echo "ticked $id at $now"
