"""Drop drift entries of one group from design/screens.json.

Usage: uv run --no-project python tool/design_drift_drop.py <GROUP> [frame ...]
Reads docs/plans/w60/drift-entries.tsv (frame, text, group, reason); never touches `baseline`.
"""
import json
import sys

group, only = sys.argv[1], set(sys.argv[2:])
path = "design/screens.json"
data = json.load(open(path, encoding="utf-8"))
removed = 0
for line in open("docs/plans/w60/drift-entries.tsv", encoding="utf-8"):
    if not line.strip():
        continue
    frame, text, g, _ = line.rstrip("\n").split("\t")
    if g != group or (only and frame not in only):
        continue
    f = data["frames"].get(frame)
    if not f or text not in f.get("knownDrift", []):
        continue
    f["knownDrift"].remove(text)
    f.get("driftReasons", {}).pop(text, None)
    removed += 1
    for k in ("knownDrift", "driftReasons"):
        if k in f and not f[k]:
            del f[k]
with open(path, "w", encoding="utf-8") as out:
    json.dump(data, out, indent=2, ensure_ascii=False)
    out.write("\n")
print(f"removed {removed}")
