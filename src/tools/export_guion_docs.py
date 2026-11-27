# -*- coding: utf-8 -*-
"""
export_guion_docs.py
====================
Converts mods/dead_channel/docs/GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.md into:
  1. GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.docx (optimized for Google Docs import)
  2. GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.pdf  (editorial Typst A4 reader edition)
Also renders 2 PNG sample pages to scratch/ for visual QA.
"""

from __future__ import annotations

import pathlib
import re
from dataclasses import dataclass
from typing import Any

import docx
import typst
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn
from docx.shared import Cm, Pt, RGBColor

MOD_ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS_DIR = MOD_ROOT / "docs"
MD_PATH = DOCS_DIR / "GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.md"
DOCX_PATH = DOCS_DIR / "GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.docx"
TYP_PATH = DOCS_DIR / "GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.typ"
PDF_PATH = DOCS_DIR / "GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.pdf"
QA_DIR = DOCS_DIR / "_qa_preview"


@dataclass
class Block:
    kind: str  # h1, h2, h3, h4, h5, hr, table, quote, bullet, ordered, choice, stage, para
    data: Any


def parse_inline(text: str) -> list[tuple[str, str]]:
    """Parses **bold** (allowing nested *italic* or `code`), *italic*, and `code` cleanly."""
    tokens: list[tuple[str, str]] = []
    # Match **`code`** or **bold with optional inner *italic* / `code`** cleanly
    i = 0
    n = len(text)
    buf: list[str] = []

    def flush() -> None:
        if buf:
            tokens.append(("text", "".join(buf)))
            buf.clear()

    while i < n:
        if text.startswith("**", i):
            # Find closing ** taking care of nested *italic* right before ***
            close = text.find("**", i + 2)
            # Handle *** at end when bold ends with italic e.g. **Canal / *Dead***
            if close != -1 and close + 2 < n and text[close + 2] == "*":
                close += 1
            if close != -1:
                flush()
                inner = text[i + 2 : close]
                # Split inner on *...* or `...` while keeping bold
                sub_pat = re.compile(r"(\*[^*]+\*|`[^`]+`)")
                pos = 0
                for m in sub_pat.finditer(inner):
                    if m.start() > pos:
                        tokens.append(("bold", inner[pos : m.start()]))
                    tok = m.group(0)
                    if tok.startswith("*"):
                        tokens.append(("bold_italic", tok[1:-1]))
                    else:
                        tokens.append(("bold_code", tok[1:-1]))
                    pos = m.end()
                if pos < len(inner):
                    tokens.append(("bold", inner[pos:]))
                i = close + 2
                continue
        if text[i] == "*":
            close = text.find("*", i + 1)
            if close != -1 and "\n" not in text[i:close]:
                flush()
                tokens.append(("italic", text[i + 1 : close]))
                i = close + 1
                continue
        if text[i] == "`":
            close = text.find("`", i + 1)
            if close != -1 and "\n" not in text[i:close]:
                flush()
                tokens.append(("code", text[i + 1 : close]))
                i = close + 1
                continue
        buf.append(text[i])
        i += 1
    flush()
    return tokens


def strip_md(text: str) -> str:
    return re.sub(r"\*\*([^*]+)\*\*|\*([^*]+)\*|`([^`]+)`", r"\1\2\3", text)


