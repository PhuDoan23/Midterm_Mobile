"""Strict DOCX parser for standardized [MSSV_TAG] TOEIC Reading exams.

Uses Python standard library (zipfile + xml.etree.ElementTree) so it handles
DOCX files produced by Microsoft Word, LibreOffice, Google Docs, or scripts
without fragile native dependencies.

All validation errors are accumulated and returned together so the lecturer
receives a full diagnostic report and the database import is rolled back
completely whenever ANY rule fails.
"""

from __future__ import annotations

import io
import re
import zipfile
from dataclasses import dataclass, field
from xml.etree import ElementTree as ET

W_NS = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
TAG_PATTERN = re.compile(r"^\[([A-Za-z0-9]+)_([A-Z_]+)\]\s*(.*)$", re.DOTALL)
Q_NUM_PATTERN = re.compile(r"^(\d{1,3})\s*[.)]?\s*(.*)$", re.DOTALL)

KNOWN_TAGS = {
    "EXAM_TITLE",
    "DURATION",
    "DESCRIPTION",
    "PART",
    "GROUP_START",
    "GROUP_TITLE",
    "PASSAGE",
    "END_PASSAGE",
    "GROUP_END",
    "Q",
    "A",
    "B",
    "C",
    "D",
    "KEY",
    "HINT",
    "SHUFFLE_Q",
    "SHUFFLE_A",
}

TRUE_VALUES = {"TRUE", "YES", "1", "ON", "CO", "CÓ"}
FALSE_VALUES = {"FALSE", "NO", "0", "OFF", "KHONG", "KHÔNG"}


@dataclass
class ParseError:
    line: int | None
    tag: str | None
    message: str


@dataclass
class ParsedQuestion:
    part: int
    question_number: int
    content: str
    option_a: str
    option_b: str
    option_c: str
    option_d: str
    correct_option: str
    hint: str | None
    shuffle_question: bool
    shuffle_answers: bool
    order_index: int
    group_code: str | None = None


@dataclass
class ParsedGroup:
    part: int
    group_code: str
    title: str
    passage_content: str
    order_index: int
    shuffle_questions: bool = False


@dataclass
class ParsedExam:
    title: str
    duration_minutes: int
    description: str | None
    tag_prefix: str
    shuffle_questions: bool
    shuffle_answers: bool
    groups: list[ParsedGroup] = field(default_factory=list)
    questions: list[ParsedQuestion] = field(default_factory=list)


def _extract_paragraphs(docx_bytes: bytes) -> list[str]:
    """Extract paragraph text from word/document.xml, preserving <w:br/> newlines."""
    try:
        zf = zipfile.ZipFile(io.BytesIO(docx_bytes))
    except zipfile.BadZipFile as exc:
        raise ValueError(
            "Tệp tải lên không phải định dạng Microsoft Word (.docx) hợp lệ."
        ) from exc

    with zf:
        if "word/document.xml" not in zf.namelist():
            raise ValueError(
                "Tệp .docx thiếu cấu trúc word/document.xml chuẩn của Microsoft Word."
            )
        xml_bytes = zf.read("word/document.xml")

    try:
        root = ET.fromstring(xml_bytes)
    except ET.ParseError as exc:
        raise ValueError(f"Không thể đọc nội dung XML trong tệp .docx: {exc}") from exc

    paragraphs: list[str] = []
    # Iterate top-level body paragraphs (skip documentation tables so tag examples don't trigger false positives)
    body = root.find(f"{W_NS}body")
    if body is None:
        return paragraphs

    for child in body:
        if child.tag != f"{W_NS}p":
            continue
        parts: list[str] = []
        for elem in child.iter():
            if elem.tag == f"{W_NS}t" and elem.text:
                parts.append(elem.text)
            elif elem.tag == f"{W_NS}br":
                parts.append("\n")
            elif elem.tag == f"{W_NS}tab":
                parts.append("\t")
        text = "".join(parts).strip()
        if text:
            paragraphs.append(text)
    return paragraphs


def _parse_bool(raw: str, line: int, tag_name: str, errors: list[ParseError]) -> bool:
    norm = raw.strip().upper()
    if norm in TRUE_VALUES:
        return True
    if norm in FALSE_VALUES:
        return False
    errors.append(
        ParseError(
            line=line,
            tag=tag_name,
            message=f"Giá trị boolean không hợp lệ '{raw}'. Chỉ chấp nhận TRUE hoặc FALSE.",
        )
    )
    return False


