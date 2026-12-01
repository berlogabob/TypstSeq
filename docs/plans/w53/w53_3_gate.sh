#!/bin/bash
# W53.3 gate: the prefetch script fetches real PDFium binaries into a temp root, and CI uses it.
cd "$(dirname "$0")/../../.." || exit 1
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
PDFIUM_DEST_ROOT="$tmp" bash tool/prefetch_pdfium.sh android arm64 || exit 1
PDFIUM_DEST_ROOT="$tmp" bash tool/prefetch_pdfium.sh win x64 || exit 1
so=$(find "$tmp" -path '*android-arm64/libpdfium.so'); dll=$(find "$tmp" -path '*win-x64/pdfium.dll')
[ -n "$so" ] && file "$so" | grep -q ELF || { echo "no ELF libpdfium.so"; exit 1; }
[ -n "$dll" ] && file "$dll" | grep -q PE32 || { echo "no PE pdfium.dll"; exit 1; }
PDFIUM_DEST_ROOT="$tmp" bash tool/prefetch_pdfium.sh android arm64 || { echo "second run (skip) failed"; exit 1; }
grep -B2 "flutter build apk" .github/workflows/release.yml | grep -q "prefetch_pdfium.sh android arm64" || { echo "release android step missing"; exit 1; }
grep -B4 "flutter build windows" .github/workflows/release.yml | grep -q "prefetch_pdfium.sh win x64" || { echo "release windows step missing"; exit 1; }
echo ok
