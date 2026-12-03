"""W44.28: sort link targets that have no page into kinds, one small task each.

python3 -I tool/plain_names.py VAULT [--csv OUT]   prints refs per kind.
"""
import csv
import difflib
import json
import os
import re
import sys
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dead_link_repair as repair  # noqa: E402
import dead_links  # noqa: E402

# Order is the task order: each kind is one W44.28 sub-task.
KINDS = ["code", "same_name", "journal_date", "junk", "damaged", "iade_assets", "similar", "name_like", "topic"]
CODE = re.compile(r'["$=<>{}`\\%;]|==|!=|\*/')
JOURNAL = re.compile(r"\d{4}[-_]\d{1,2}[-_]\d{1,2}( (Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)?")
COMPACT_DATE = re.compile(r"(\d{4})(\d{2})(\d{2})")  # Logseq `[[20220812]]`


def _date(name):
    """ISO date a journal-title link means, or None."""
    import datetime
    m = COMPACT_DATE.fullmatch(name)
    parts = m.groups() if m else re.split(r"[-_]", name.split(" ")[0]) if JOURNAL.fullmatch(name) else None
    try:
        return datetime.date(*(int(x) for x in parts)).isoformat() if parts else None
    except ValueError:
        return None
NAME = re.compile(r"[A-ZА-ЯЁ][\w'’.-]+( [A-ZА-ЯЁ][\w'’.-]+){1,3}")


def norm(text):
    return re.sub(r"[\W_]+", " ", unicodedata.normalize("NFKC", text)).casefold().strip()


def kind(name, similar=""):
    if "\n" in name or "]]" in name or "[[" in name or len(name) > 80:
        return "damaged"
    if name.startswith(("IADE/", "_assets/")) or re.search(r"\.(pdf|png|jpe?g|pptx|docx|zip)$", name, re.I):
        return "iade_assets"
    if _date(name):
        return "journal_date"
    if CODE.search(name):
        return "code"
    if re.fullmatch(r"[\W_]*", name) or "email protected" in name:
        return "junk"
    if similar and norm(name) == norm(similar):
        return "same_name"
    if similar:
        return "similar"
    if NAME.fullmatch(name):
        return "name_like"
    return "topic"


def rows(index, read_text):
    plan = repair.plan_repairs(index, read_text)
    sample = {}
    for p in index.get("problems", []):
        if p.get("code") == "broken-link":
            sample.setdefault(p["message"][len(repair.MARKER):], p["subject"])
    titles = {}
    for n in index.get("notes", []):
        for t in [n.get("title") or "", *(n.get("aliases") or [])]:
            if t:
                titles.setdefault(t.casefold(), n.get("title") or t)
    keys = list(titles)
    out = []
    for group in ("plain_name", "namespace"):
        for name, refs in plan["left"].get(group, {}).items():
            close = difflib.get_close_matches(name.casefold(), keys, n=1, cutoff=0.8)
            similar = titles[close[0]] if close else ""
            out.append({"name": name, "refs": refs, "kind": kind(name, similar),
                        "sample_note": sample.get(name, ""), "similar_page": similar, "create": ""})
    out.sort(key=lambda r: (KINDS.index(r["kind"]), -r["refs"], r["name"].casefold()))
    return out


def _plan(index, read_text, new_for, group):
    """Each broken link call whose `new_for(target, label)` is not None becomes that text."""
    repairs, seen = [], set()
    for p in index.get("problems", []):
        target = p.get("message", "")[len(repair.MARKER):]
        path = p.get("subject", "")
        if p.get("code") != "broken-link" or path.startswith("projects/thesis/"):
            continue
        for call, label in repair._calls(read_text(path), target):
            new = new_for(target, label)
            if new is not None and (path, call) not in seen:
                seen.add((path, call))
                repairs.append({"path": path, "old": call, "new": new, "group": group})
    return {"repairs": repairs, "left": {}}


