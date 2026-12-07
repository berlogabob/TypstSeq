# Parked research ideas

Logged only. These are not work and have no plan rows. Raise one only when related work is planned.

## Gated lessons (logged 2026-12-07)
- Link: https://github.com/sesantanajr/hermes-atlas-evolution (a Hermes plugin; only the README was read)
- Tags: #why #tylog #thesis #self-learning #enrichment
- Why we may need it: our learned rules only grow. These are the rejected link pairs (Wave 65, W66.N33) and the pitfall lines in wave briefs. The plugin keeps a lesson only while it measurably cuts failures (a statistical gate) and retires it otherwise. Doing the same would keep enrichment precise and briefs short.
- Thesis: worth a footnote at most, because the repo is small and its claims are self-reported. For the argument, cite Reflexion (Shinn et al., 2023), ExpeL (Zhao et al., 2024) and Voyager (Wang et al., 2023).

## AI diagrams (logged 2026-12-07)
- Links: https://github.com/tt-a1i/archify and https://github.com/braedonsaunders/codeflow
- Tags: #why #tylog #thesis #diagrams #whiteboard #ai
- archify: an LLM writes typed JSON, validators check it, and the output is one HTML/SVG file. It has 10 types, including sequence, timeline and data flow. It does not read Mermaid and has no editor.
- codeflow: a heuristic code dependency graph in the browser (D3), read-only and with no LLM. It can also graph Obsidian wiki-links.
- What TyLog already has (0.34.x): Mermaid (flowchart, ER, mindmap) converts to an editable board; edges have styles; Database -> Diagram; family tree; offline Print through `tylog-diagram`.
- Why we may need it:
  1. "Describe it, get a board": an LLM writes our board JSON, it is validated, and it opens as an editable board through accept/reject cards.
  2. Sequence and timeline layouts for journals and projects.
  3. Thesis contrast: a diagram generated once versus a diagram that lives in the knowledge base and keeps its source. archify is the comparison point; codeflow is not worth citing.
