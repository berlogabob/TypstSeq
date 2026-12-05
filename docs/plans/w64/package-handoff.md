# Handoff: tylog-diagram package for Typst Universe and RIMS

For the colleague who extracts `typst/packages/tylog-diagram/0.1.0/` and uses it in the UNIDCOM RIMS portal.

## 1. What the package is
A pure Typst package. It draws a laid-out board (cards, records, people, frames, edges) from JSON.
It has no dependencies: no `@preview` imports, no fletcher, no cetz. It uses only `place`, `box`, `line`,
`polygon`, `circle`, `scale`, `json` and `bytes`. License MIT. Declared compiler: 0.15.0.
500 nodes and 499 edges compile in about 0.16 s on Typst CLI 0.15.1.

Files in `typst/packages/tylog-diagram/0.1.0/`:
- `typst.toml`, `LICENSE`, `README.md`
- `lib.typ`: exports `board(data, page: auto)`
- `src/`: `page.typ`, `frames.typ`, `edges.typ`, `geom.typ`, `heads.typ`, `heads_crow.typ`, `shapes.typ`, `shape_card.typ`, `shape_record.typ`, `shape_person.typ`
- `tests/`: 13 small `.typ` files, one per part, plus `board_all.typ` and `board_500.typ`

`board(...)` sets an A4 page (landscape if the diagram is wider than tall), scales the whole diagram to fit,
then draws frames, edges, nodes in that order.

### JSON input (copied from docs/plans/w64/diagram-data.md)
```json
{"title": "Board title",
 "nodes": [{"id": "c1", "x": 0, "y": 0, "w": 240, "h": 120, "shape": "card|record|person|point|text",
            "title": "Alpha", "body": "first line of the note", "rows": ["id: int"], "sections": [1],
            "color": "#RRGGBB or null", "frame": "f1 or null"}],
 "edges": [{"from": "c1", "to": "c2", "label": "", "head": "arrow", "tail": "none", "style": "solid"}],
 "frames": [{"id": "f1", "title": "Group", "x": 0, "y": 0, "w": 600, "h": 400}]}
```
- Coordinates are pixels, top-left origin, y down.
- `head` and `tail`: `none`, `arrow`, `open`, `crow-one`, `crow-many`, `zero-one`, `zero-many`, `inherit`, `compose`, `aggregate`. Defaults: head `arrow`, tail `none`.
- `style`: `solid`, `dashed`, `dotted`. Default `solid`.
- A `point` node is invisible. A `record` draws a header band, one line per row, and a divider above each index in `sections`.

Use it from a document:
```typst
#import "@preview/tylog-diagram:0.1.0": board
#board(json(bytes("<JSON as a Typst string literal>")))
```
TyLog builds that source with `boardTypstSource` (`packages/tylog_core/lib/src/diagram/board_source.dart`).
For a file on disk you can also call `#board(json("diagram.json"))`.

## 2. Typst Universe rules
- The name must not be generic and must not contain "typst". `tylog-diagram` has no "typst", but "diagram" is generic. Decide the final name at extraction (open question Q1). Rename in `typst.toml`, in every `#import`, in `README.md` and in the test folder.
- Required `typst.toml` fields (all present now): `name`, `version`, `entrypoint`, `authors`, `license`, `description`. Optional and set: `repository`, `compiler`, `categories`, `disciplines`. Check `authors` and `repository` before you submit.
- `license = "MIT"` is an accepted SPDX id, and the `LICENSE` file must be in the package folder.
- `README.md` must show examples. Today it is 3 lines. Add: the JSON schema above, one example per node shape, one example per head, and a rendered PNG. Put the data format in the README, because `docs/plans/w64/diagram-data.md` will not ship.
- Keep `tests/` small. Remove `board_500.typ` (large JSON) and any file you do not need. Do not commit PDFs or PNGs of the tests.
- Submit a pull request to `github.com/typst/packages`. Add the folder as `packages/preview/<name>/<version>/`. A maintainer reviews it. Plan 2 to 5 days.
- Published versions are immutable. A fix needs a new version number.

