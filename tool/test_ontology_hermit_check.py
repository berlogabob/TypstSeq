"""Run: uv run --with rdflib --with owlready2 --with pytest pytest tool/test_ontology_hermit_check.py"""
import subprocess, sys
from pathlib import Path

import pytest

# The checker imports both; the plain `pytest tool` run (CI) installs neither.
pytest.importorskip("rdflib")
pytest.importorskip("owlready2")

SCRIPT = Path(__file__).with_name("ontology_hermit_check.py")
HEAD = """@prefix : <http://ex.org/#> .
@prefix owl: <http://www.w3.org/2002/07/owl#> .
@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .
:A a owl:Class . :B a owl:Class . :A owl:disjointWith :B .
"""


def run(tmp_path, body):
    ttl = tmp_path / "o.ttl"
    ttl.write_text(HEAD + body)
    return subprocess.run([sys.executable, str(SCRIPT), str(ttl)], capture_output=True, text=True)


def test_consistent_exits_0(tmp_path):
    r = run(tmp_path, ":x a :A .\n")
    assert r.returncode == 0, r.stdout + r.stderr
    assert "CONSISTENT" in r.stdout


def test_inconsistent_exits_1(tmp_path):
    r = run(tmp_path, ":x a :A, :B .\n")
    assert "INCONSISTENT" in r.stdout
    assert r.returncode == 1


def test_unsatisfiable_class_exits_1(tmp_path):
    r = run(tmp_path, ":C a owl:Class ; owl:intersectionOf ( :A :B ) .\n")
    assert r.returncode == 1, r.stdout
