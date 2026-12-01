#!/bin/bash
# Free-space guard: the Mac reboots when the data volume fills up.
# Usage: tool/disk_guard.sh        prints "free=<GB> tmp=<size>"
# Exit: 0 at or above START_GB (15), 1 below it (start nothing heavy),
#       2 below STOP_GB (10): stop everything and tell the user.
set -u
START_GB="${DISK_START_GB:-15}"
STOP_GB="${DISK_STOP_GB:-10}"
free_kb=$(df -k /System/Volumes/Data 2>/dev/null | awk 'NR==2{print $4}')
[ -z "$free_kb" ] && free_kb=$(df -k / | awk 'NR==2{print $4}')
free_gb=$((free_kb / 1024 / 1024))
tmp=$(du -sh /private/tmp 2>/dev/null | awk '{print $1}')
echo "free=${free_gb}GB tmp=${tmp:-?}"
if [ "$free_gb" -lt "$STOP_GB" ]; then
  echo "STOP: below ${STOP_GB} GB free" >&2
  exit 2
fi
if [ "$free_gb" -lt "$START_GB" ]; then
  echo "HOLD: below ${START_GB} GB free, start nothing heavy" >&2
  exit 1
fi
