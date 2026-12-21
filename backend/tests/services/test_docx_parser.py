from pathlib import Path

from app.services.docx_parser import parse_toeic_docx

REPO_ROOT = Path(__file__).resolve().parents[3]


def test_parse_valid_toeic_reading_test10() -> None:
    docx_path = REPO_ROOT / "deliverables" / "TOEIC_Reading_Test10_2386400700.docx"
    exam, errors = parse_toeic_docx(docx_path.read_bytes())

    assert errors == []
    assert exam is not None
    assert exam.duration_minutes == 75
    assert exam.tag_prefix == "2386400700"
    assert exam.shuffle_questions is True
    assert exam.shuffle_answers is True
    assert len(exam.groups) == 19
    assert len(exam.questions) == 100
    assert sum(1 for q in exam.questions if q.part == 5) == 30
    assert sum(1 for q in exam.questions if q.part == 6) == 16
    assert sum(1 for q in exam.questions if q.part == 7) == 54
    assert all(q.correct_option in {"A", "B", "C", "D"} for q in exam.questions)
    assert all(q.hint for q in exam.questions)


def test_parse_invalid_docx_reports_errors_and_returns_none() -> None:
    docx_path = REPO_ROOT / "deliverables" / "TOEIC_Sample_Invalid_Rollback_Test.docx"
    exam, errors = parse_toeic_docx(docx_path.read_bytes())

    assert exam is None
    assert len(errors) >= 4
    messages = " ".join(e.message for e in errors)
    assert "102" in messages
    assert "GROUP_END" in messages or "END_PASSAGE" in messages


def test_parse_rejects_mismatched_student_prefix() -> None:
    docx_path = REPO_ROOT / "deliverables" / "TOEIC_Reading_Test10_2386400700.docx"
    exam, errors = parse_toeic_docx(docx_path.read_bytes(), expected_prefix="9999999999")

    assert exam is None
    assert len(errors) > 0
    assert any("9999999999" in e.message for e in errors)


def test_parse_rejects_non_docx_bytes() -> None:
    exam, errors = parse_toeic_docx(b"not a zip file")
    assert exam is None
    assert len(errors) == 1
    assert errors[0].tag == "FILE"