def parse_markdown(md_text: str) -> list[Block]:
    lines = md_text.splitlines()
    blocks: list[Block] = []
    i = 0
    n = len(lines)

    while i < n:
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            i += 1
            continue

        if stripped == "---":
            blocks.append(Block("hr", None))
            i += 1
            continue

        # Headings (# .. #####)
        hm = re.match(r"^(#{1,5})\s+(.*)$", stripped)
        if hm:
            lvl = len(hm.group(1))
            blocks.append(Block(f"h{lvl}", hm.group(2).strip()))
            i += 1
            continue

        # Tables (| ... |)
        if stripped.startswith("|") and i + 1 < n and lines[i + 1].strip().startswith("|") and "---" in lines[i + 1]:
            tlines = []
            while i < n and lines[i].strip().startswith("|"):
                tlines.append(lines[i].strip())
                i += 1
            rows = []
            for r_idx, tl in enumerate(tlines):
                if r_idx == 1:
                    continue  # separator
                cells = [c.strip() for c in tl.strip("|").split("|")]
                rows.append(cells)
            if rows:
                blocks.append(Block("table", rows))
            continue

        # Blockquotes (> ...)
        if stripped.startswith(">"):
            qlines = []
            while i < n and lines[i].strip().startswith(">"):
                q = re.sub(r"^>\s?", "", lines[i].strip())
                if q:
                    qlines.append(q)
                i += 1
            blocks.append(Block("quote", qlines))
            continue

        # Choice header line: - **[AZUL ...]** or - **[AMARILLA ...]**
        cm = re.match(r"^-\s+\*\*\[(AZUL|AMARILLA)([^\]]*)\]\*\*(.*)$", stripped)
        if cm:
            color_tag = cm.group(1)
            title = f"[{color_tag}{cm.group(2)}]{cm.group(3)}"
            sub_lines = []
            i += 1
            while i < n:
                nxt = lines[i]
                nst = nxt.strip()
                if not nst:
                    i += 1
                    break
                if nst.startswith("- **[") or nst == "---" or nst.startswith("#"):
                    break
                if nst.startswith(">"):
                    sub_lines.append(("quote", re.sub(r"^>\s?", "", nst)))
                elif nst.startswith("*[") and nst.endswith("]*"):
                    sub_lines.append(("stage", nst[2:-2]))
                else:
                    sub_lines.append(("text", nst))
                i += 1
            blocks.append(Block("choice", {"color": color_tag, "title": title, "body": sub_lines}))
            continue

        # Bullets
        if re.match(r"^-\s+", stripped):
            items = []
            while i < n and re.match(r"^-\s+", lines[i].strip()):
                items.append(re.sub(r"^-\s+", "", lines[i].strip()))
                i += 1
            blocks.append(Block("bullet", items))
            continue

        # Ordered list
        if re.match(r"^\d+\.\s+", stripped):
            items = []
            while i < n and re.match(r"^\d+\.\s+", lines[i].strip()):
                items.append(re.sub(r"^\d+\.\s+", "", lines[i].strip()))
                i += 1
            blocks.append(Block("ordered", items))
            continue

        # Stage direction *[...]* or *(...)* standalone
        if (stripped.startswith("*[") and stripped.endswith("]*")) or (stripped.startswith("*(") and stripped.endswith(")*")):
            blocks.append(Block("stage", stripped[1:-1]))
            i += 1
            continue

        # Normal paragraph (coalesce consecutive plain lines)
        plines = [stripped]
        i += 1
        while i < n:
            nxt = lines[i].strip()
            if (
                not nxt
                or nxt == "---"
                or nxt.startswith("#")
                or nxt.startswith(">")
                or nxt.startswith("|")
                or re.match(r"^-\s+", nxt)
                or re.match(r"^\d+\.\s+", nxt)
                or (nxt.startswith("*[") and nxt.endswith("]*"))
            ):
                break
            plines.append(nxt)
            i += 1
        blocks.append(Block("para", " ".join(plines)))

    return blocks


# ===========================================================================
# 1. DOCX BUILDER (GOOGLE DOCS OPTIMIZED)
# ===========================================================================

def set_paragraph_shading_and_border(para, fill_hex: str | None = None, left_hex: str | None = None, left_sz: int = 18) -> None:
    pPr = para._p.get_or_add_pPr()
    if fill_hex:
        shd = parse_xml(f'<w:shd {nsdecls("w")} w:val="clear" w:color="auto" w:fill="{fill_hex}"/>')
        pPr.append(shd)
    if left_hex:
        pBdr = parse_xml(
            f'<w:pBdr {nsdecls("w")}>'
            f'  <w:left w:val="single" w:sz="{left_sz}" w:space="10" w:color="{left_hex}"/>'
            f'</w:pBdr>'
        )
        pPr.append(pBdr)


def set_cell_shading(cell, fill_hex: str) -> None:
    tcPr = cell._tc.get_or_add_tcPr()
    shd = parse_xml(f'<w:shd {nsdecls("w")} w:val="clear" w:color="auto" w:fill="{fill_hex}"/>')
    tcPr.append(shd)