def plan_literal(index, read_text, kinds):
    """Each link whose target is of one of [kinds] becomes the literal `[[label]]`
    it was imported from (code like `[[ "$STATUS" == "1" ]]`, not a page)."""
    targets = {r["name"] for r in rows(index, read_text) if r["kind"] in kinds}
    return _plan(index, read_text, lambda t, label: "\\[\\[" + label + "\\]\\]" if t in targets else None, "literal")


def plan_dates(index, read_text):
    """Logseq journal titles (`2023-01-12 Thursday`, `2023_08_24`, `20220812`) become date refs."""
    return _plan(index, read_text, lambda t, label: f'#tylog.date-ref("{_date(t)}")[{label}]' if _date(t) else None, "date")


def same_page_map(index, read_text):
    """Broken target -> id of the one page it plainly means: its `a___b` title
    (namespace pages the migration skipped) or a title equal after folding
    punctuation, dashes and case. Ambiguous targets are left out."""
    by_title = {}
    for n in index.get("notes", []):
        for t in [n.get("title") or "", *(n.get("aliases") or [])]:
            if t:
                by_title.setdefault(norm(t), set()).add(n["id"])
                by_title.setdefault(t, set()).add(n["id"])
    mapping = {}
    for r in rows(index, read_text):
        if r["kind"] in ("code", "damaged", "iade_assets", "journal_date", "junk"):
            continue
        name = r["name"]
        for key in (name.replace("/", "___"), norm(name)):
            ids = by_title.get(key, set())
            if len(ids) == 1:
                mapping[name] = next(iter(ids))
                break
    return mapping


def plan_map(index, read_text, mapping):
    """Each broken link whose target is in [mapping] points at that id instead."""
    return _plan(index, read_text, lambda t, label: '#tylog.ref-note("' + repair._escape(mapping[t]) + '")[' + label + "]"
                 if t in mapping else None, "same_page")


# W44.28h/i: page kind per group the user chose ("work" = films and books;
# "namespace" = `a/b` names, placed in the tree by the namespace migration).
GROUP_KIND = {"person": "person", "organization": "organization", "place": "place", "work": "note",
              "note": "note", "namespace": "note"}


def _fold_page(text):
    """Dart `foldPageName`: NFKD, accents dropped, lower case, one space (a page that folds equal already exists)."""
    text = "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.category(c).startswith("M"))
    return re.sub(r"\s+", " ", text.lower()).strip()


def plan_pages(index, groups, vault, stamp):
    """One new page per name in the chosen [groups] that still has no page,
    with that group's kind; `same_as` names become aliases of their twin."""
    import vault_virtual_pages as vvp
    taken = {n["id"] for n in index.get("notes", [])}
    titles = {_fold_page(t) for n in index.get("notes", []) for t in [n.get("title") or "", *(n.get("aliases") or []), os.path.basename(n.get("path") or "")[:-4]]}
    aliases = {}
    for alias, name in groups.get("same_as", {}).items():
        aliases.setdefault(name, []).append(alias)
    stubs, used = [], set()
    for group, kind in GROUP_KIND.items():
        for title in groups.get(group, []):
            if _fold_page(title) in titles:
                continue
            titles.add(_fold_page(title))
            stem = base = vvp.clean_stem(title)
            k = 2
            while vvp._key(stem + ".typ") in used or os.path.exists(os.path.join(vault, "notes", stem + ".typ")):
                stem, k = f"{base} {k}", k + 1
            used.add(vvp._key(stem + ".typ"))
            slug = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")
            ident = base_id = stamp + ("-" + slug if slug else "")
            k = 2
            while ident in taken:
                ident, k = f"{base_id}-{k}", k + 1
            taken.add(ident)
            al = aliases.get(title, [])
            tup = "(" + ", ".join(vvp.quote(a) for a in al) + ("," if len(al) == 1 else "") + ")"
            text = ('#import "/_system/tylog.typ" as tylog\n\n#show: tylog.note.with(\n'
                    f"  id: {vvp.quote(ident)},\n  title: {vvp.quote(title)},\n  kind: {vvp.quote(kind)},\n"
                    f"  tags: (),\n  aliases: {tup},\n)\n\n= {vvp.markup(title)}\n")
            stubs.append({"path": f"notes/{stem}.typ", "id": ident, "title": title, "kind": kind, "text": text})
    return stubs


