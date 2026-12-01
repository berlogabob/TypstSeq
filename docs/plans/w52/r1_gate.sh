#!/bin/bash
# R1 gate: release notes and manual sections are in place, nothing truncated.
cd "$(dirname "$0")/../../.." || exit 1
grep -q '^## 0.27.1+185' CHANGELOG.md || { echo "no 0.27.1 heading"; exit 1; }
! grep -q '^## Unreleased' CHANGELOG.md || { echo "Unreleased heading left"; exit 1; }
grep -q 'save_conversation' CHANGELOG.md || { echo "no agent chats line"; exit 1; }
grep -q '^## 0.27.0+184' CHANGELOG.md || { echo "0.27.0 entry lost"; exit 1; }
grep -q '^## Favorites and Recent' USER_MANUAL.md || { echo "no Favorites section"; exit 1; }
grep -q '^## Save agent chats' USER_MANUAL.md || { echo "no agent chats section"; exit 1; }
[ "$(wc -l < USER_MANUAL.md)" -gt 255 ] || { echo "USER_MANUAL shrank"; exit 1; }
echo ok