def set_table_borders(table, border_hex: str = "D1D5DB") -> None:
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'  <w:top w:val="single" w:sz="4" w:space="0" w:color="{border_hex}"/>'
        f'  <w:bottom w:val="single" w:sz="4" w:space="0" w:color="{border_hex}"/>'
        f'  <w:insideH w:val="single" w:sz="4" w:space="0" w:color="{border_hex}"/>'
        f'  <w:left w:val="none"/><w:right w:val="none"/><w:insideV w:val="none"/>'
        f'</w:tblBorders>'
    )
    tblPr.append(borders)


def add_inline_runs(para, text: str, base_color: RGBColor = RGBColor(0x1F, 0x24, 0x2D), base_size: float = 10.5) -> None:
    for kind, val in parse_inline(text):
        run = para.add_run(val)
        run.font.name = "Consolas" if kind in ("code", "bold_code") else "Georgia"
        run.font.size = Pt(9.5 if kind in ("code", "bold_code") else base_size)
        if kind in ("bold", "bold_italic", "bold_code"):
            run.bold = True
            if kind == "bold_italic":
                run.italic = True
            if "[NARRADOR" in val:
                run.font.color.rgb = RGBColor(0x9A, 0x34, 0x12)
            elif kind == "bold_code":
                run.font.color.rgb = RGBColor(0x6D, 0x28, 0xD9)
            else:
                run.font.color.rgb = RGBColor(0x11, 0x18, 0x27)
        elif kind == "italic":
            run.italic = True
            run.font.color.rgb = base_color
        elif kind == "code":
            run.font.color.rgb = RGBColor(0x6D, 0x28, 0xD9)
        else:
            run.font.color.rgb = base_color


