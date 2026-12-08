#!/bin/bash
# W71.1 check: `make test-once` skips the suite only when it passed on this exact HEAD.
set -eu
repo="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
git clone -q --no-checkout "$repo" "$tmp/r"; cd "$tmp/r"
git checkout -q HEAD -- pubspec.yaml CHANGELOG.md .gitignore 2>/dev/null || true
cp "$repo/Makefile" "$repo/.gitignore" .
git add -A >/dev/null; git -c user.email=t@t -c user.name=t commit -qm base --allow-empty
run() { make -s test-once TEST_ONCE_CMD='echo RAN' 2>&1 || true; }
o=$(run); echo "$o" | grep -q RAN || { echo "FAIL 1: first run must run the suite: $o"; exit 1; }
[ "$(cat .test-pass)" = "$(git rev-parse HEAD)" ] || { echo "FAIL 2: stamp must hold HEAD"; exit 1; }
git status --porcelain | grep -q test-pass && { echo "FAIL 3: .test-pass must be git-ignored"; exit 1; }
o=$(run); echo "$o" | grep -q RAN && { echo "FAIL 4: same HEAD must skip: $o"; exit 1; }
echo "version: 9.9.9+1" >> pubspec.yaml; echo x >> CHANGELOG.md
o=$(run); echo "$o" | grep -q RAN && { echo "FAIL 5: a version bump alone must still skip: $o"; exit 1; }
echo x > other.txt
o=$(run); echo "$o" | grep -q RAN || { echo "FAIL 6: other dirty files must run the suite: $o"; exit 1; }
rm other.txt; git checkout -q -- pubspec.yaml CHANGELOG.md
git -c user.email=t@t -c user.name=t commit -qm next --allow-empty
o=$(run); echo "$o" | grep -q RAN || { echo "FAIL 7: a new commit must run the suite: $o"; exit 1; }
make -s test-once TEST_ONCE_CMD='false' >/dev/null 2>&1 && { echo "FAIL 8: a failing suite must fail"; exit 1; }
grep -q '^release:' -A4 Makefile && grep -A4 '^release:' Makefile | grep -q 'test-once' || { echo "FAIL 9: release must call test-once"; exit 1; }
echo PASS
