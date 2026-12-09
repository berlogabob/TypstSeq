"""Convert thesis Typst files to Tylog metadata headers."""

import argparse
import difflib
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def _quote(value):
    return value.replace("\\", "\\\\").replace('"', '\\"')


def convert_file(path, root):
    path, root = Path(path), Path(root)
    original = path.read_bytes()
    text = original.decode("utf-8")
    if "<tylog-note>" in text or "tylog.note" in text:
        return original
    relative = path.relative_to(root)
    # The document title beats the first heading (often a numbered section or a #text() call).
    doc = re.search(r'#set document\([^)]*title:\s*"((?:\\.|[^"\\])*)"', text)
    heading = re.search(r"^= (.*)$", text, re.MULTILINE)
    if doc:
        title = re.sub(r'\\([\\"])', r"\1", doc.group(1))
    elif heading:
        title = heading.group(1).rstrip("\r")
        title = re.sub(r'^#text\("((?:\\.|[^"\\])*)"\)$', r"\1", title)
    else:
        title = path.stem
    if relative.parts[0] == "notes":
        modified = time.localtime(path.stat().st_mtime)
        date_match = re.match(r"^(\d{4}-\d{2}-\d{2})(?:[-_ ]+|$)", path.stem)
        stem = path.stem[date_match.end():] if date_match else path.stem
        slug = re.sub(r"[^a-z0-9]+", "-", stem.lower()).strip("-")
        ident = time.strftime("%Y%m%d-%H%M%S", modified) + "-" + slug
        date = date_match.group(1) if date_match else time.strftime("%Y-%m-%d", modified)
        header = ('#import "/_system/tylog.typ" as tylog\n'
                  f'#show: tylog.note.with(id: "{_quote(ident)}", title: "{_quote(title)}", '
                  f'kind: "note", date: "{date}", tags: (), aliases: (), '
                  'project: "thesis", properties: ())\n')
    else:
        if relative.name == "main.typ":
            ident, kind, title = "thesis-main", "thesis", "Thesis"
            match = re.search(r'thesis\.with\s*\((.*?)\)', text, re.DOTALL)
            if match:
                title_match = re.search(r'title\s*:\s*"((?:\\.|[^"\\])*)"', match.group(1))
                if title_match:
                    title = re.sub(r'\\([\\"])', r'\1', title_match.group(1))
        elif relative.name == "template.typ":
            ident, kind, title = "thesis-template", "template", "Thesis template"
        else:
            ident, kind = "thesis-ch" + path.stem, "chapter"
        header = (f'#metadata((id: "{_quote(ident)}", title: "{_quote(title)}", '
                  f'kind: "{kind}", project: "thesis")) <tylog-note>\n')
    return header.encode("utf-8") + original


def convert_thesis(root, apply=False, allow_dirty=False, backup_dir=None):
    root = Path(root)
    targets = sorted((*root.glob("notes/*.typ"), *root.glob("thesis/chapters/*.typ"),
                      *root.glob("thesis/main.typ"), *root.glob("thesis/template.typ")))
    changes = []
    for path in targets:
        original = path.read_bytes()
        converted = convert_file(path, root)
        if converted != original:
            changes.append((path, original, converted))
    if not apply:
        for path, original, converted in changes:
            name = path.relative_to(root).as_posix()
            sys.stdout.writelines(difflib.unified_diff(
                original.decode("utf-8").splitlines(keepends=True),
                converted.decode("utf-8").splitlines(keepends=True),
                fromfile=name, tofile=name))
        lines = sum(converted.count(b"\n") - original.count(b"\n") for _, original, converted in changes)
        print(f"{len(changes)} files, +{lines} lines")
        return 0
    if not changes:
        return 0
    if not allow_dirty:
        status = subprocess.run(["git", "-C", str(root), "status", "--porcelain"],
                                capture_output=True, text=True, check=True).stdout
        if status:
            print(f"Dirty repository:\n{status}", file=sys.stderr)
            return 2
    recent = [str(path.relative_to(root)) for path, _, _ in changes
              if time.time() - path.stat().st_mtime < 600]
    if recent:
        print("Recently modified targets: " + ", ".join(recent), file=sys.stderr)
        return 3
    backup = Path(backup_dir) if backup_dir else Path(tempfile.mkdtemp(prefix="thesis-convert-"))
    backup.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for path, original, _ in changes:
        relative = path.relative_to(root)
        destination = backup / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(original)
        manifest[relative.as_posix()] = hashlib.sha256(original).hexdigest()
    (backup / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    for path, _, converted in changes:
        path.write_bytes(converted)
    print(f"{len(changes)} files converted; backup: {backup}")
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("thesis_dir", type=Path)
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--allow-dirty", action="store_true")
    parser.add_argument("--backup-dir", type=Path)
    parser.add_argument("--rollback", type=Path)
    args = parser.parse_args(argv)
    if args.rollback:
        manifest = json.loads((args.rollback / "manifest.json").read_text(encoding="utf-8"))
        for name, expected in manifest.items():
            relative = Path(name)
            if relative.is_absolute() or ".." in relative.parts:
                raise ValueError(f"Invalid manifest path: {name}")
            source = args.rollback / relative
            destination = args.thesis_dir / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, destination)
            if hashlib.sha256(destination.read_bytes()).hexdigest() != expected:
                print(f"Hash mismatch: {name}", file=sys.stderr)
                return 1
        return 0
    return convert_thesis(args.thesis_dir, args.apply, args.allow_dirty, args.backup_dir)


if __name__ == "__main__":
    raise SystemExit(main())