def parse_toeic_docx(
    docx_bytes: bytes,
    expected_prefix: str | None = None,
) -> tuple[ParsedExam | None, list[ParseError]]:
    """Parse and strictly validate a tagged TOEIC Reading .docx file.

    Returns (parsed_exam, errors). If errors is non-empty, parsed_exam is None
    and caller MUST NOT persist anything to the database.
    """
    errors: list[ParseError] = []
    try:
        paragraphs = _extract_paragraphs(docx_bytes)
    except ValueError as exc:
        return None, [ParseError(line=None, tag="FILE", message=str(exc))]

    if not paragraphs:
        return None, [
            ParseError(line=None, tag="FILE", message="Tệp .docx không có nội dung văn bản.")
        ]

    detected_prefix: str | None = expected_prefix.strip() if expected_prefix else None
    exam_title: str | None = None
    exam_description: str | None = None
    duration_minutes: int | None = None
    exam_shuffle_q: bool = False
    exam_shuffle_a: bool = False
    exam_shuffle_q_set = False
    exam_shuffle_a_set = False

    current_part: int | None = None
    in_passage = False
    passage_lines: list[str] = []

    current_group: dict | None = None
    current_q: dict | None = None
    groups: list[ParsedGroup] = []
    questions: list[ParsedQuestion] = []
    seen_q_numbers: dict[int, int] = {}

    def finalize_question(end_line: int) -> None:
        nonlocal current_q
        if current_q is None:
            return
        q_line = current_q["line"]
        q_num = current_q["number"]
        q_part = current_q["part"]
        q_content = current_q["content"].strip()

        if q_num in seen_q_numbers:
            errors.append(
                ParseError(
                    line=q_line,
                    tag="Q",
                    message=f"Trùng số thứ tự câu hỏi {q_num} (đã xuất hiện ở dòng {seen_q_numbers[q_num]}).",
                )
            )
        else:
            seen_q_numbers[q_num] = q_line

        if q_part in (6, 7) and current_q["group_code"] is None:
            errors.append(
                ParseError(
                    line=q_line,
                    tag="Q",
                    message=f"Câu {q_num} (Part {q_part}) phải nằm trong khối [GROUP_START] ... [GROUP_END].",
                )
            )
        if q_part == 5 and not q_content:
            errors.append(
                ParseError(
                    line=q_line,
                    tag="Q",
                    message=f"Câu {q_num} (Part 5) bị thiếu nội dung câu hỏi.",
                )
            )

        for opt in ("A", "B", "C", "D"):
            if opt not in current_q["options"] or not current_q["options"][opt].strip():
                errors.append(
                    ParseError(
                        line=q_line,
                        tag=opt,
                        message=f"Câu {q_num} bị thiếu hoặc để trống đáp án ({opt}).",
                    )
                )

        key = current_q.get("key")
        if not key:
            errors.append(
                ParseError(
                    line=q_line,
                    tag="KEY",
                    message=f"Câu {q_num} bị thiếu thẻ đáp án đúng [KEY].",
                )
            )
        elif key not in ("A", "B", "C", "D"):
            errors.append(
                ParseError(
                    line=current_q.get("key_line", end_line),
                    tag="KEY",
                    message=f"Câu {q_num} có đáp án đúng không hợp lệ '{key}'. Chỉ chấp nhận A, B, C hoặc D.",
                )
            )

        if key in ("A", "B", "C", "D") and all(
            current_q["options"].get(o, "").strip() for o in ("A", "B", "C", "D")
        ):
            questions.append(
                ParsedQuestion(
                    part=q_part,
                    question_number=q_num,
                    content=q_content or f"Question {q_num}",
                    option_a=current_q["options"]["A"].strip(),
                    option_b=current_q["options"]["B"].strip(),
                    option_c=current_q["options"]["C"].strip(),
                    option_d=current_q["options"]["D"].strip(),
                    correct_option=key,
                    hint=(current_q.get("hint") or "").strip() or None,
                    shuffle_question=current_q.get(
                        "shuffle_q",
                        (
                            current_group["shuffle_q"]
                            if current_group is not None
                            else exam_shuffle_q
                        ),
                    ),
                    shuffle_answers=current_q.get("shuffle_a", exam_shuffle_a),
                    order_index=len(questions),
                    group_code=current_q["group_code"],
                )
            )
        current_q = None

    def finalize_group(end_line: int) -> None:
        nonlocal current_group, in_passage, passage_lines
        if current_group is None:
            return
        finalize_question(end_line)
        if in_passage:
            errors.append(
                ParseError(
                    line=end_line,
                    tag="END_PASSAGE",
                    message=f"Nhóm '{current_group['code']}' chưa đóng thẻ [END_PASSAGE].",
                )
            )
            in_passage = False
            passage_lines = []
        passage_text = current_group.get("passage", "").strip()
        if not passage_text:
            errors.append(
                ParseError(
                    line=current_group["line"],
                    tag="PASSAGE",
                    message=f"Nhóm '{current_group['code']}' bị thiếu nội dung đoạn văn [PASSAGE].",
                )
            )
        if current_group["question_count"] == 0:
            errors.append(
                ParseError(
                    line=current_group["line"],
                    tag="GROUP_START",
                    message=f"Nhóm '{current_group['code']}' không chứa câu hỏi nào.",
                )
            )
        groups.append(
            ParsedGroup(
                part=current_group["part"],
                group_code=current_group["code"],
                title=(current_group.get("title") or f"Questions {current_group['code']}").strip(),
                passage_content=passage_text,
                order_index=len(groups),
                shuffle_questions=current_group.get("shuffle_q", False),
            )
        )
        current_group = None

    for idx, para in enumerate(paragraphs, start=1):
        match = TAG_PATTERN.match(para)
        if not match:
            # Allow multi-line continuation inside PASSAGE or HINT or Q
            if in_passage:
                passage_lines.append(para)
                continue
            # Ignore plain headings / cover lines outside tags
            if para.startswith("[") and "_" in para.split("]")[0]:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="SYNTAX",
                        message=f"Thẻ không đúng định dạng [MSSV_TAG]: '{para[:60]}'.",
                    )
                )
            continue

        prefix, tag_name, value = match.group(1), match.group(2), match.group(3).strip()

        if detected_prefix is None:
            detected_prefix = prefix
        elif prefix != detected_prefix:
            errors.append(
                ParseError(
                    line=idx,
                    tag=f"{prefix}_{tag_name}",
                    message=(
                        f"Tiền tố mã sinh viên '{prefix}' không khớp với '{detected_prefix}'. "
                        "Mọi thẻ trong đề thi phải bắt đầu bằng cùng một mã sinh viên."
                    ),
                )
            )
            continue

        if tag_name not in KNOWN_TAGS:
            errors.append(
                ParseError(
                    line=idx,
                    tag=tag_name,
                    message=f"Thẻ không được hỗ trợ: '[{prefix}_{tag_name}]'.",
                )
            )
            continue

        # Handle multi-line passage end
        if in_passage and tag_name != "END_PASSAGE":
            errors.append(
                ParseError(
                    line=idx,
                    tag=tag_name,
                    message=f"Gặp thẻ [{prefix}_{tag_name}] khi chưa đóng [END_PASSAGE].",
                )
            )
            in_passage = False
            if current_group is not None:
                current_group["passage"] = "\n".join(passage_lines).strip()
            passage_lines = []

        if tag_name == "EXAM_TITLE":
            exam_title = value
            if not exam_title:
                errors.append(
                    ParseError(line=idx, tag="EXAM_TITLE", message="Tên đề thi không được để trống.")
                )
        elif tag_name == "DURATION":
            try:
                dur = int(re.sub(r"[^\d]", "", value))
                if dur <= 0 or dur > 300:
                    raise ValueError()
                duration_minutes = dur
            except ValueError:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="DURATION",
                        message=f"Thời lượng làm bài không hợp lệ '{value}'. Phải là số phút từ 1 đến 300.",
                    )
                )
        elif tag_name == "DESCRIPTION":
            exam_description = value
        elif tag_name == "PART":
            finalize_question(idx)
            if current_group is not None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="GROUP_END",
                        message=f"Chưa đóng thẻ [GROUP_END] cho nhóm '{current_group['code']}' trước khi chuyển sang PART mới.",
                    )
                )
                finalize_group(idx)
            try:
                p_num = int(value)
                if p_num not in (5, 6, 7):
                    raise ValueError()
                current_part = p_num
            except ValueError:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="PART",
                        message=f"Giá trị PART không hợp lệ '{value}'. Chỉ chấp nhận 5, 6 hoặc 7.",
                    )
                )
        elif tag_name == "GROUP_START":
            finalize_question(idx)
            if current_group is not None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="GROUP_END",
                        message=f"Nhóm '{current_group['code']}' chưa được đóng trước khi mở nhóm '{value}'.",
                    )
                )
                finalize_group(idx)
            if current_part not in (6, 7):
                errors.append(
                    ParseError(
                        line=idx,
                        tag="GROUP_START",
                        message="Thẻ [GROUP_START] chỉ được phép dùng trong Part 6 hoặc Part 7.",
                    )
                )
            current_group = {
                "line": idx,
                "part": current_part if current_part in (6, 7) else 7,
                "code": value or f"GROUP_{len(groups) + 1}",
                "title": "",
                "passage": "",
                "shuffle_q": False,
                "question_count": 0,
            }
        elif tag_name == "GROUP_TITLE":
            if current_group is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="GROUP_TITLE",
                        message="Thẻ [GROUP_TITLE] phải nằm bên trong [GROUP_START] ... [GROUP_END].",
                    )
                )
            else:
                current_group["title"] = value
        elif tag_name == "PASSAGE":
            if current_group is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="PASSAGE",
                        message="Thẻ [PASSAGE] phải nằm bên trong [GROUP_START] ... [GROUP_END].",
                    )
                )
            else:
                in_passage = True
                passage_lines = [value] if value else []
        elif tag_name == "END_PASSAGE":
            if not in_passage:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="END_PASSAGE",
                        message="Thẻ [END_PASSAGE] xuất hiện khi chưa có thẻ [PASSAGE] tương ứng.",
                    )
                )
            else:
                in_passage = False
                if current_group is not None:
                    current_group["passage"] = "\n".join(passage_lines).strip()
                passage_lines = []
        elif tag_name == "GROUP_END":
            if current_group is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="GROUP_END",
                        message="Thẻ [GROUP_END] xuất hiện khi chưa có thẻ [GROUP_START] tương ứng.",
                    )
                )
            else:
                finalize_group(idx)
        elif tag_name == "Q":
            finalize_question(idx)
            if current_part is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="PART",
                        message="Phải khai báo thẻ [PART] (5, 6 hoặc 7) trước câu hỏi.",
                    )
                )
                continue
            q_match = Q_NUM_PATTERN.match(value)
            if not q_match:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="Q",
                        message=f"Câu hỏi thiếu số thứ tự hợp lệ ở đầu dòng: '{value[:60]}'.",
                    )
                )
                continue
            q_num = int(q_match.group(1))
            q_text = q_match.group(2).strip()
            current_q = {
                "line": idx,
                "part": current_part,
                "number": q_num,
                "content": q_text,
                "options": {},
                "key": None,
                "hint": None,
                "group_code": current_group["code"] if current_group is not None else None,
            }
            if current_group is not None:
                current_group["question_count"] += 1
        elif tag_name in ("A", "B", "C", "D"):
            if current_q is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag=tag_name,
                        message=f"Thẻ đáp án [{prefix}_{tag_name}] xuất hiện ngoài câu hỏi [Q].",
                    )
                )
            elif tag_name in current_q["options"]:
                errors.append(
                    ParseError(
                        line=idx,
                        tag=tag_name,
                        message=f"Câu {current_q['number']} bị khai báo trùng đáp án {tag_name}.",
                    )
                )
            else:
                current_q["options"][tag_name] = value
        elif tag_name == "KEY":
            if current_q is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="KEY",
                        message="Thẻ đáp án đúng [KEY] xuất hiện ngoài câu hỏi [Q].",
                    )
                )
            else:
                current_q["key"] = value.strip().upper()
                current_q["key_line"] = idx
        elif tag_name == "HINT":
            if current_q is None:
                errors.append(
                    ParseError(
                        line=idx,
                        tag="HINT",
                        message="Thẻ gợi ý [HINT] xuất hiện ngoài câu hỏi [Q].",
                    )
                )
            else:
                current_q["hint"] = value
        elif tag_name == "SHUFFLE_Q":
            val = _parse_bool(value, idx, "SHUFFLE_Q", errors)
            if current_q is not None:
                current_q["shuffle_q"] = val
            elif current_group is not None:
                current_group["shuffle_q"] = val
            elif not exam_shuffle_q_set:
                exam_shuffle_q = val
                exam_shuffle_q_set = True
        elif tag_name == "SHUFFLE_A":
            val = _parse_bool(value, idx, "SHUFFLE_A", errors)
            if current_q is not None:
                current_q["shuffle_a"] = val
            elif not exam_shuffle_a_set:
                exam_shuffle_a = val
                exam_shuffle_a_set = True

    # Finalize trailing state
    finalize_question(len(paragraphs))
    if current_group is not None:
        errors.append(
            ParseError(
                line=len(paragraphs),
                tag="GROUP_END",
                message=f"Chưa đóng thẻ [GROUP_END] cho nhóm '{current_group['code']}' ở cuối tệp.",
            )
        )
        finalize_group(len(paragraphs))

    # Global validations
    if not exam_title:
        errors.append(
            ParseError(
                line=None,
                tag="EXAM_TITLE",
                message="Thiếu thẻ bắt buộc [EXAM_TITLE] khai báo tên đề thi.",
            )
        )
    if duration_minutes is None:
        errors.append(
            ParseError(
                line=None,
                tag="DURATION",
                message="Thiếu thẻ bắt buộc [DURATION] khai báo thời gian làm bài (phút).",
            )
        )
    if not questions:
        errors.append(
            ParseError(
                line=None,
                tag="Q",
                message="Không tìm thấy câu hỏi hợp lệ nào trong tệp .docx.",
            )
        )

    if errors:
        return None, errors

    return (
        ParsedExam(
            title=exam_title or "",
            duration_minutes=duration_minutes or 75,
            description=exam_description,
            tag_prefix=detected_prefix or "2386400700",
            shuffle_questions=exam_shuffle_q,
            shuffle_answers=exam_shuffle_a,
            groups=groups,
            questions=questions,
        ),
        [],
    )
