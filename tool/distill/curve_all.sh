#!/bin/bash
# D2: the four-point curve for one model. Results (numbers only) append to ~/.tylog/gold/distill/results.jsonl.
#   tool/distill/curve_all.sh <model> <short name>
M=$1; NAME=$2; OUT=$HOME/.tylog/gold/distill/results.jsonl
for point in "100 5" "300 3" "1000 2" "3000 1"; do
  set -- $point
  tool/distill/curve.sh "$M" "$1" "$2" "$NAME-$1" | grep '^{' >> "$OUT" || { echo "$NAME-$1 stopped"; break; }
  echo "$NAME-$1 done $(date +%H:%M)"
done