## 3. RIMS (Unidcom-IADE)
Repo: `/Users/berloga/Documents/GitHub/Unidcom-IADE`.
- `supabase/functions/report/index.ts` compiles with `@myriaddreamin/typst.ts` 0.7.0 (set in the import map in `deno.json`).
- Templates are Typst files read by `build-templates.ts` and baked into `typst/templates.gen.ts`. `index.ts` loads them with `c.addSource("/<name>", src)`. Supabase bundles only files reachable from the module graph, so nothing is read from disk at runtime.

### Check the Typst version first
The package declares compiler 0.15.0. typst.ts 0.7.0 bundles an older compiler. Find the version:
1. Open `https://github.com/Myriad-Dreamin/typst.ts/releases` and read the 0.7.0 notes. They name the Typst version.
2. Or read `Cargo.toml` of the tag `v0.7.0` and look at the `typst` dependency.
3. Or compile in the function: `#sys.version` prints it.
If it is older than 0.15, check these before anything else:
- `json(bytes(...))`: in old Typst `json` took a path only. Bytes were accepted from 0.13 on. If missing, bake the JSON as a `.json` source file instead.
- `scale(..., reflow: true)` and `place` with `dx`, `dy`.
- `polygon` with a tuple of points, `circle` with `radius`.
- Run every file in `tests/` on the old compiler. A compile error names the missing feature.
If a feature is missing, either upgrade typst.ts or lower the package `compiler` field and patch the feature. Do not change `heads.typ` marks without checking the rendered page.

### Bake the package into templates.gen.ts
The Edge Function has no package registry, so import by path, not by `@preview`.
1. Copy `lib.typ` and `src/*.typ` into `supabase/functions/report/typst/pkg/` (keep the `src/` folder).
2. In `build-templates.ts` extend `NAMES` with `pkg/lib.typ` and `pkg/src/<each>.typ`. Keys then become `pkg/lib.typ` and so on.
3. `index.ts` registers each key as `/<key>`, so a template can write `#import "/pkg/lib.typ": board`.
4. Check that the relative imports in `lib.typ` (`src/page.typ`) resolve under `/pkg/`. They are relative, so they should.
5. Run `deno run -A build-templates.ts`. The size of `templates.gen.ts` grows by about 15 KB.

### Replace the Mermaid generators
Today `scripts/gen_schema_diagram.py` writes `web/schema.mmd` and `scripts/gen_outputs_diagram.py` writes `web/outputs.mmd`.
- `erSchemaBoard` is Dart and reads a TyLog ontology, not Postgres. RIMS must build the same JSON in Python: one `record` node per table (`rows` = `"column: type"`), one edge per foreign key (head `crow-many` on the many side, tail `none`), positions from your own layering.
- The layering rule used in TyLog is `layoutLayers` (`packages/tylog_core/lib/src/diagram/layers_layout.dart`): longest-path layers, then barycenter ordering. Port it or use any layout that gives `x`, `y`, `w`, `h`.
- `gen_outputs_diagram.py` is a flowchart of the taxonomy: use `card` nodes and `arrow` edges.
- Write the JSON, then print it through `board(...)` in a template, as in section 1.
- Keep the old `.mmd` files until the new page is compared with them by eye.

## 4. Commands to compile the tests (Typst CLI 0.15.x)
From the TyLog repo root:
```bash
for t in typst/packages/tylog-diagram/0.1.0/tests/*.typ; do
  typst compile --root . "$t" "/tmp/$(basename "$t" .typ).pdf" || echo "FAIL: $t"
done
```
The same loop is `bash tool/w64_gate.sh typst`. A green compile proves only that the file compiles.
Also render one page and look at it:
```bash
typst compile --root . --format png --ppi 100 \
  typst/packages/tylog-diagram/0.1.0/tests/board_all.typ /tmp/board_all.png
```
After extraction run the same loop from the new package folder with `--root` set to that folder.
