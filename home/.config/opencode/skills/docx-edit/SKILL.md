---
name: DOCX Edit
description: Edit existing Microsoft Word .docx files while preserving layout and formatting. Use when asked to change text, tables, styles, headers/footers, comments, or tracked changes in a .docx. Prefers OfficeCLI, with python-docx or direct OOXML fallbacks.
---

# DOCX Edit

Inspect and modify existing `.docx` files with targeted, minimal changes. Preserve the document's template, styles, numbering, sections, headers/footers, and relationships unless the user explicitly asks to restyle it.

## Choose the tool

1. **OfficeCLI (preferred).** Check once:

   ```bash
   command -v officecli && officecli --version
   ```

   Use it for all structure-aware edits: text replacement, paragraphs, runs, tables, styles, headers/footers, fields, TOC, comments, tracked changes, images, and validation.

   If missing and installation is permitted, install it (macOS/Linux):

   ```bash
   curl -fsSL https://d.officecli.ai/install.sh | bash
   # or: npm install -g @officecli/officecli
   ```

2. **python-docx fallback.** Use the bundled helper at `scripts/docx_fallback.py` (relative to this skill's directory) for inspection, text validation, and run-aware find/replace in body paragraphs, tables, headers, and footers. It needs `python-docx`:

   ```bash
   uv run --with python-docx python scripts/docx_fallback.py --help
   # or with an existing venv:
   .venv-docx/bin/python scripts/docx_fallback.py --help
   ```

   Use a short python-docx script for simple paragraph/table/style edits the helper does not cover. See **Fallback** below for limits.

3. **Direct OOXML (last resort).** Use `zipfile` + `xml.etree.ElementTree`/`lxml` when a part is not exposed by python-docx (comments, tracked changes, fields, footnotes, text boxes). Rewrite the ZIP preserving every original entry, especially `[Content_Types].xml` and `.rels` files.

4. **Renderers (verification only).** LibreOffice/`soffice`, Word, or `officecli view html/screenshot` are for rendering and visual checks, not for content editing. Do not round-trip a `.docx` through Pandoc or LibreOffice to edit text; that can change layout and styles.

Do not change the requested output format. If the input is legacy `.doc`, convert to `.docx` first and state that conversion may affect layout.

## Safety rules

- **Work on a copy by default.** Write to the user's requested output path, or `<name>.edited.docx` if none was given. If the user explicitly requires in-place editing, back up the original first (`cp -- "$FILE" "$FILE.bak"`) and keep the backup out of delivery.
- **Check for Word locks.** If `~$<name>.docx` exists next to the file or the user has the document open, ask them to close it before editing.
- **Never edit blind.** Read the relevant text/structure first and record the before-state (for example `officecli view "$FILE" text > /tmp/before.txt`).
- **Make the smallest edit that satisfies the request.** Preserve surrounding runs, fields, bookmarks, comments, and section breaks. Do not restyle the whole document unless asked.
- **No silent misses.** Find/replace is case-sensitive in OfficeCLI and returns success even with zero matches. Check `matched` in `--json`, or verify the text after editing. If the target is not found or is ambiguous, stop and report it.
- **Be careful with tracked/commented documents.** Prefer OfficeCLI for documents with tracked changes or comments. python-docx may not see or preserve those constructs reliably.
- **Report truthfully.** Say what changed, where the output is, and anything not verified (for example TOC page numbers that need Word to update, or visuals not rendered).

## Workflow

### 1. Locate and scope the change

Identify the input file, the exact change requested, and the desired output path. If "the document" or "the paragraph" is ambiguous, ask a short clarifying question rather than guessing.

### 2. Inspect before editing

With OfficeCLI:

```bash
FILE="path/to/report.docx"

officecli open "$FILE"
officecli view "$FILE" outline
officecli view "$FILE" text --start 1 --end 120
officecli view "$FILE" issues
officecli query "$FILE" 'p:contains("old text")' --json
officecli get "$FILE" '/body/p[2]' --depth 2 --json
```

- `outline` gives the heading tree, sections, tables, TOC, and tracked-change presence.
- `text` shows paragraph paths such as `[/body/p[2]]`; use those paths for `get`/`set`.
- For large documents, locate target text with `query` or `view text --start/--end`; do not dump the whole body into context.
- Prefer stable `@paraId=...` paths returned by `get`/`query` when doing multiple operations. Positional `[N]` paths are 1-based and shift after inserts/removes.

Without OfficeCLI:

```bash
uv run --with python-docx python scripts/docx_fallback.py inspect "$FILE"
```

### 3. Snapshot the original

```bash
cp -- "$FILE" "$FILE.bak"
officecli view "$FILE" text > /tmp/docx-before.txt
```

### 4. Apply the edit

Use the OfficeCLI recipes below, or the fallback helper. Run mutating commands one at a time and check each exit code; use `batch` for many independent changes.

### 5. Save, close, and verify

```bash
officecli save "$FILE"      # flush while keeping the resident warm
officecli close "$FILE"     # flush and release before another tool reads the file
officecli validate "$FILE"
```

Then verify the actual change and the absence of collateral damage. See **Verification**.

### 6. Report

State the output path, a short summary of changes (counts/locations), and any caveats. Include if you could not do a visual check.

## OfficeCLI recipes

All commands below assume `FILE` is set and paths are quoted (shells expand `[N]`). Run `officecli help docx <element>` or `officecli help docx <verb> <element>` whenever a property name or value is uncertain; help is authoritative for the installed version.

### Shell quoting rules

- Always quote paths: `'/body/p[2]'`, not `/body/p[2]`.
- Single-quote any value containing `$`: `--prop text='$100M'` or `--replace '$100M'`. Unquoted `$100M` in a double-quoted shell string becomes `M`.
- In `--prop text=`, `\n` starts a new paragraph, `\v` is a soft line break, and `\t` is a tab. Use `\\n` for a literal backslash-n. In batch JSON, use real JSON escapes (`"\n"`, `"\u000b"`).
- `--prop` is required for all properties; there is no `--name`/`--text` flag.

### Replace text (normal and tracked)

```bash
# Literal replace across the whole document (body, tables, headers, footers where supported)
officecli set "$FILE" / --find 'old text' --replace 'new text' --json

# Regex replace (Python-style syntax; backreferences work)
officecli set "$FILE" / --find '(\d+)M' --replace '$1 billion' --prop regex=true --json

# Case-insensitive regex
officecli set "$FILE" / --find '(?i)error' --prop regex=true --replace 'issue' --json

# Regex formatting in place (no replacement)
officecli set "$FILE" / --find '\d+%' --prop regex=true --prop color=red

# Tracked find & replace (shows as a revision in Word)
officecli set "$FILE" / --find 'old text' --replace 'new text' --prop revision.author='Alice' --json

# Narrow the search to one paragraph/run or to a header/footer
officecli set "$FILE" '/body/p[2]' --find 'old' --replace 'new' --json
officecli set "$FILE" '/header[1]' --find 'old' --replace 'new' --json

# Format matched text in place (no replacement)
officecli set "$FILE" '/body/p[2]' --find 'important' --prop bold=true --prop color=C00000
```

- Without `--json`, a zero-match replace looks like success. Always check `matched` or `view text`.
- If a replacement spans differently formatted runs, check the result's formatting and fix it with `--find` formatting or targeted run/`range=` edits.

### Rewrite, insert, or remove paragraphs

```bash
# Rewrite an entire paragraph (collapses its runs into the paragraph's formatting;
# use find/replace or range formatting when inline formatting must be preserved)
officecli set "$FILE" '/body/p[2]' --prop text='Entirely new paragraph text.'

# Append a new paragraph at the end of the body
officecli add "$FILE" /body --type paragraph --prop text='New closing paragraph.' --prop style=Normal

# Insert after/before an existing element
officecli add "$FILE" /body --type paragraph --after '/body/p[2]' --prop text='Inserted paragraph.'
officecli add "$FILE" /body --type paragraph --before '/body/p[5]' --prop text='Inserted before.'
# Text-anchored insertion (block types may split the anchor paragraph):
officecli add "$FILE" '/body/p[2]' --type run --after 'find:old text' --prop text=' (note)'

# Remove a paragraph/table/image
officecli remove "$FILE" '/body/p[7]'
```

- Set styles explicitly on new paragraphs (`style=Normal`, `Heading1`, etc.); a new paragraph can inherit the previous heading style.
- Use `spaceBefore`/`spaceAfter` for spacing instead of inserting empty paragraphs.
- `--index` is 0-based and inserts shift later content; for multiple inserts prefer `--after`/`--before` with stable paths.

### Formatting and styles

```bash
# Run/character formatting
officecli set "$FILE" '/body/p[2]/r[1]' --prop bold=true --prop italic=true --prop color=1F4E79 --prop size=11pt

# Character-span formatting by 0-based, half-open offsets
officecli set "$FILE" '/body/p[2]' --prop range=6:11 --prop bold=true

# Paragraph formatting
officecli set "$FILE" '/body/p[2]' --prop align=justify --prop spaceAfter=6pt --prop lineSpacing=1.15x --prop indent=720

# List item (listStyle is a paragraph property, not a run property)
officecli add "$FILE" /body --type paragraph --prop text='First point' --prop listStyle=bullet

# Change a style definition (affects every paragraph using that style)
officecli set "$FILE" '/styles/Heading1' --prop size=20pt --prop bold=true --prop color=1F4E79
```

- Prefer editing an existing style definition over applying inline overrides everywhere.
- Borders use `STYLE;SIZE;COLOR;SPACE`, for example `--prop pbdr.bottom='single;6;1F4E79;0'`.

### Tables

```bash
# Read the table structure first
officecli get "$FILE" '/body/tbl[1]' --depth 3

# Fill a row via c1..cN shortcuts (text only)
officecli set "$FILE" '/body/tbl[1]/tr[1]' --prop header=true --prop c1=Region --prop c2=Revenue

# Cell/paragraph/run formatting goes on the cell, not the row
officecli set "$FILE" '/body/tbl[1]/tr[1]/tc[1]' --prop fill=1F4E79
officecli set "$FILE" '/body/tbl[1]/tr[1]/tc[1]/p[1]/r[1]' --prop bold=true --prop color=FFFFFF
officecli set "$FILE" '/body/tbl[1]/tr[2]/tc[2]/p[1]' --prop align=right

# Add/remove rows
officecli add "$FILE" '/body/tbl[1]' --type row --prop c1=APAC --prop c2=150
officecli remove "$FILE" '/body/tbl[1]/tr[3]'
```

- If a cell is empty, set its text first via row `cN` before formatting `tc[N]/p[1]/r[1]`; empty cells have no run.
- Row `set` only supports `height`, `header`, and `cN` text; formatting is per-cell.

### Headers, footers, page numbers

```bash
# Footer with a live PAGE field
officecli add "$FILE" / --type footer --prop type=default --prop align=center --prop size=9pt --prop text='Page ' --prop field=page

# Different first page (e.g. no page number on a cover)
officecli add "$FILE" / --type footer --prop type=first --prop text=''

# Edit existing header/footer text
officecli set "$FILE" '/header[1]' --find 'DRAFT' --replace 'FINAL' --json
```

- Check fields structurally, not by visible text: `officecli get "$FILE" '/footer[1]' --depth 3` should show `fieldChar begin`, `instrText`, `separate`, cached value, `end`; a single plain run `"Page 1"` is static text, not a live field.
- Do not use `set differentFirstPage=true`; add a first-type footer/header instead.

### Lists

```bash
officecli add "$FILE" /body --type paragraph --prop text='First item' --prop listStyle=bullet
officecli add "$FILE" /body --type paragraph --prop text='Second item' --prop listStyle=ordered
```

For multi-level legal-style numbering, create `abstractNum` and `num` definitions under `/numbering` and set `numId`/`ilvl` (or `numLevel`) on paragraphs. Existing list paragraphs can be extended by adding a new paragraph with the same `listStyle`/`numId`; check continuation with `officecli query "$FILE" 'paragraph[numId>0]'`.

### Comments and tracked changes

```bash
# Comment anchored to a paragraph
officecli add "$FILE" '/body/p[4]' --type comment --prop author='Reviewer' --prop text='Please verify this figure.'
officecli query "$FILE" 'comment[done=false]' --json

# Reply to and resolve a comment
officecli add "$FILE" '/body/p[4]' --type comment --prop author='Author' --prop parentId=1 --prop text='Fixed.'
officecli set "$FILE" '/comments/comment[1]' --prop done=true

# Inspect and accept/reject revisions
officecli query "$FILE" revision --json
officecli set "$FILE" /revision --prop revision.action=accept
officecli set "$FILE" /revision --prop revision.action=reject
officecli set "$FILE" '/revision[@author=Alice]' --prop revision.action=accept
```

- Do not mix creation keys (`revision.type`, `revision.author`, `revision.date`) with `revision.action` in the same `set` call.
- For tracked insert/delete of existing runs, use `find`+`replace` with `revision.author`, or raw-set XML as a last resort. See `officecli help docx revision` and `officecli help docx run`.

### Batch multiple edits

```bash
cat <<'EOF' | officecli batch "$FILE" --json
[
  {"command":"set","path":"/body/p[1]/r[1]","props":{"bold":"true"}},
  {"command":"set","path":"/body/p[2]","props":{"align":"center"}},
  {"command":"set","path":"/body/tbl[1]/tr[1]/tc[1]","props":{"fill":"1F4E79"}}
]
EOF
```

Batch items are atomic by default: if any item fails, the whole batch rolls back. Check `success` and item results in the JSON. Use `--best-effort` only when partial application is acceptable.

### Fields, TOC, images, and raw XML

- **TOC:** only insert after real Heading-styled paragraphs exist. Add with `officecli add "$FILE" /body --type toc --prop levels='1-3' --prop title='Table of Contents' --prop hyperlinks=true --index 0`. OfficeCLI cannot compute page numbers; set fields to update on open:

  ```bash
  officecli set "$FILE" /settings --prop updateFields=true
  ```

  Tell the user the TOC page numbers will update when Word opens/recalculates fields. Do not claim they are final.

- **Pictures:** must be in a run/paragraph context; always set alt text:
  `officecli add "$FILE" '/body/p[5]' --type picture --prop src=chart.png --prop width=5in --prop alt='Revenue chart'`.
- **Hyperlinks:** external `--prop url=...`; internal `--prop anchor=bookmarkName` (not `url="#..."`).
- **Raw XML:** use `officecli raw "$FILE" <part>` to inspect and `officecli raw-set "$FILE" <part> --xpath '...' --action replace --xml '...'` as a last resort. Prefer typed props and dotted OOXML props first. Always save and validate afterward.

## Fallback: python-docx

### Bundled helper

Resolve `scripts/docx_fallback.py` relative to this skill's directory. It uses `python-docx` and never edits the input unless `--out` points to it.

```bash
# Use the absolute path to this skill's scripts/docx_fallback.py
SK="<skill-base-dir>/scripts/docx_fallback.py"

# Print body paragraphs, tables, headers/footers, and package warnings
uv run --with python-docx python "$SK" inspect "$FILE"

# Replace text across run boundaries; writes report.edited.docx by default
uv run --with python-docx python "$SK" replace "$FILE" \
  --find 'Draft revenue was $100M' --replace 'Final revenue was $120M' \
  --out report.edited.docx --json

# Regex (Python syntax, backreferences work), optional global count
uv run --with python-docx python "$SK" replace "$FILE" \
  --find '(\d+)M' --replace '\1 billion' --regex --count 2 --out report.edited.docx

# Verify zip/XML integrity and that python-docx can reopen the result
uv run --with python-docx python "$SK" validate report.edited.docx
```

Behavior and limits:

- Replacement is case-sensitive unless `--ignore-case`; `--count` is a global limit across all locations.
- Text spanning multiple runs is handled. The replacement inherits the formatting of the first matched run, and the matched text in later runs is cleared.
- Covers body paragraphs, table cell paragraphs (including nested tables), and defined headers/footers. It does not cover text boxes, footnotes/endnotes, comments, or text inside tracked-change elements; use OfficeCLI for those.
- If no match is found, it exits 1 and writes nothing.
- It checks for comments and tracked changes in `inspect`; treat those as a warning to verify carefully or switch to OfficeCLI.

### Custom python-docx edits

For edits the helper does not cover, use a short script and save to an output path, then verify. Typical targets:

```python
from docx import Document

doc = Document("input.docx")
doc.paragraphs[2].text = "New paragraph text"       # collapses runs
for row in doc.tables[0].rows:
    for cell in row.cells:
        for p in cell.paragraphs:
            p.text = p.text.replace("old", "new")
doc.sections[0].footer.paragraphs[0].text = "Confidential"
doc.save("output.docx")
```

- Prefer editing `run.text` or `style` objects when formatting must be preserved; `paragraph.text = ...` resets inline run formatting.
- python-docx can add paragraphs/tables, set styles, headers/footers, and images, but has limited support for comments, tracked changes, fields, and content controls. For those, switch to OfficeCLI or direct OOXML.

## Direct OOXML (last resort)

Use when OfficeCLI and python-docx cannot express the edit:

1. Copy the file and inspect the ZIP: `unzip -l "$FILE"`.
2. Read the relevant part with `unzip -p "$FILE" word/document.xml` or `officecli raw "$FILE" /document`.
3. Make a focused XML edit, then rewrite the ZIP preserving **all** entries and compression. Never rebuild a DOCX from only `word/document.xml`.
4. Reopen with `python-docx` and run `officecli validate` if available.

Key facts: paragraph text lives in `<w:t>` inside `<w:r>` runs; tracked deletions use `<w:delText>`; fields use `fldChar` begin/instrText/separate/result/end; comments use `commentRangeStart`/`commentRangeEnd`/`commentReference`. Be conservative and verify the rendered text afterward.

## Verification

Run these checks proportional to the edit; all should pass before delivery:

```bash
FILE="path/to/report.docx"

# 1. Schema/package validity
officecli validate "$FILE"          # expect: Validation passed: no errors found.

# 2. Re-read the changed region and look for new issues
officecli view "$FILE" text | sed -n '1,80p'
officecli view "$FILE" issues

# 3. Check the target text and absence of the old text
officecli query "$FILE" 'p:contains("new text")' --json
officecli query "$FILE" 'p:contains("old text")' --json

# 4. Optional visual check
officecli view "$FILE" html         # read the returned HTML path
# or, if LibreOffice is installed:
soffice --headless --convert-to pdf --outdir /tmp "$FILE"
```

Fallback checks:

```bash
unzip -t "$FILE"
uv run --with python-docx python scripts/docx_fallback.py validate "$FILE"
uv run --with python-docx python scripts/docx_fallback.py inspect "$FILE"
```

For a large edit, compare before/after text (`diff -u /tmp/docx-before.txt /tmp/docx-after.txt`) and confirm the diff contains only intended changes. Do not claim visual verification if you could not render or view the document; say what was checked instead.

## Pitfalls

| Pitfall | Correct approach |
| --- | --- |
| Unquoted paths like `/body/p[1]` | Quote every path: `'/body/p[1]'` |
| Unquoted `$100M` in shell | Use single quotes: `--prop text='$100M'` |
| Assuming `--find` reports no match | Use `--json` and check `matched`; verify text |
| Editing a file still open in Word | Ask the user to close it; check for `~$*.docx` lock files |
| Formatting a table row for cell fill/color | Apply fill/color on the cell or its run, not the row |
| Setting `listStyle` on a run | `listStyle` belongs on the paragraph |
| Using `[last]` | Use `[last()]` with parentheses |
| Mixing `--index` (0-based) and `[N]` (1-based) | Keep the bases straight; prefer stable paths and `--before`/`--after` |
| Adding empty paragraphs for spacing | Use `spaceBefore`/`spaceAfter` |
| Expecting TOC/PAGE cached values to be final | Set `updateFields=true`; verify field structure, note Word recalculation |
| Replacing entire paragraph when only one word should change | Use `--find`/`--replace` or `range=` to preserve formatting |
| Treating `validate` as visual QA | Also inspect text, issues, and render when possible |
| Ignoring exit code 2 / partial warnings | Exit 2 means caveats; with `--json`, check `success` and warnings |
| Using double quotes around `$` values or regex backreferences | Single-quote them: `'$1 billion'`, `'$100M'` |
| Using python-docx on tracked-change documents without checking | Prefer OfficeCLI; inspect warnings and verify revisions remain |
| Passing `revision.action` with `revision.type`/`revision.author` | Use them in separate `set` calls |
