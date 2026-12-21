"""Generate standardized tagged TOEIC Reading Word (.docx) exam file.

Usage:
    python3 scripts/generate_toeic_docx.py [--mssv 2386400700] [--out deliverables/...]
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

from docx_builder import DocxBuilder, Run
from toeic_part5_v10 import EXAM_META, PART5_QUESTIONS
from toeic_part6_7_v10 import PART6_GROUPS, PART7_GROUPS


def tag(mssv: str, name: str) -> str:
    return f"[{mssv}_{name}]"


def add_tag_line(doc: DocxBuilder, mssv: str, name: str, value: str, *, shading: str | None = None, bold_val: bool = False, color_tag: str = "1D4ED8", indent: int = 0) -> None:
    doc.add_rich_paragraph(
        [
            Run(text=f"{tag(mssv, name)} ", bold=True, color=color_tag, size=19, font="Consolas"),
            Run(text=value, bold=bold_val, color="0F172A", size=20, font="Calibri"),
        ],
        space_before=15,
        space_after=25,
        line_spacing=240,
        shading=shading,
        indent_left=indent,
    )


def generate_valid_docx(mssv: str, output_path: Path) -> Path:
    total_q = (
        len(PART5_QUESTIONS)
        + sum(len(g["questions"]) for g in PART6_GROUPS)
        + sum(len(g["questions"]) for g in PART7_GROUPS)
    )
    assert total_q == 100, f"Expected 100 questions, got {total_q}"

    doc = DocxBuilder(
        title=f"TOEIC Reading Test 10 ({mssv})",
        author=f"Student {mssv}",
    )

    # Cover / Header banner
    doc.add_paragraph(
        "ĐỀ THI TOEIC READING — CHUẨN HÓA TAGS TỰ ĐỘNG IMPORT",
        bold=True,
        color="1E3A8A",
        size=30,
        align="center",
        space_before=60,
        space_after=40,
    )
    doc.add_paragraph(
        f"Nguồn: ETS Test 10 (Reading v10.pdf)  |  Tổng số câu: {total_q} (Q101–Q200)  |  Thời gian: 75 phút  |  MSSV: {mssv}",
        italic=True,
        color="475569",
        size=20,
        align="center",
        space_after=120,
        border_bottom="2563EB",
    )

    # Tag documentation table (helpful for reviewer/lecturer)
    doc.add_heading("Quy ước bộ thẻ (Tags Specification)", level=2, space_before=120, space_after=60)
    doc.add_table(
        headers=["Thẻ chuẩn", "Nhóm yêu cầu", "Ý nghĩa"],
        col_widths=[2800, 2200, 4360],
        rows=[
            [f"{tag(mssv, 'EXAM_TITLE')}, {tag(mssv, 'DURATION')}, {tag(mssv, 'DESCRIPTION')}", "Thông tin đề thi", "Tên đề, thời lượng (phút), mô tả"],
            [f"{tag(mssv, 'PART')}", "Cấu trúc phần", "Phân biệt Part 5 (Level 1), Part 6 & Part 7 (Level 2)"],
            [f"{tag(mssv, 'GROUP_START')} / {tag(mssv, 'GROUP_TITLE')} / {tag(mssv, 'GROUP_END')}", "Nhóm câu hỏi (Part 6, 7)", "Nhóm nhiều câu hỏi phụ thuộc cùng bài đọc"],
            [f"{tag(mssv, 'PASSAGE')} ... {tag(mssv, 'END_PASSAGE')}", "Nội dung bài đọc", "Hỗ trợ đoạn văn đơn, kép (double) và ba (triple)"],
            [f"{tag(mssv, 'Q')}", "(a) Nội dung câu hỏi", "Số thứ tự và nội dung câu hỏi (101–200)"],
            [f"{tag(mssv, 'A')}, {tag(mssv, 'B')}, {tag(mssv, 'C')}, {tag(mssv, 'D')}", "(a) Đáp án lựa chọn", "4 lựa chọn A/B/C/D cho mỗi câu hỏi"],
            [f"{tag(mssv, 'KEY')}", "(b) Đáp án đúng", "Chữ cái đáp án chính xác (A, B, C hoặc D)"],
            [f"{tag(mssv, 'HINT')}", "(c) Gợi ý câu trả lời", "Giải thích chi tiết giúp người học ôn tập"],
            [f"{tag(mssv, 'SHUFFLE_Q')}", "(d) Hoán vị câu hỏi", "TRUE/FALSE (cấp đề, cấp nhóm hoặc cấp câu hỏi)"],
            [f"{tag(mssv, 'SHUFFLE_A')}", "(e) Hoán vị câu trả lời", "TRUE/FALSE (cấp đề hoặc cấp câu hỏi)"],
        ],
    )

    # Machine-readable Exam Metadata Block
    doc.add_heading("Thông tin đề thi (Metadata)", level=2, space_before=160, space_after=60)
    add_tag_line(doc, mssv, "EXAM_TITLE", EXAM_META["title"], shading="EFF6FF", bold_val=True)
    add_tag_line(doc, mssv, "DURATION", str(EXAM_META["duration_minutes"]), shading="EFF6FF")
    add_tag_line(doc, mssv, "DESCRIPTION", EXAM_META["description"], shading="EFF6FF")
    add_tag_line(doc, mssv, "SHUFFLE_Q", "TRUE" if EXAM_META["shuffle_questions"] else "FALSE", shading="EFF6FF")
    add_tag_line(doc, mssv, "SHUFFLE_A", "TRUE" if EXAM_META["shuffle_answers"] else "FALSE", shading="EFF6FF")

    # ---------------- PART 5 ----------------
    doc.add_heading("PART 5 — Incomplete Sentences (Questions 101–130)", level=1, page_break_before=True)
    add_tag_line(doc, mssv, "PART", "5", bold_val=True, color_tag="7C3AED")
    for q in PART5_QUESTIONS:
        add_tag_line(doc, mssv, "Q", f"{q['number']}. {q['text']}", shading="F1F5F9", bold_val=True)
        for opt in ("A", "B", "C", "D"):
            add_tag_line(doc, mssv, opt, q["options"][opt], indent=360)
        add_tag_line(doc, mssv, "KEY", q["answer"], bold_val=True, color_tag="047857", indent=360)
        add_tag_line(doc, mssv, "HINT", q["hint"], color_tag="B45309", indent=360)
        add_tag_line(doc, mssv, "SHUFFLE_Q", "TRUE" if q["shuffle_q"] else "FALSE", color_tag="0F766E", indent=360)
        add_tag_line(doc, mssv, "SHUFFLE_A", "TRUE" if q["shuffle_a"] else "FALSE", color_tag="0F766E", indent=360)

    # ---------------- PART 6 ----------------
    doc.add_heading("PART 6 — Text Completion (Questions 131–146)", level=1, page_break_before=True)
    add_tag_line(doc, mssv, "PART", "6", bold_val=True, color_tag="7C3AED")
    for grp in PART6_GROUPS:
        add_tag_line(doc, mssv, "GROUP_START", grp["group_code"], shading="DBEAFE", bold_val=True, color_tag="1E40AF")
        add_tag_line(doc, mssv, "GROUP_TITLE", grp["title"], shading="EFF6FF", bold_val=True)
        add_tag_line(doc, mssv, "SHUFFLE_Q", "TRUE" if grp["shuffle_q"] else "FALSE", color_tag="0F766E")
        add_tag_line(doc, mssv, "PASSAGE", grp["passage"], shading="FFFBEB", indent=240)
        add_tag_line(doc, mssv, "END_PASSAGE", grp["group_code"], color_tag="64748B")
        for q in grp["questions"]:
            add_tag_line(doc, mssv, "Q", f"{q['number']}. {q['text']}", shading="F1F5F9", bold_val=True, indent=240)
            for opt in ("A", "B", "C", "D"):
                add_tag_line(doc, mssv, opt, q["options"][opt], indent=540)
            add_tag_line(doc, mssv, "KEY", q["answer"], bold_val=True, color_tag="047857", indent=540)
            add_tag_line(doc, mssv, "HINT", q["hint"], color_tag="B45309", indent=540)
            add_tag_line(doc, mssv, "SHUFFLE_Q", "TRUE" if q["shuffle_q"] else "FALSE", color_tag="0F766E", indent=540)
            add_tag_line(doc, mssv, "SHUFFLE_A", "TRUE" if q["shuffle_a"] else "FALSE", color_tag="0F766E", indent=540)
        add_tag_line(doc, mssv, "GROUP_END", grp["group_code"], shading="DBEAFE", bold_val=True, color_tag="1E40AF")

    # ---------------- PART 7 ----------------
    doc.add_heading("PART 7 — Reading Comprehension (Questions 147–200)", level=1, page_break_before=True)
    add_tag_line(doc, mssv, "PART", "7", bold_val=True, color_tag="7C3AED")
    for grp in PART7_GROUPS:
        add_tag_line(doc, mssv, "GROUP_START", grp["group_code"], shading="DBEAFE", bold_val=True, color_tag="1E40AF")
        add_tag_line(doc, mssv, "GROUP_TITLE", grp["title"], shading="EFF6FF", bold_val=True)
        add_tag_line(doc, mssv, "SHUFFLE_Q", "TRUE" if grp["shuffle_q"] else "FALSE", color_tag="0F766E")
        add_tag_line(doc, mssv, "PASSAGE", grp["passage"], shading="F0FDF4", indent=240)
        add_tag_line(doc, mssv, "END_PASSAGE", grp["group_code"], color_tag="64748B")
        for q in grp["questions"]:
            add_tag_line(doc, mssv, "Q", f"{q['number']}. {q['text']}", shading="F1F5F9", bold_val=True, indent=240)
            for opt in ("A", "B", "C", "D"):
                add_tag_line(doc, mssv, opt, q["options"][opt], indent=540)
            add_tag_line(doc, mssv, "KEY", q["answer"], bold_val=True, color_tag="047857", indent=540)
            add_tag_line(doc, mssv, "HINT", q["hint"], color_tag="B45309", indent=540)
            add_tag_line(doc, mssv, "SHUFFLE_Q", "TRUE" if q["shuffle_q"] else "FALSE", color_tag="0F766E", indent=540)
            add_tag_line(doc, mssv, "SHUFFLE_A", "TRUE" if q["shuffle_a"] else "FALSE", color_tag="0F766E", indent=540)
        add_tag_line(doc, mssv, "GROUP_END", grp["group_code"], shading="DBEAFE", bold_val=True, color_tag="1E40AF")

    return doc.save(output_path)


def generate_invalid_sample_docx(mssv: str, output_path: Path) -> Path:
    """Create an intentionally malformed DOCX to demonstrate strict rollback validation."""
    doc = DocxBuilder(
        title=f"TOEIC Invalid Sample ({mssv})",
        author=f"Student {mssv}",
    )
    doc.add_heading("MẪU ĐỀ THI LỖI (Dùng kiểm thử Rollback khi Import)", level=1)
    add_tag_line(doc, mssv, "EXAM_TITLE", "De thi loi kiem thu Rollback")
    add_tag_line(doc, mssv, "DURATION", "75")
    add_tag_line(doc, mssv, "PART", "5")
    # Valid question 101
    add_tag_line(doc, mssv, "Q", "101. Sample valid question -------.")
    add_tag_line(doc, mssv, "A", "Option A")
    add_tag_line(doc, mssv, "B", "Option B")
    add_tag_line(doc, mssv, "C", "Option C")
    add_tag_line(doc, mssv, "D", "Option D")
    add_tag_line(doc, mssv, "KEY", "B")
    add_tag_line(doc, mssv, "HINT", "Day la cau hoi hop le.")
    # Invalid question 102 (missing D and invalid KEY)
    add_tag_line(doc, mssv, "Q", "102. Sample broken question missing option D.")
    add_tag_line(doc, mssv, "A", "Only A")
    add_tag_line(doc, mssv, "B", "Only B")
    add_tag_line(doc, mssv, "C", "Only C")
    add_tag_line(doc, mssv, "KEY", "E")
    # Unclosed group in Part 6
    add_tag_line(doc, mssv, "PART", "6")
    add_tag_line(doc, mssv, "GROUP_START", "131-132")
    add_tag_line(doc, mssv, "PASSAGE", "Passage without END_PASSAGE or GROUP_END.")
    return doc.save(output_path)


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate tagged TOEIC Reading DOCX")
    parser.add_argument("--mssv", default="2386400700", help="Student ID prefix for tags")
    parser.add_argument(
        "--out",
        default=str(ROOT / "deliverables" / "TOEIC_Reading_Test10_2386400700.docx"),
        help="Output .docx path",
    )
    parser.add_argument(
        "--also-invalid",
        action="store_true",
        default=True,
        help="Also generate invalid sample DOCX for rollback testing",
    )
    args = parser.parse_args()

    out_path = Path(args.out)
    if args.mssv != "2386400700" and "2386400700" in out_path.name:
        out_path = out_path.with_name(out_path.name.replace("2386400700", args.mssv))

    saved = generate_valid_docx(args.mssv, out_path)
    print(f"Generated valid TOEIC DOCX: {saved} ({saved.stat().st_size:,} bytes)")

    if args.also_invalid:
        inv_path = saved.parent / "TOEIC_Sample_Invalid_Rollback_Test.docx"
        inv_saved = generate_invalid_sample_docx(args.mssv, inv_path)
        print(f"Generated invalid test DOCX: {inv_saved} ({inv_saved.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