def build_docx(blocks: list[Block]) -> None:
    doc = docx.Document()
    for sec in doc.sections:
        sec.page_width = Cm(21.0)
        sec.page_height = Cm(29.7)
        sec.top_margin = Cm(2.0)
        sec.bottom_margin = Cm(2.0)
        sec.left_margin = Cm(2.2)
        sec.right_margin = Cm(2.2)

    normal = doc.styles["Normal"]
    normal.font.name = "Georgia"
    normal.font.size = Pt(10.5)
    normal.font.color.rgb = RGBColor(0x1F, 0x24, 0x2D)

    heading_styles = {
        1: (20, RGBColor(0x7F, 0x1D, 0x1D)),
        2: (15, RGBColor(0x1E, 0x29, 0x3B)),
        3: (12.5, RGBColor(0x9A, 0x34, 0x12)),
        4: (11, RGBColor(0x33, 0x41, 0x55)),
    }
    for lvl, (pt, col) in heading_styles.items():
        st = doc.styles[f"Heading {lvl}"]
        st.font.name = "Segoe UI"
        st.font.size = Pt(pt)
        st.font.bold = True
        st.font.color.rgb = col

    for blk in blocks:
        if blk.kind == "hr":
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(4)
            p.paragraph_format.space_after = Pt(6)
            pPr = p._p.get_or_add_pPr()
            pPr.append(parse_xml(f'<w:pBdr {nsdecls("w")}><w:bottom w:val="single" w:sz="6" w:space="1" w:color="CBD5E1"/></w:pBdr>'))

        elif blk.kind in ("h1", "h2", "h3", "h4", "h5"):
            lvl = min(4, int(blk.kind[1:]))
            clean_h = strip_md(blk.data).replace("🔹", "•").strip()
            p = doc.add_heading(clean_h, level=lvl)
            p.paragraph_format.space_before = Pt(14 if lvl <= 2 else 9)
            p.paragraph_format.space_after = Pt(4)

        elif blk.kind == "table":
            rows = blk.data
            ncols = max(len(r) for r in rows)
            tbl = doc.add_table(rows=len(rows), cols=ncols)
            tbl.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
            set_table_borders(tbl)
            for r_i, row in enumerate(rows):
                is_head = (r_i == 0)
                for c_i in range(ncols):
                    txt = row[c_i] if c_i < len(row) else ""
                    cell = tbl.cell(r_i, c_i)
                    if is_head:
                        set_cell_shading(cell, "1E293B")
                    elif r_i % 2 == 1:
                        set_cell_shading(cell, "F8FAFC")
                    p = cell.paragraphs[0]
                    p.paragraph_format.space_before = Pt(3)
                    p.paragraph_format.space_after = Pt(3)
                    col = RGBColor(0xFF, 0xFF, 0xFF) if is_head else RGBColor(0x1F, 0x29, 0x37)
                    if is_head:
                        run = p.add_run(strip_md(txt))
                        run.bold = True
                        run.font.name = "Segoe UI"
                        run.font.size = Pt(9.5)
                        run.font.color.rgb = col
                    else:
                        add_inline_runs(p, txt, base_color=col, base_size=9.5)
            sp = doc.add_paragraph()
            sp.paragraph_format.space_before = Pt(0)
            sp.paragraph_format.space_after = Pt(4)

        elif blk.kind == "quote":
            qlines: list[str] = blk.data
            joined = " ".join(qlines)
            is_narr = "[NARRADOR" in joined
            fill = "FEF3C7" if is_narr else "F1F5F9"
            lcol = "B45309" if is_narr else "64748B"
            for qline in qlines:
                p = doc.add_paragraph()
                p.paragraph_format.left_indent = Cm(0.75)
                p.paragraph_format.right_indent = Cm(0.4)
                p.paragraph_format.space_before = Pt(3)
                p.paragraph_format.space_after = Pt(4)
                set_paragraph_shading_and_border(p, fill_hex=fill, left_hex=lcol, left_sz=20)
                add_inline_runs(p, qline, base_size=10.2)

        elif blk.kind == "choice":
            ch = blk.data
            is_blue = ch["color"] == "AZUL"
            badge_col = RGBColor(0x1D, 0x4E, 0xD8) if is_blue else RGBColor(0xB4, 0x53, 0x09)
            fill = "EFF6FF" if is_blue else "FFFBEB"
            lhex = "1D4ED8" if is_blue else "D97706"

            p_head = doc.add_paragraph()
            p_head.paragraph_format.left_indent = Cm(0.6)
            p_head.paragraph_format.space_before = Pt(6)
            p_head.paragraph_format.space_after = Pt(2)
            set_paragraph_shading_and_border(p_head, fill_hex=fill, left_hex=lhex, left_sz=24)
            r = p_head.add_run(ch["title"])
            r.bold = True
            r.font.name = "Segoe UI"
            r.font.size = Pt(10.0)
            r.font.color.rgb = badge_col

            for sub_kind, sub_txt in ch["body"]:
                p_sub = doc.add_paragraph()
                p_sub.paragraph_format.left_indent = Cm(1.1)
                p_sub.paragraph_format.space_before = Pt(2)
                p_sub.paragraph_format.space_after = Pt(3)
                set_paragraph_shading_and_border(p_sub, fill_hex="F8FAFC", left_hex=lhex, left_sz=12)
                add_inline_runs(p_sub, sub_txt, base_size=10.0)

        elif blk.kind in ("bullet", "ordered"):
            for idx, item in enumerate(blk.data, 1):
                p = doc.add_paragraph()
                p.paragraph_format.left_indent = Cm(0.75)
                p.paragraph_format.space_before = Pt(2)
                p.paragraph_format.space_after = Pt(3)
                prefix = "•  " if blk.kind == "bullet" else f"{idx}.  "
                pr = p.add_run(prefix)
                pr.bold = True
                pr.font.color.rgb = RGBColor(0x9A, 0x34, 0x12)
                add_inline_runs(p, item, base_size=10.2)

        elif blk.kind == "stage":
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(4)
            p.paragraph_format.space_after = Pt(4)
            r = p.add_run(blk.data)
            r.italic = True
            r.font.name = "Georgia"
            r.font.size = Pt(10.0)
            r.font.color.rgb = RGBColor(0x47, 0x55, 0x69)

        elif blk.kind == "para":
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(3)
            p.paragraph_format.space_after = Pt(5)
            add_inline_runs(p, blk.data, base_size=10.5)

    doc.save(str(DOCX_PATH))
    print(f"[DOCX OK] {DOCX_PATH} ({DOCX_PATH.stat().st_size:,} bytes)")


