#!/bin/bash
# W71.13 check: with typst/vault/theme.typ, a daily note has unnumbered headings; any other note keeps "1.1".
set -eu
repo="$(cd "$(dirname "$0")/../.." && pwd)"
v="$(mktemp -d)"; trap 'rm -rf "$v"' EXIT
mkdir -p "$v/_system/packages" "$v/daily" "$v/notes"
cp "$repo/typst/vault/theme.typ" "$repo/typst/vault/tylog.typ" "$v/_system/"
cp -R "$HOME/Nextcloud/TyLogVault/_system/packages/tylog" "$v/_system/packages/"
head -1 "$repo/typst/vault/theme.typ" | grep -q 'tylog-theme-version: 3' || { echo "FAIL: theme must be version 3"; exit 1; }
for kind in daily note; do
  printf '#import "/_system/tylog.typ" as tylog\n#show: tylog.note.with(id: "x", title: "x", kind: "%s")\n= Day\n- item\n== Reading\ntext\n' "$kind" > "$v/$kind.typ"
  typst compile --root "$v" "$v/$kind.typ" "$v/$kind.pdf" || { echo "FAIL: $kind does not compile"; exit 1; }
  pdftotext "$v/$kind.pdf" "$v/$kind.txt"
done
grep -q '^1.1 Reading' "$v/note.txt" || { echo "FAIL: a normal note must keep 1.1 numbering"; cat "$v/note.txt"; exit 1; }
grep -qE '^[0-9.]+ (Day|Reading)' "$v/daily.txt" && { echo "FAIL: daily headings must not be numbered"; cat "$v/daily.txt"; exit 1; }
grep -q '^Reading' "$v/daily.txt" || { echo "FAIL: daily heading text missing"; cat "$v/daily.txt"; exit 1; }
echo PASS
