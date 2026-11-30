#!/bin/bash
# W52.12 gate: app gate + every PT lesson table in the real vault opens (read-only check).
cd "$(dirname "$0")/../../.." || exit 1
TYLOG_PT_LESSONS="$HOME/Nextcloud/TyLogVault/projects/pt-pt-a2b1" bash tool/w50_gate.sh app test/w52