def create_pages(vault, stubs, manifest):
    """Writes [stubs] as new files only (never overwrites); the manifest lists
    them so `vault_virtual_pages.py --revert` can remove them."""
    import hashlib
    import vault_virtual_pages as vvp
    from vault_dedupe import require_app_closed
    require_app_closed()
    doc = {"version": 1, "renames": [], "ref_edits": [], "ref_moves": [], "creates": [], "backup": ""}
    for stub in stubs:
        path = os.path.join(vault, stub["path"])
        with open(path, "x", encoding="utf-8", newline="") as fh:
            fh.write(stub["text"])
        doc["creates"].append({"path": stub["path"], "sha256": hashlib.sha256(stub["text"].encode()).hexdigest()})
        vvp.write_manifest(manifest, doc)
    return doc


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("vault")
    parser.add_argument("--csv")
    parser.add_argument("--literal", help="comma list of kinds to turn back into literal [[text]]")
    parser.add_argument("--same-page", action="store_true", help="repoint targets that plainly mean one page")
    parser.add_argument("--dates", action="store_true", help="turn journal-title links into date refs")
    parser.add_argument("--map", help="JSON {link target: page id} the user approved")
    parser.add_argument("--create-pages", help="JSON groups the user chose (person, organization, place, work, same_as)")
    parser.add_argument("--manifest", help="where --create-pages records the new files")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--real", action="store_true")
    parser.add_argument("--backup")
    args = parser.parse_args(argv)
    index = dead_links.load_index(os.path.join(args.vault, "_index", "index.json"))

    def read_text(rel):
        with open(os.path.join(args.vault, rel), encoding="utf-8") as fh:
            return fh.read()

    if args.create_pages:
        if args.apply and ("/Nextcloud/" in os.path.realpath(args.vault) + "/" and not args.real or not args.manifest):
            print("--apply needs --manifest, and --real for the real vault", file=sys.stderr)
            return 2
        import datetime
        with open(args.create_pages, encoding="utf-8") as fh:
            groups = json.load(fh)
        stubs = plan_pages(index, groups, args.vault, datetime.datetime.now().strftime("%Y%m%d-%H%M%S"))
        for st in stubs[:5]:
            print(st["kind"], st["path"], st["id"])
        print("pages to create:", len(stubs))
        if args.apply:
            try:
                print("created:", len(create_pages(args.vault, stubs, args.manifest)["creates"]))
            except RuntimeError as e:
                print(e, file=sys.stderr)
                return 2
        return 0
    if args.literal or args.same_page or args.dates or args.map:
        if args.apply and ("/Nextcloud/" in os.path.realpath(args.vault) + "/" and not args.real or not args.backup):
            print("--apply needs --backup, and --real for the real vault", file=sys.stderr)
            return 2
        if args.same_page or args.map:
            if args.map:
                with open(args.map, encoding="utf-8") as fh:
                    mapping = json.load(fh)
            else:
                mapping = same_page_map(index, read_text)
            for name, nid in mapping.items():
                print(f"map {name[:50]} -> {nid}")
            plan = plan_map(index, read_text, mapping)
        elif args.dates:
            plan = plan_dates(index, read_text)
        else:
            plan = plan_literal(index, read_text, args.literal.split(","))
        for r in plan["repairs"][:8]:
            print(f"{r['path'][:50]}: {r['old'][:70]} -> {r['new'][:70]}")
        print(repair.apply_repairs(args.vault, plan, args.backup or os.devnull, write=args.apply))
        return 0
    found = rows(index, read_text)
    for k in KINDS:
        sel = [r for r in found if r["kind"] == k]
        print(f"{k:<13} names {len(sel):>4} refs {sum(r['refs'] for r in sel):>4}")
    if args.csv:
        with open(args.csv, "w", newline="", encoding="utf-8") as fh:
            writer = csv.DictWriter(fh, fieldnames=list(found[0]) if found else ["name"])
            writer.writeheader()
            writer.writerows(found)
        os.chmod(args.csv, 0o600)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
