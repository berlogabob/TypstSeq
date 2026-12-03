# W47.6 rerank comparison (numbers only)

Endpoint: Unsloth Studio :8888 has no /v1/rerank (404). Served Qwen/Qwen3-Reranker-0.6B (bf16, CUDA) with `rerank_server.py` on Studio port 8890, `POST /v1/rerank {query, documents}`, next to Ornith (GPU 15.9 of 16.3 GB used with both; Ornith kept 262144 context, enrich worker never stopped).

Data: `~/.tylog/gold/` gold-all-draft + the two 2026-11-23 drafts, deduplicated by (note, surface): 190 mentions (not 200; no more labelled ones exist). 117 have candidate pages, 88 have the accepted page among them, 40 of those have 2+ candidates (the only ones where an order matters). Query = surface + its journal line when the note is in the distill pool (38 of 40), document = candidate page title. Both document orders scored and averaged.

"Current resolver" = the stored candidate order, taken as the resolver's own ranking (assumption: the files do not record a rank; the order is not sorted by id).

| set | n | resolver top-1 | reranker top-1 |
|---|---|---|---|
| accepted page among candidates | 88 | 60 (68%) | 83 (94%) |
| 2+ candidates only | 40 | 12 (30%) | 35 (88%) |

Single order only (forward / reversed): 35 / 35 of 40, so averaging both orders changed nothing on this set. Caveat: 40 contested mentions, one run, titles only, and the stored order may not equal the live Dart resolver's order: re-run against the real resolver's order before claiming a win.