# ===========================================================================
# 2. TYPST PDF BUILDER (EDITORIAL A4 EDITION)
# ===========================================================================

def esc_typst(s: str) -> str:
    """Escapes characters special to Typst markup and neutralizes '/' & '()' chaining."""
    s = s.replace("\\", "\\\\")
    for ch in ("#", "$", "[", "]", "<", ">", "@", "*", "_", "/", "(", ")"):
        s = s.replace(ch, "\\" + ch)
    return s


def inline_to_typst(text: str) -> str:
    parts: list[str] = []
    for kind, val in parse_inline(text):
        ev = esc_typst(val)
        if kind == "bold":
            if "[NARRADOR" in val:
                parts.append(f'#text(weight: "bold", fill: rgb("#9a3412"))[{ev}]')
            else:
                parts.append(f'#text(weight: "bold", fill: rgb("#111827"))[{ev}]')
        elif kind == "bold_italic":
            parts.append(f'#text(weight: "bold", style: "italic", fill: rgb("#111827"))[{ev}]')
        elif kind == "bold_code":
            parts.append(f'#text(font: "Consolas", weight: "bold", size: 9pt, fill: rgb("#6d28d9"))[{ev}]')
        elif kind == "italic":
            parts.append(f'#emph[{ev}]')
        elif kind == "code":
            parts.append(f'#text(font: "Consolas", size: 9pt, fill: rgb("#6d28d9"))[{ev}]')
        else:
            parts.append(ev)
    return "".join(parts)


