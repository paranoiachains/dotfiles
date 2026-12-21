#!/usr/bin/env python3
"""Fallback .docx inspector/editor for when OfficeCLI is unavailable.

Requires python-docx:
    uv run --with python-docx python docx_fallback.py inspect report.docx
    uv run --with python-docx python docx_fallback.py replace report.docx \
        --find "old text" --replace "new text" --out report.edited.docx

This tool is intentionally small. It handles inspection, validation, and
run-aware find/replace in body paragraphs, tables, headers, and footers.
For styles, tracked changes, comments, fields, or structural edits, use
OfficeCLI (preferred) instead.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import zipfile
from pathlib import Path
from typing import Iterable, Iterator, List, Optional, Tuple
from xml.etree import ElementTree as ET

try:
    from docx import Document
    from docx.document import Document as DocumentClass
    from docx.oxml.ns import qn
    from docx.table import Table
    from docx.text.paragraph import Paragraph
except ImportError:  # pragma: no cover - depends on environment
    sys.stderr.write(
        "error: python-docx is not installed.\n"
        "Run this script with uv:\n"
        "  uv run --with python-docx python "
        + (sys.argv[0] if sys.argv else "docx_fallback.py")
        + " ...\n"
        "or install it in a virtualenv: python3 -m venv .venv-docx && "
        ".venv-docx/bin/pip install python-docx\n"
    )
    raise SystemExit(2)


W_NS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
NS = {"w": W_NS}


def iter_block_items(parent) -> Iterator[object]:
    """Yield Paragraph and Table objects in document order."""
    if isinstance(parent, DocumentClass):
        parent_elm = parent.element.body
    else:
        parent_elm = parent._tc  # table cell
    for child in parent_elm.iterchildren():
        if child.tag == qn("w:p"):
            yield Paragraph(child, parent)
        elif child.tag == qn("w:tbl"):
            yield Table(child, parent)


def iter_paragraphs_in_table(table: Table) -> Iterator[Paragraph]:
    for row in table.rows:
        for cell in row.cells:
            for block in iter_block_items(cell):
                if isinstance(block, Paragraph):
                    yield block
                elif isinstance(block, Table):
                    yield from iter_paragraphs_in_table(block)


def iter_table_paragraphs(container) -> Iterator[Paragraph]:
    for table in container.tables:
        yield from iter_paragraphs_in_table(table)


def iter_body_paragraphs(doc: Document) -> Iterator[Paragraph]:
    for block in iter_block_items(doc):
        if isinstance(block, Paragraph):
            yield block
        elif isinstance(block, Table):
            yield from iter_paragraphs_in_table(block)


def unique_header_footer_parts(doc: Document):
    """Yield each defined header and footer container once."""
    seen = set()
    for section in doc.sections:
        for part in (
            section.header,
            section.footer,
            section.first_page_header,
            section.first_page_footer,
            section.even_page_header,
            section.even_page_footer,
        ):
            try:
                linked = part.is_linked_to_previous
            except Exception:
                linked = True
            if linked:
                continue
            key = id(part._element)
            if key not in seen:
                seen.add(key)
                yield part


def iter_header_footer_paragraphs(part) -> Iterator[Paragraph]:
    for paragraph in part.paragraphs:
        yield paragraph
    yield from iter_table_paragraphs(part)


def package_facts(path: Path) -> dict:
    """Inspect package parts that python-docx does not expose directly."""
    facts = {
        "comments": 0,
        "tracked_insertions": 0,
        "tracked_deletions": 0,
        "tracked_format_changes": 0,
        "tables": 0,
        "images": 0,
        "headers": 0,
        "footers": 0,
    }
    with zipfile.ZipFile(path) as zf:
        names = set(zf.namelist())
        facts["images"] = sum(
            1 for n in names if n.startswith("word/media/") and not n.endswith("/")
        )
        facts["headers"] = sum(1 for n in names if re.match(r"word/header\d+\.xml$", n))
        facts["footers"] = sum(1 for n in names if re.match(r"word/footer\d+\.xml$", n))
        for name in names:
            if not re.match(r"word/(document|header\d+|footer\d+|footnotes|endnotes)\.xml$", name):
                continue
            try:
                root = ET.fromstring(zf.read(name))
            except ET.ParseError:
                continue
            for tag, key in (
                ("ins", "tracked_insertions"),
                ("del", "tracked_deletions"),
                ("pPrChange", "tracked_format_changes"),
                ("rPrChange", "tracked_format_changes"),
                ("tblPrChange", "tracked_format_changes"),
            ):
                count = root.findall(f".//{{{W_NS}}}{tag}")
                if tag in ("pPrChange", "rPrChange", "tblPrChange"):
                    facts[key] += len(count)
                else:
                    facts[key] += len(count)
            facts["tables"] += len(root.findall(f".//{{{W_NS}}}tbl"))
        if "word/comments.xml" in names:
            try:
                root = ET.fromstring(zf.read("word/comments.xml"))
                facts["comments"] = len(root.findall(f".//{{{W_NS}}}comment"))
            except ET.ParseError:
                pass
    return facts


def cmd_inspect(args: argparse.Namespace) -> int:
    path = Path(args.file)
    if not path.is_file():
        sys.stderr.write(f"error: file not found: {path}\n")
        return 1
    try:
        doc = Document(str(path))
    except Exception as exc:
        sys.stderr.write(f"error: cannot open {path} as .docx: {exc}\n")
        return 1

    facts = package_facts(path)
    data = {
        "file": str(path),
        "title": doc.core_properties.title or "",
        "author": doc.core_properties.author or "",
        "sections": len(doc.sections),
        "body": [],
        "headers_footers": [],
        "facts": facts,
    }

    body_index = 0
    table_index = 0
    for block in iter_block_items(doc):
        if isinstance(block, Paragraph):
            body_index += 1
            data["body"].append(
                {
                    "kind": "paragraph",
                    "index": body_index,
                    "style": block.style.name if block.style is not None else "",
                    "text": block.text,
                }
            )
        elif isinstance(block, Table):
            table_index += 1
            rows = []
            for row in block.rows:
                rows.append([cell.text.replace("\n", "\\n") for cell in row.cells])
            data["body"].append({"kind": "table", "index": table_index, "rows": rows})

    for part in unique_header_footer_parts(doc):
        kind = "header" if "header" in type(part).__name__.lower() else "footer"
        paragraphs = [p.text for p in iter_header_footer_paragraphs(part)]
        if any(paragraphs):
            data["headers_footers"].append({"kind": kind, "paragraphs": paragraphs})

    if args.json:
        print(json.dumps(data, ensure_ascii=False, indent=2))
        return 0

    print(f"File: {path}")
    if data["title"] or data["author"]:
        print(f"Title: {data['title'] or '-'} | Author: {data['author'] or '-'}")
    c = facts
    print(
        f"Sections: {data['sections']} | Tables: {c['tables']} | Images: {c['images']} | "
        f"Headers: {c['headers']} | Footers: {c['footers']}"
    )
    if c["comments"] or c["tracked_insertions"] or c["tracked_deletions"]:
        print(
            "Warnings: "
            f"comments={c['comments']}, tracked_ins={c['tracked_insertions']}, "
            f"tracked_del={c['tracked_deletions']}. Use OfficeCLI for these."
        )
    print("\nBody:")
    for item in data["body"]:
        if item["kind"] == "paragraph":
            style = f" [{item['style']}]" if item["style"] and item["style"] != "Normal" else ""
            print(f"  P{item['index']:03d}{style}: {item['text']}")
        else:
            print(f"  TABLE{item['index']:03d}:")
            for r, row in enumerate(item["rows"], 1):
                print(f"    R{r}: " + " | ".join(row))
    if data["headers_footers"]:
        print("\nHeaders/Footers:")
        for part in data["headers_footers"]:
            print(f"  {part['kind']}: " + " / ".join(part["paragraphs"]))
    return 0


def locate_run(run_ranges: List[Tuple[int, int]], pos: int) -> int:
    """Return the run index containing character offset pos (or insertion point)."""
    for idx, (start, end) in enumerate(run_ranges):
        if start <= pos < end:
            return idx
    # pos is at the end of the paragraph or falls on an empty-run boundary.
    for idx in range(len(run_ranges) - 1, -1, -1):
        start, end = run_ranges[idx]
        if pos >= start:
            return idx
    return 0


def append_range(new_texts: List[str], full: str, run_ranges: List[Tuple[int, int]], a: int, b: int) -> None:
    """Copy full[a:b] into new_texts, preserving which run each character came from."""
    if a >= b:
        return
    for idx, (start, end) in enumerate(run_ranges):
        lo = max(a, start)
        hi = min(b, end)
        if lo < hi:
            new_texts[idx] += full[lo:hi]


def replace_in_paragraph(
    paragraph: Paragraph,
    pattern: re.Pattern,
    replacement: str,
    is_regex: bool,
    limit: Optional[int],
) -> List[dict]:
    runs = paragraph.runs
    if not runs:
        return []
    texts = [run.text or "" for run in runs]
    full = "".join(texts)
    if not full:
        return []

    matches = [m for m in pattern.finditer(full) if m.end() > m.start()]
    if limit is not None:
        matches = matches[:limit]
    if not matches:
        return []

    run_ranges: List[Tuple[int, int]] = []
    cursor = 0
    for text in texts:
        run_ranges.append((cursor, cursor + len(text)))
        cursor += len(text)

    new_texts = [""] * len(runs)
    pos = 0
    applied = []
    for m in matches:
        append_range(new_texts, full, run_ranges, pos, m.start())
        run_idx = locate_run(run_ranges, m.start())
        piece = m.expand(replacement) if is_regex else replacement
        new_texts[run_idx] += piece
        applied.append({"before": m.group(0), "after": piece})
        pos = m.end()
    append_range(new_texts, full, run_ranges, pos, len(full))

    for run, text in zip(runs, new_texts):
        if (run.text or "") != text:
            run.text = text
    return applied


def cmd_replace(args: argparse.Namespace) -> int:
    src = Path(args.file)
    if not src.is_file():
        sys.stderr.write(f"error: file not found: {src}\n")
        return 1
    if args.find == "":
        sys.stderr.write("error: --find must not be empty\n")
        return 2

    if args.out:
        dst = Path(args.out)
    else:
        dst = src.with_name(src.stem + ".edited" + src.suffix)
    if dst.resolve() == src.resolve():
        # Allowed when explicitly requested, but warn on stderr.
        sys.stderr.write(f"note: writing in place to {src}\n")

    try:
        doc = Document(str(src))
    except Exception as exc:
        sys.stderr.write(f"error: cannot open {src} as .docx: {exc}\n")
        return 1

    flags = re.IGNORECASE if args.ignore_case else 0
    raw_pattern = args.find if args.regex else re.escape(args.find)
    try:
        pattern = re.compile(raw_pattern, flags)
    except re.error as exc:
        sys.stderr.write(f"error: invalid regex: {exc}\n")
        return 2

    remaining = args.count if args.count and args.count > 0 else None
    all_applied = []

    def process(label: str, paragraphs: Iterable[Paragraph]) -> None:
        nonlocal remaining
        for p_index, paragraph in enumerate(paragraphs, 1):
            if remaining is not None and remaining <= 0:
                return
            applied = replace_in_paragraph(paragraph, pattern, args.replace, args.regex, remaining)
            if remaining is not None:
                remaining -= len(applied)
            for item in applied:
                item["location"] = f"{label}:{p_index}"
                all_applied.append(item)

    process("body", iter_body_paragraphs(doc))
    for part_index, part in enumerate(unique_header_footer_parts(doc), 1):
        kind = "header" if "header" in type(part).__name__.lower() else "footer"
        process(f"{kind}{part_index}", iter_header_footer_paragraphs(part))

    result = {
        "success": bool(all_applied),
        "input": str(src),
        "output": str(dst),
        "replaced": len(all_applied),
        "changes": all_applied[:50],
    }
    if not all_applied:
        if args.json:
            print(json.dumps(result, ensure_ascii=False, indent=2))
        else:
            sys.stderr.write(f"No match for {args.find!r}; no output written.\n")
        return 1

    dst.parent.mkdir(parents=True, exist_ok=True)
    doc.save(str(dst))
    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print(f"Replaced {len(all_applied)} occurrence(s). Wrote: {dst}")
        for item in all_applied[:20]:
            print(f"  {item['location']}: {item['before']!r} -> {item['after']!r}")
        if len(all_applied) > 20:
            print(f"  ... and {len(all_applied) - 20} more")
    return 0


def cmd_validate(args: argparse.Namespace) -> int:
    path = Path(args.file)
    result = {"file": str(path), "valid": False, "errors": []}
    if not path.is_file():
        result["errors"].append("file not found")
    else:
        try:
            with zipfile.ZipFile(path) as zf:
                bad = zf.testzip()
                if bad:
                    result["errors"].append(f"corrupt zip member: {bad}")
                xml_parts = [n for n in zf.namelist() if n.endswith(".xml") or n.endswith(".rels")]
                for name in xml_parts:
                    try:
                        ET.fromstring(zf.read(name))
                    except ET.ParseError as exc:
                        result["errors"].append(f"{name}: {exc}")
            opened = Document(str(path))
            _ = len(opened.paragraphs)
        except Exception as exc:
            result["errors"].append(str(exc))
    result["valid"] = not result["errors"]

    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    elif result["valid"]:
        print(f"OK: {path} is a readable zip/XML package and opens in python-docx.")
    else:
        print(f"INVALID: {path}", file=sys.stderr)
        for err in result["errors"]:
            print(f"  - {err}", file=sys.stderr)
    return 0 if result["valid"] else 1


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)

    p_inspect = sub.add_parser("inspect", help="print document outline, tables, and headers/footers")
    p_inspect.add_argument("file")
    p_inspect.add_argument("--json", action="store_true")
    p_inspect.set_defaults(func=cmd_inspect)

    p_replace = sub.add_parser("replace", help="run-aware find/replace across body, tables, headers, footers")
    p_replace.add_argument("file")
    p_replace.add_argument("--find", required=True)
    p_replace.add_argument("--replace", required=True)
    p_replace.add_argument("--regex", action="store_true", help="treat --find as a Python regex")
    p_replace.add_argument("--ignore-case", action="store_true")
    p_replace.add_argument("--count", type=int, default=0, help="replace at most N occurrences (default: all)")
    p_replace.add_argument("--out", help="output path (default: <name>.edited.docx; original is untouched)")
    p_replace.add_argument("--json", action="store_true")
    p_replace.set_defaults(func=cmd_replace)

    p_validate = sub.add_parser("validate", help="check zip/XML integrity and that python-docx can open it")
    p_validate.add_argument("file")
    p_validate.add_argument("--json", action="store_true")
    p_validate.set_defaults(func=cmd_validate)

    return parser


def main(argv: Optional[List[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
