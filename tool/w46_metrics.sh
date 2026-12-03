#!/bin/bash
set -u
if [ "$#" -eq 0 ]; then
  echo "usage: w46_metrics.sh VAULT"
  exit 2
fi
exec python3 -I "$(dirname "$0")/heal_parity.py" --metrics "$@"
