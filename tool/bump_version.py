"""Bump pubspec.yaml: `build` adds 1 to +N; `patch`/`minor`/`major` also raise
that part of x.y.z (fixes only / something new / ready for others; #47)."""
import re, sys
from pathlib import Path

kind = sys.argv[1] if len(sys.argv) > 1 else "build"
assert kind in ("build", "patch", "minor", "major"), f"KIND must be build|patch|minor|major, got {kind}"
p = Path(sys.argv[2] if len(sys.argv) > 2 else "pubspec.yaml")
s = p.read_text()
m = re.search(r"^(version:\s*)(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", s, re.M)
assert m, "version must look like: version: 1.0.0+1"
x, y, z, n = (int(g) for g in m.groups()[1:])
if kind == "major": x, y, z = x + 1, 0, 0
elif kind == "minor": y, z = y + 1, 0
elif kind == "patch": z += 1
new = f"{x}.{y}.{z}+{n + 1}"
p.write_text(s[: m.start()] + m.group(1) + new + s[m.end():])
print(new)
