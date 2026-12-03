# Mention extraction model competition (2026-11-25)

Which Studio model extracts mentions for the enrich worker.
Run: `BENCH=tool/championship/extract_bench/bench.py tool/championship/lang_bench/run.sh <model> ...`; table:
`python3 tool/championship/extract_bench/bench.py --report`. Inputs and raw rows hold journal text, so they stay outside the
repo in `~/.tylog/gold/extract-bench/`.

100 notes with 106 gold labels (`gold-all-draft.jsonl`), the worker's own prompt and reply check, every model at
65536 context, thinking off, one model at a time with the Mac jobs stopped.

| model | found | type | linked | false link | mentions/note | dropped/note | failed | s/note | load s |
|---|---|---|---|---|---|---|---|---|---|
| ollama/ornith-1.5:35b | 0.80 | 0.79 | 0.21 | 0.06 | 8.92 | 0.79 | 0 | 7.29 | 10.5 |
| ollama/qwen3.6:27b | 0.68 | 0.79 | 0.22 | 0.00 | 6.82 | 0.45 | 0 | 35.64 | 21.8 |
| unsloth/Qwen3.8-27B-GGUF | 0.70 | 0.70 | 0.25 | 0.03 | 7.62 | 0.36 | 0 | 84.34 | 17.3 |
| unsloth/gemma-4-26B-A4B-it-qat-GGUF | 0.51 | 0.83 | 0.25 | 0.38 | 4.30 | 0.26 | 0 | 1.76 | 19.7 |
| unsloth/Muse-Glimmer-30B-GGUF | 0.57 | 0.77 | 0.23 | 0.00 | 5.75 | 0.12 | 0 | 136.31 | 13.3 |
| unsloth/Inkling-2-Mini-GGUF | 0.80 | 0.79 | 0.17 | 0.00 | 9.09 | 0.38 | 1 | 22.53 | 18.9 |
| prism-ml/Ternary-Bonsai-2-27B-gguf | 0.73 | 0.71 | 0.23 | 0.00 | 8.27 | 0.66 | 0 | 8.60 | 9.6 |

Columns: `found` = share of gold surfaces among the model's mentions; `type` = share of found ones with the gold
type; `linked` = gold has an entity, share linked to it; `false link` = gold has none, share linked to something;
`dropped` = mentions removed by the reply check (text not in the line).

## Decision

Ornith stays on the `enrich` task. It finds the most (0.80, tied with Inkling-2-Mini) and is three times faster
than Inkling. Inkling makes no false links and invents half as many mentions, but had one failed note and links
fewer of the known entities; not enough to switch.

gemma-4, the fast runner-up for Portuguese, is the worst here: it finds half of the gold mentions and links
38% of the ones that should stay unlinked. Muse-Glimmer (the `phrases` model) is careful but misses 43% and
takes over two minutes per note because it always reasons.

## Limits

- The gold labels are an unreviewed draft, one or two surfaces per note. Differences of a few points are noise.
- `linked` is about 0.2 for every model, so it measures the prompt or the labels, not the model.
- Outputs were not read side by side; the table is the only evidence.
- Left out: flint and LFM2.5 (failures in the language run), Qwen3.6-35B (does not load).

## Thinking-on sample (2026-12-03)

50 daily notes (prompt v8, Ornith 35b, 65536 context, worker prompt and 8000-token cap unchanged, thinking switched on), compared with the stored thinking-off output and with a thinking-off control rerun today. Rows in `~/.tylog/gold/enrich-thinking-sample-2026-12-03/` (outside the repo; `report.md` has the per-day table).

| | thinking off | thinking on |
|---|---|---|
| invalid JSON (empty reply, cap used by thinking) | 0 / 50 | 23 / 50 |
| seconds per day, mean / median | 3.6 / 2.5 | 42.8 / 54.2 (27 valid days: 22.0) |

On the 27 valid days: vs stored output, found by both 29, only thinking-on 31, only stored 10; vs the control rerun, both 30, only thinking-on 30, only thinking-off 20.

Recommendation: no full thinking-on pass. It costs 12x the time (about 12 GPU hours measured for 1028 days, far more with the cap raised) and fails on 46% of days at the 8000-token cap; on valid days it finds about as many extra mentions as it drops, unverified against gold.

## Distillation pilot D2 (2026-12-03)

QLoRA on Ornith's mention files, short prompt (numbered day lines only), 200 newest daily days held out, Studio RTX 5080, numbers against Ornith (not the gold labels). Code `tool/distill/`; data outside the repo.

| model | examples | recall | precision | valid JSON | invented / day | s/day (Studio) |
|---|---|---|---|---|---|---|
| Gemma 4 E2B | 100 | 0.57 | 0.48 | 0.87 | 0.46 | 12.9 |
| Gemma 4 E2B | 300 | 0.57 | 0.61 | 0.93 | 0.19 | 5.9 |
| Gemma 4 E2B | 1000 | 0.68 | 0.65 | 0.97 | 0.14 | 7.1 |
| Gemma 4 E2B | 3000 | 0.73 | 0.68 | 0.99 | 0.10 | 7.2 |
| Gemma 4 E2B | 3414 (all), 2 epochs | 0.72 | 0.69 | 0.98 | 0.12 | 8.3 |
| Gemma 4 E2B | 3414 (all), 3 epochs | stopped at 741 of 1281 steps (step time doubled), no metrics | | | | |
| gemma-3-1b-it | 100 | 0.16 | 0.24 | 0.64 | 1.20 | 14.5 |
| gemma-3-1b-it | 300 | 0.20 | 0.34 | 0.63 | 0.90 | 17.8 |
| gemma-3-1b-it | 1000 | 0.24 | 0.29 | 0.73 | 1.16 | 19.6 |
| gemma-3-1b-it | 3000 | 0.40 | 0.32 | 0.88 | 1.96 | 9.2 |

Check set (28 days, E10 + decision days), E2B 3000: recall 0.73, precision 0.77. Invalid JSON counts as zero recall. Precision is against Ornith's list, so it understates correct extra mentions. One run per point, no seeds repeated. Qwen3.5-0.8B was not run (needs a C compiler for its kernels on Windows).

2026-12-03: all 3,414 notes x 2 epochs: check set recall 0.66, precision 0.80, valid JSON 1.00; the curve has flattened below the 80% target. P30 (D4): the merged Q4_K_M GGUF (3.43 GB) did not finish one day in 41 min (RSS stuck at 1.1 GB, the rest paged from flash); target 60 s per day. A phone model must fit in about 1 GB.
