import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dead_link_repair as repair  # noqa: E402


def make_index(target, path="notes/source.typ", notes=None):
    notes = notes or [{"id": "source-id", "title": "Source", "aliases": [], "path": "notes/source.typ"}]
    return {"notes": notes, "problems": [{"code": "broken-link", "subject": path, "message": "unresolved link: " + target}]}


def plan(target, text, notes=None, path="notes/source.typ"):
    result = repair.plan_repairs(make_index(target, path, notes), lambda _: text)
    return result


def test_empty_target_removes_empty_and_keeps_label():
    text = '#tylog.ref-note("")[] + #tylog.ref-note("")[Keep]'
    result = plan("", text)
    assert [r["new"] for r in result["repairs"]] == ["", "Keep"]
    assert all(r["group"] == "empty" for r in result["repairs"])


def test_self_anchor_uses_matching_heading():
    result = plan("#Hello", '= Hello\n#tylog.ref-note("#Hello")[label]')
    assert result["repairs"][0]["new"] == '#tylog.ref-note("source-id", heading: "Hello")[label]'


def test_page_anchor_resolves_and_uses_heading():
    notes = [{"id": "p-id", "title": "Page", "aliases": [], "path": "Page.typ"}]
    result = plan("Page#Section", '= Section\n#tylog.ref-note("Page#Section")[x]', notes)
    assert result["repairs"][0]["new"] == '#tylog.ref-note("p-id", heading: "Section")[x]'


def test_md_path_strips_repeated_suffixes_and_resolves_title():
    notes = [{"id": "moc-id", "title": "MOC", "aliases": [], "path": "MOC.typ"}]
    result = plan("dir/MOC.md.md.md", '#tylog.ref-note("dir/MOC.md.md.md")[label]', notes)
    assert result["repairs"][0]["new"] == '#tylog.ref-note("moc-id")[label]'


def test_date_becomes_date_ref():
    result = plan("2024-02-03", '#tylog.ref-note("2024-02-03")[date]')
    assert result["repairs"][0]["new"] == '#tylog.date-ref("2024-02-03")[date]'


def test_suffix_id_is_listed_not_repointed():
    notes = [{"id": "note", "title": "Note", "aliases": [], "path": "note.typ"}]
    result = plan("note-2", '#tylog.ref-note("note-2")[label]', notes)
    assert result["repairs"] == [] and result["left"]["suffix_id"] == {"note-2": 1}


def test_case_only_resolves_unique_casefold_match():
    notes = [{"id": "Canonical", "title": "A title", "aliases": [], "path": "canonical.typ"}]
    result = plan("CANONICAL", '#tylog.ref-note("CANONICAL")[label]', notes)
    assert result["repairs"][0]["new"] == '#tylog.ref-note("Canonical")[label]'


def test_unrecognized_target_is_left_by_group():
    result = plan("folder/missing", '#tylog.ref-note("folder/missing")[label]')
    assert result == {"repairs": [], "left": {"namespace": {"folder/missing": 1}}}


def test_escaped_close_bracket_and_nested_label_are_kept_whole():
    label = r'one \] [two]'
    result = plan("Missing", f'#tylog.ref-note("Missing")[{label}]')
    assert result["repairs"] == []
    # The call parser still recognizes the complete balanced label for empty targets.
    empty = plan("", f'#tylog.ref-note("")[{label}]')
    assert empty["repairs"][0]["old"] == f'#tylog.ref-note("")[{label}]'
    assert empty["repairs"][0]["new"] == label


def test_thesis_subject_is_never_repaired():
    path = "projects/thesis/chapter.typ"
    result = plan("Missing", '#tylog.ref-note("Missing")[label]', path=path)
    assert result == {"repairs": [], "left": {"thesis": {"Missing": 1}}}


def test_missing_heading_stays_in_anchor_left():
    result = plan("#Absent", '#tylog.ref-note("#Absent")[label]')
    assert result == {"repairs": [], "left": {"anchor": {"#Absent": 1}}}


def test_ambiguous_case_only_stays_left():
    notes = [
        {"id": "one", "title": "Alpha", "aliases": [], "path": "one.typ"},
        {"id": "two", "title": "Other", "aliases": ["alpha"], "path": "two.typ"},
    ]
    result = plan("ALPHA", '#tylog.ref-note("ALPHA")[label]', notes)
    assert result == {"repairs": [], "left": {"plain_name": {"ALPHA": 1}}}


def test_page_anchor_heading_is_read_from_the_target_page():
    notes = [{"id": "p-id", "title": "Page", "aliases": [], "path": "Page.typ"}]
    files = {"notes/source.typ": '= Section\n#tylog.ref-note("Page#Section")[x]', "Page.typ": "= Other"}
    result = repair.plan_repairs(make_index("Page#Section", notes=notes), files.get)
    assert result["repairs"] == [] and result["left"]["anchor"] == {"Page#Section": 1}
    files["Page.typ"] = "== Section"
    result = repair.plan_repairs(make_index("Page#Section", notes=notes), files.get)
    assert result["repairs"][0]["new"] == '#tylog.ref-note("p-id", heading: "Section")[x]'


def test_target_with_quote_is_found_in_its_escaped_form():
    result = plan('2024-01-0"', '#tylog.ref-note("2024-01-0\\"")[q]')
    assert result["repairs"] == [] or result["repairs"][0]["old"] == '#tylog.ref-note("2024-01-0\\"")[q]'
    result = plan('MOC".md', '#tylog.ref-note("MOC\\".md")[m]', notes=[{"id": "m-id", "title": 'MOC"', "aliases": [], "path": "notes/moc.typ"}])
    assert result["repairs"][0]["old"] == '#tylog.ref-note("MOC\\".md")[m]'
    assert result["repairs"][0]["new"] == '#tylog.ref-note("m-id")[m]'


def test_left_sums_one_target_across_linking_pages():
    index = {"notes": [], "problems": [
        {"code": "broken-link", "subject": f"notes/{n}.typ", "message": "unresolved link: Ghost"} for n in ("a", "b", "b")]}
    result = repair.plan_repairs(index, lambda _: '#tylog.ref-note("Ghost")[g]')
    assert result["left"]["plain_name"] == {"Ghost": 3}
