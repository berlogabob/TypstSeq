import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import plain_names as pn  # noqa: E402


def test_kinds_follow_the_task_order():
    assert pn.kind('"$STATUS" == "1"') == "code"
    assert pn.kind('"age", "salary"') == "code"
    assert pn.kind("%text%") == "code"
    assert pn.kind("2023-01-12 Thursday") == "journal_date"
    assert pn.kind("2023_08_24") == "journal_date"
    assert pn.kind("*") == "junk"
    assert pn.kind("email protected") == "junk"
    assert pn.kind("iPad]] [[mini 4") == "damaged"
    assert pn.kind("IADE/Classes/Project I") == "iade_assets"
    assert pn.kind("_assets/pdfs/x.pdf") == "iade_assets"
    assert pn.kind("00 - MOC Design", "00 — MOC Design") == "same_name"
    assert pn.kind("bbc/block4.1", "block4") == "similar"
    assert pn.kind("Casey Reas") == "name_like"
    assert pn.kind("Miranda's Victim") == "name_like"
    assert pn.kind("Вселенная (архипелаг)") != "code"
    assert pn.kind("animated water") == "topic"


def test_code_links_become_literal_brackets():
    text = 'if #tylog.ref-note("\\"$STATUS\\" == \\"1\\"")[ \\"\\$STATUS\\" \\=\\= \\"1\\" ]; then\n- #tylog.ref-note("Real")[Real]\n'
    index = {"notes": [], "problems": [
        {"code": "broken-link", "subject": "notes/a.typ", "message": 'unresolved link: "$STATUS" == "1"'},
        {"code": "broken-link", "subject": "notes/a.typ", "message": "unresolved link: Real"}]}
    plan = pn.plan_literal(index, lambda _: text, ["code"])
    assert [r["new"] for r in plan["repairs"]] == ['\\[\\[ \\"\\$STATUS\\" \\=\\= \\"1\\" \\]\\]']
