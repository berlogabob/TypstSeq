"""Parity of `tylog heal` against the Python planners (Wave 59). Prints counts only."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

DETECTORS = ['empty-target', 'journal-date', 'literal-code', 'case-only', 'md-path', 'anchor', 'redirect',
             'same-name', 'create-page', 'needs-import', 'drop-link']


def python_tuples(detector, index, read_text, redirects=None):
    """Set of (path, old, new) the Python planner gives for [detector] (create-page: (title,))."""
    raise NotImplementedError


def dart_tuples(detector, records):
    """Set of (path, before, after) from the records of `tylog heal --json` for [detector]."""
    raise NotImplementedError


def compare(python, dart):
    """(missing, extra) as sorted lists: in Python not in Dart, in Dart not in Python."""
    raise NotImplementedError


def main(argv=None):
    raise NotImplementedError
