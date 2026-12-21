"""Pure-stdlib OOXML (.docx) generator helper.

Produces valid Microsoft Word (.docx) documents with headings, paragraphs,
styled callout boxes, tables, bold/colored runs, and page breaks — with zero
external dependencies so it runs everywhere.
"""

from __future__ import annotations

import zipfile
from dataclasses import dataclass, field
from pathlib import Path
from xml.sax.saxutils import escape

W_NS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
R_NS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"


@dataclass
class Run:
    text: str
    bold: bool = False
    italic: bool = False
    color: str | None = None  # hex RGB e.g. "1E3A8A"
    size: int | None = None  # half-points (e.g. 22 = 11pt)
    font: str | None = None


@dataclass
class Paragraph:
    runs: list[Run] = field(default_factory=list)
    align: str | None = None  # left, center, right, both
    space_before: int = 0
    space_after: int = 60
    line_spacing: int | None = None  # 240 = single, 276 = 1.15, 360 = 1.5
    indent_left: int = 0
    shading: str | None = None  # hex background fill
    border_left: str | None = None  # hex color for callout left bar
    border_bottom: str | None = None
    keep_with_next: bool = False
    heading_level: int | None = None  # 1, 2, 3
    page_break_before: bool = False


class DocxBuilder:
    def __init__(self, title: str = "Document", author: str = "TOEIC App") -> None:
        self.title = title
        self.author = author
        self.blocks: list[Paragraph | tuple[str, list[list[str]], list[str] | None, list[int] | None]] = []

    def add_paragraph(
        self,
        text: str = "",
        *,
        bold: bool = False,
        italic: bool = False,
        color: str | None = None,
        size: int = 21,
        font: str = "Calibri",
        align: str | None = None,
        space_before: int = 0,
        space_after: int = 60,
        line_spacing: int | None = 260,
        indent_left: int = 0,
        shading: str | None = None,
        border_left: str | None = None,
        border_bottom: str | None = None,
        keep_with_next: bool = False,
        heading_level: int | None = None,
        page_break_before: bool = False,
    ) -> None:
        runs = [Run(text=text, bold=bold, italic=italic, color=color, size=size, font=font)] if text else []
        self.blocks.append(
            Paragraph(
                runs=runs,
                align=align,
                space_before=space_before,
                space_after=space_after,
                line_spacing=line_spacing,
                indent_left=indent_left,
                shading=shading,
                border_left=border_left,
                border_bottom=border_bottom,
                keep_with_next=keep_with_next,
                heading_level=heading_level,
                page_break_before=page_break_before,
            )
        )

    def add_rich_paragraph(
        self,
        runs: list[Run],
        *,
        align: str | None = None,
        space_before: int = 0,
        space_after: int = 60,
        line_spacing: int | None = 260,
        indent_left: int = 0,
        shading: str | None = None,
        border_left: str | None = None,
        border_bottom: str | None = None,
        keep_with_next: bool = False,
        page_break_before: bool = False,
    ) -> None:
        self.blocks.append(
            Paragraph(
                runs=runs,
                align=align,
                space_before=space_before,
                space_after=space_after,
                line_spacing=line_spacing,
                indent_left=indent_left,
                shading=shading,
                border_left=border_left,
                border_bottom=border_bottom,
                keep_with_next=keep_with_next,
                page_break_before=page_break_before,
            )
        )

    def add_heading(
        self,
        text: str,
        level: int = 1,
        *,
        color: str = "1E3A8A",
        space_before: int = 200,
        space_after: int = 100,
        page_break_before: bool = False,
    ) -> None:
        size_map = {1: 32, 2: 26, 3: 23}
        self.add_paragraph(
            text,
            bold=True,
            color=color,
            size=size_map.get(level, 22),
            space_before=space_before,
            space_after=space_after,
            border_bottom="2563EB" if level == 1 else ("CBD5E1" if level == 2 else None),
            keep_with_next=True,
            heading_level=level,
            page_break_before=page_break_before,
        )

    def add_table(
        self,
        rows: list[list[str]],
        headers: list[str] | None = None,
        col_widths: list[int] | None = None,  # in twips (sum ~ 9360 for A4/Letter content width)
    ) -> None:
        self.blocks.append(("table", rows, headers, col_widths))

    def add_page_break(self) -> None:
        self.add_paragraph("", space_before=0, space_after=0, page_break_before=True)

    def _render_run(self, r: Run) -> str:
        rpr_parts: list[str] = []
        if r.font:
            rpr_parts.append(
                f'<w:rFonts w:ascii="{escape(r.font)}" w:hAnsi="{escape(r.font)}" w:cs="{escape(r.font)}"/>'
            )
        if r.bold:
            rpr_parts.append("<w:b/><w:bCs/>")
        if r.italic:
            rpr_parts.append("<w:i/><w:iCs/>")
        if r.color:
            rpr_parts.append(f'<w:color w:val="{escape(r.color)}"/>')
        if r.size:
            rpr_parts.append(f'<w:sz w:val="{r.size}"/><w:szCs w:val="{r.size}"/>')
        rpr = f"<w:rPr>{''.join(rpr_parts)}</w:rPr>" if rpr_parts else ""
        # Handle embedded newlines cleanly using <w:br/>
        lines = r.text.split("\n")
        inner = []
        for idx, part in enumerate(lines):
            if idx > 0:
                inner.append("<w:br/>")
            inner.append(f'<w:t xml:space="preserve">{escape(part)}</w:t>')
        return f"<w:r>{rpr}{''.join(inner)}</w:r>"

    def _render_paragraph(self, p: Paragraph) -> str:
        ppr_parts: list[str] = []
        if p.heading_level:
            ppr_parts.append(f'<w:pStyle w:val="Heading{p.heading_level}"/>')
        if p.page_break_before:
            ppr_parts.append("<w:pageBreakBefore/>")
        if p.keep_with_next:
            ppr_parts.append("<w:keepNext/>")
        if p.align:
            ppr_parts.append(f'<w:jc w:val="{escape(p.align)}"/>')
        spacing_attrs = f'w:before="{p.space_before}" w:after="{p.space_after}"'
        if p.line_spacing:
            spacing_attrs += f' w:line="{p.line_spacing}" w:lineRule="auto"'
        ppr_parts.append(f"<w:spacing {spacing_attrs}/>")
        if p.indent_left:
            ppr_parts.append(f'<w:ind w:left="{p.indent_left}"/>')
        if p.border_left or p.border_bottom:
            b_parts = []
            if p.border_left:
                b_parts.append(
                    f'<w:left w:val="single" w:sz="18" w:space="8" w:color="{escape(p.border_left)}"/>'
                )
            if p.border_bottom:
                b_parts.append(
                    f'<w:bottom w:val="single" w:sz="8" w:space="4" w:color="{escape(p.border_bottom)}"/>'
                )
            ppr_parts.append(f"<w:pBdr>{''.join(b_parts)}</w:pBdr>")
        if p.shading:
            ppr_parts.append(f'<w:shd w:val="clear" w:color="auto" w:fill="{escape(p.shading)}"/>')
        ppr = f"<w:pPr>{''.join(ppr_parts)}</w:pPr>"
        runs_xml = "".join(self._render_run(r) for r in p.runs)
        return f"<w:p>{ppr}{runs_xml}</w:p>"

    def _render_table(
        self,
        rows: list[list[str]],
        headers: list[str] | None,
        col_widths: list[int] | None,
    ) -> str:
        n_cols = len(headers) if headers else (len(rows[0]) if rows else 1)
        if not col_widths:
            w = 9360 // max(n_cols, 1)
            col_widths = [w] * n_cols
        grid = "".join(f'<w:gridCol w:w="{w}"/>' for w in col_widths)
        tbl_pr = (
            "<w:tblPr>"
            '<w:tblW w:w="9360" w:type="dxa"/>'
            "<w:tblBorders>"
            '<w:top w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
            '<w:left w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
            '<w:bottom w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
            '<w:right w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
            '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
            '<w:insideV w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
            "</w:tblBorders>"
            "<w:tblCellMar>"
            '<w:top w:w="80" w:type="dxa"/>'
            '<w:left w:w="120" w:type="dxa"/>'
            '<w:bottom w:w="80" w:type="dxa"/>'
            '<w:right w:w="120" w:type="dxa"/>'
            "</w:tblCellMar>"
            "</w:tblPr>"
        )
        tr_list: list[str] = []

        def render_cell(text: str, width: int, is_header: bool, shade: str | None) -> str:
            shd = f'<w:shd w:val="clear" w:color="auto" w:fill="{shade}"/>' if shade else ""
            tc_pr = f'<w:tcPr><w:tcW w:w="{width}" w:type="dxa"/>{shd}<w:vAlign w:val="top"/></w:tcPr>'
            p = Paragraph(
                runs=[
                    Run(
                        text=text,
                        bold=is_header,
                        color="FFFFFF" if is_header else "1E293B",
                        size=19,
                        font="Calibri",
                    )
                ],
                space_before=20,
                space_after=20,
                line_spacing=240,
            )
            return f"<w:tc>{tc_pr}{self._render_paragraph(p)}</w:tc>"

        if headers:
            cells = "".join(
                render_cell(headers[i], col_widths[i], True, "1E3A8A")
                for i in range(len(headers))
            )
            tr_list.append(f"<w:tr><w:trPr><w:tblHeader/></w:trPr>{cells}</w:tr>")
        for r_idx, row in enumerate(rows):
            shade = "F8FAFC" if r_idx % 2 == 1 else "FFFFFF"
            cells = "".join(
                render_cell(
                    str(row[i]) if i < len(row) else "",
                    col_widths[i],
                    False,
                    shade,
                )
                for i in range(n_cols)
            )
            tr_list.append(f"<w:tr>{cells}</w:tr>")
        return f"<w:tbl>{tbl_pr}<w:tblGrid>{grid}</w:tblGrid>{''.join(tr_list)}</w:tbl>"

    def save(self, path: str | Path) -> Path:
        out_path = Path(path)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        body_parts: list[str] = []
        for b in self.blocks:
            if isinstance(b, Paragraph):
                body_parts.append(self._render_paragraph(b))
            else:
                _, rows, headers, col_widths = b
                body_parts.append(self._render_table(rows, headers, col_widths))
        sect_pr = (
            "<w:sectPr>"
            '<w:pgSz w:w="11906" w:h="16838"/>'  # A4
            '<w:pgMar w:top="1080" w:right="1080" w:bottom="1080" w:left="1080" '
            'w:header="567" w:footer="567" w:gutter="0"/>'
            "</w:sectPr>"
        )
        document_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            f'<w:document xmlns:w="{W_NS}" xmlns:r="{R_NS}">'
            f"<w:body>{''.join(body_parts)}{sect_pr}</w:body>"
            "</w:document>"
        )
        styles_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            f'<w:styles xmlns:w="{W_NS}">'
            '<w:style w:type="paragraph" w:default="1" w:styleId="Normal">'
            '<w:name w:val="Normal"/>'
            '<w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>'
            '<w:sz w:val="21"/><w:szCs w:val="21"/></w:rPr>'
            "</w:style>"
            '<w:style w:type="paragraph" w:styleId="Heading1">'
            '<w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:qFormat/>'
            '<w:rPr><w:b/><w:color w:val="1E3A8A"/><w:sz w:val="32"/></w:rPr>'
            "</w:style>"
            '<w:style w:type="paragraph" w:styleId="Heading2">'
            '<w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:qFormat/>'
            '<w:rPr><w:b/><w:color w:val="1D4ED8"/><w:sz w:val="26"/></w:rPr>'
            "</w:style>"
            '<w:style w:type="paragraph" w:styleId="Heading3">'
            '<w:name w:val="heading 3"/><w:basedOn w:val="Normal"/><w:qFormat/>'
            '<w:rPr><w:b/><w:color w:val="0F172A"/><w:sz w:val="23"/></w:rPr>'
            "</w:style>"
            "</w:styles>"
        )
        content_types_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="xml" ContentType="application/xml"/>'
            '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
            '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
            '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
            "</Types>"
        )
        rels_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
            '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
            "</Relationships>"
        )
        doc_rels_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
            "</Relationships>"
        )
        core_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<cp:coreProperties '
            'xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
            'xmlns:dc="http://purl.org/dc/elements/1.1/">'
            f"<dc:title>{escape(self.title)}</dc:title>"
            f"<dc:creator>{escape(self.author)}</dc:creator>"
            "</cp:coreProperties>"
        )
        with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as zf:
            zf.writestr("[Content_Types].xml", content_types_xml)
            zf.writestr("_rels/.rels", rels_xml)
            zf.writestr("word/document.xml", document_xml)
            zf.writestr("word/styles.xml", styles_xml)
            zf.writestr("word/_rels/document.xml.rels", doc_rels_xml)
            zf.writestr("docProps/core.xml", core_xml)
        return out_path
