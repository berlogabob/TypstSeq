#!/usr/bin/env bash
# Prints the CHANGELOG.md section for one version (e.g. 0.33.0+193), without
# its heading; fails when the section is missing so a release never ships empty notes.
set -euo pipefail
v=${1#v}
out=$(awk -v h="## $v" '$0==h{on=1;next} on&&/^## /{exit} on' "${2:-CHANGELOG.md}")
[ -n "$(printf '%s' "$out" | tr -d '[:space:]')" ] || { echo "no CHANGELOG section for $v" >&2; exit 1; }
printf '%s\n' "$out"