def build_pdf(blocks: list[Block]) -> None:
    lines: list[str] = [
        '#set page(paper: "a4", margin: (x: 20mm, y: 20mm), numbering: "1 / 1",',
        '  header: align(right, text(size: 8.5pt, fill: rgb("#64748b"), "CANAL MUERTO / DEAD CHANNEL — GUION NARRATIVO v2.0.0")),',
        ')',
        '#set text(font: ("Georgia", "Segoe UI"), size: 10pt, fill: rgb("#1f242d"), lang: "es")',
        '#set par(leading: 0.68em, spacing: 0.75em)',
        '#show heading.where(level: 1): it => { v(0.2em); text(size: 19pt, weight: "bold", fill: rgb("#7f1d1d"), font: "Segoe UI", it.body); v(0.3em) }',
        '#show heading.where(level: 2): it => { v(0.8em); text(size: 14pt, weight: "bold", fill: rgb("#1e293b"), font: "Segoe UI", it.body); line(length: 100%, stroke: 0.6pt + rgb("#cbd5e1")); v(0.25em) }',
        '#show heading.where(level: 3): it => { v(0.55em); text(size: 11.5pt, weight: "bold", fill: rgb("#9a3412"), font: "Segoe UI", it.body); v(0.15em) }',
        '#show heading.where(level: 4): it => { v(0.4em); text(size: 10.5pt, weight: "bold", fill: rgb("#334155"), font: "Segoe UI", it.body); v(0.1em) }',
        '',
    ]

    inserted_toc = False
    for blk in blocks:
        if blk.kind == "hr":
            if not inserted_toc:
                lines.append('#block(fill: rgb("#f8fafc"), stroke: 0.6pt + rgb("#cbd5e1"), inset: 10pt, width: 100%, radius: 3pt)[')
                lines.append('  #text(weight: "bold", size: 11pt, font: "Segoe UI", fill: rgb("#1e293b"))[Índice del Guion]')
                lines.append('  #outline(title: none, depth: 3, indent: 1.1em)')
                lines.append(']')
                inserted_toc = True
            lines.append('#v(0.3em)')

        elif blk.kind in ("h1", "h2", "h3", "h4", "h5"):
            lvl = min(4, int(blk.kind[1:]))
            eqs = "=" * lvl
            clean_h = esc_typst(strip_md(blk.data).replace("🔹", "•").strip())
            lines.append(f"{eqs} {clean_h}")

        elif blk.kind == "table":
            rows = blk.data
            ncols = max(len(r) for r in rows)
            if ncols == 5:
                cols_spec = "0.9fr, 1.0fr, 1.3fr, 1.6fr, 1.5fr"
            elif ncols == 4:
                cols_spec = "1.0fr, 1.1fr, 1.3fr, 1.5fr"
            else:
                cols_spec = ", ".join(["1fr"] * ncols)
            lines.append(f'#table(columns: ({cols_spec}), stroke: 0.45pt + rgb("#cbd5e1"), inset: 6pt,')
            lines.append('  fill: (col, row) => if row == 0 { rgb("#1e293b") } else if calc.odd(row) { rgb("#f8fafc") } else { white },')
            for r_i, row in enumerate(rows):
                for c_i in range(ncols):
                    cell_txt = row[c_i] if c_i < len(row) else ""
                    if r_i == 0:
                        lines.append(f'  [#text(weight: "bold", fill: white, font: "Segoe UI", size: 9pt)[{esc_typst(strip_md(cell_txt))}]],')
                    else:
                        lines.append(f'  [#text(size: 8.8pt)[{inline_to_typst(cell_txt)}]],')
            lines.append(')')

        elif blk.kind == "quote":
            qlines: list[str] = blk.data
            joined = " ".join(qlines)
            is_narr = "[NARRADOR" in joined
            fill = 'rgb("#fef3c7")' if is_narr else 'rgb("#f1f5f9")'
            bcol = 'rgb("#b45309")' if is_narr else 'rgb("#64748b")'
            lines.append(f'#block(fill: {fill}, stroke: (left: 2.5pt + {bcol}), inset: (left: 10pt, right: 8pt, top: 6pt, bottom: 6pt), width: 100%, radius: 2pt)[')
            for idx_q, ql in enumerate(qlines):
                if idx_q > 0:
                    lines.append('#v(0.2em)')
                lines.append(inline_to_typst(ql))
            lines.append(']')

        elif blk.kind == "choice":
            ch = blk.data
            is_blue = ch["color"] == "AZUL"
            fill = 'rgb("#eff6ff")' if is_blue else 'rgb("#fffbeb")'
            bcol = 'rgb("#1d4ed8")' if is_blue else 'rgb("#d97706")'
            tcol = 'rgb("#1d4ed8")' if is_blue else 'rgb("#b45309")'
            lines.append(f'#block(fill: {fill}, stroke: (left: 2.8pt + {bcol}), inset: (left: 10pt, right: 8pt, top: 6pt, bottom: 6pt), width: 100%, radius: 2pt)[')
            lines.append(f'  #text(weight: "bold", font: "Segoe UI", size: 9.8pt, fill: {tcol})[{esc_typst(ch["title"])}]')
            for _sk, stxt in ch["body"]:
                lines.append('  \\ ' + inline_to_typst(stxt))
            lines.append(']')

        elif blk.kind in ("bullet", "ordered"):
            marker = "-" if blk.kind == "bullet" else "+"
            for item in blk.data:
                lines.append(f"{marker} {inline_to_typst(item)}")

        elif blk.kind == "stage":
            lines.append(f'#text(style: "italic", fill: rgb("#475569"), size: 9.5pt)[{esc_typst(blk.data)}]')

        elif blk.kind == "para":
            lines.append(inline_to_typst(blk.data))

    TYP_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
    pdf_bytes = typst.compile(str(TYP_PATH))
    PDF_PATH.write_bytes(pdf_bytes)
    print(f"[PDF OK] {PDF_PATH} ({len(pdf_bytes):,} bytes)")

    # Export sample PNG pages for visual QA
    QA_DIR.mkdir(parents=True, exist_ok=True)
    png_pages = typst.compile(str(TYP_PATH), format="png", ppi=150.0)
    print(f"[PDF PAGES] {len(png_pages)} rendered pages")
    for pnum in (1, min(len(png_pages), 12)):
        out_png = QA_DIR / f"guion_dc_page_{pnum:02d}.png"
        out_png.write_bytes(png_pages[pnum - 1])
        print(f"  [QA PNG] {out_png}")


def main() -> None:
    md_text = MD_PATH.read_text(encoding="utf-8")
    blocks = parse_markdown(md_text)
    print(f"Parsed {len(blocks)} Markdown blocks from {MD_PATH.name}")
    build_docx(blocks)
    build_pdf(blocks)


if __name__ == "__main__":
    main()
