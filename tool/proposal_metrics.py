"""Weekly metrics for self-improving proposals."""

import argparse
from pathlib import Path


def metrics(rows):
    raise NotImplementedError


def load(vault):
    raise NotImplementedError


def render(results):
    raise NotImplementedError


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("vault", type=Path)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)
    raise NotImplementedError


if __name__ == "__main__":
    main()
