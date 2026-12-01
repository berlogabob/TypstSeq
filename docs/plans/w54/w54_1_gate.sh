#!/bin/bash
cd "$(dirname "$0")/../../.." || exit 1
grep -q "def hy_mt_prompt" tool/championship/lang_bench/bench.py || { echo "no hy_mt_prompt"; exit 1; }
grep -q "def hy_mt_chat" tool/championship/lang_bench/bench.py || { echo "no hy_mt_chat"; exit 1; }
python3 tool/championship/lang_bench/bench.py --report >/dev/null || exit 1
python3 - <<'PY' || exit 1
import sys; sys.path.insert(0, "tool/championship/lang_bench")
import bench
p = bench.hy_mt_prompt("Olá", "ru")
assert p.startswith("Translate the following text into Russian.") and p.endswith("\n\nOlá"), p
assert "European Portuguese" in bench.hy_mt_prompt("x", "pt")
PY
echo ok
