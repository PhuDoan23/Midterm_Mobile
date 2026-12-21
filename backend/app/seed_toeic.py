"""Seed helper for TOEIC Reading Test 10 and demo student account."""

from __future__ import annotations

import logging
from pathlib import Path

from sqlmodel import Session, select

from app import crud
from app.core.db import engine
from app.models import Exam, Question, QuestionGroup, User, UserCreate
from app.services.docx_parser import parse_toeic_docx

logger = logging.getLogger(__name__)

DEMO_STUDENT_EMAIL = "student@hutech.edu.vn"
DEMO_STUDENT_PASSWORD = "Student@1234"
DEFAULT_DOCX = (
    Path(__file__).resolve().parents[2]
    / "deliverables"
    / "TOEIC_Reading_Test10_2386400700.docx"
)


def seed_toeic_demo(session: Session, docx_path: Path = DEFAULT_DOCX) -> None:
    """Ensure a demo student and published TOEIC Reading Test 10 exist."""
    student = session.exec(
        select(User).where(User.email == DEMO_STUDENT_EMAIL)
    ).first()
    if not student:
        student = crud.create_user(
            session=session,
            user_create=UserCreate(
                email=DEMO_STUDENT_EMAIL,
                password=DEMO_STUDENT_PASSWORD,
                full_name="Nguyễn Văn Sinh Viên",
                is_superuser=False,
                is_active=True,
            ),
        )
        logger.info("Created demo student account: %s", DEMO_STUDENT_EMAIL)

    existing_exam = session.exec(select(Exam)).first()
    if existing_exam:
        logger.info("TOEIC exam already seeded: %s", existing_exam.title)
        return

    if not docx_path.exists():
        logger.warning("Default TOEIC DOCX not found at %s", docx_path)
        return

    parsed, errors = parse_toeic_docx(docx_path.read_bytes())
    if errors or parsed is None:
        logger.error("Failed to seed TOEIC DOCX: %s", errors)
        return

    admin = session.exec(
        select(User).where(User.is_superuser == True)  # noqa: E712
    ).first()

    exam = Exam(
        title=parsed.title,
        description=parsed.description,
        duration_minutes=parsed.duration_minutes,
        tag_prefix=parsed.tag_prefix,
        shuffle_questions=parsed.shuffle_questions,
        shuffle_answers=parsed.shuffle_answers,
        is_published=True,
        source_filename=docx_path.name,
        created_by_id=admin.id if admin else None,
    )
    from datetime import UTC, datetime

    exam.published_at = datetime.now(UTC)
    session.add(exam)
    session.flush()

    group_map: dict[str, QuestionGroup] = {}
    for pg in parsed.groups:
        grp = QuestionGroup(
            exam_id=exam.id,
            part=pg.part,
            group_code=pg.group_code,
            title=pg.title,
            passage_content=pg.passage_content,
            order_index=pg.order_index,
            shuffle_questions=pg.shuffle_questions,
        )
        session.add(grp)
        session.flush()
        group_map[pg.group_code] = grp

    for pq in parsed.questions:
        grp = group_map.get(pq.group_code) if pq.group_code else None
        session.add(
            Question(
                exam_id=exam.id,
                group_id=grp.id if grp else None,
                part=pq.part,
                question_number=pq.question_number,
                content=pq.content,
                option_a=pq.option_a,
                option_b=pq.option_b,
                option_c=pq.option_c,
                option_d=pq.option_d,
                correct_option=pq.correct_option,
                hint=pq.hint,
                shuffle_question=pq.shuffle_question,
                shuffle_answers=pq.shuffle_answers,
                order_index=pq.order_index,
            )
        )
    session.commit()
    logger.info(
        "Seeded TOEIC exam '%s' (%d questions, %d groups)",
        exam.title,
        len(parsed.questions),
        len(parsed.groups),
    )


def main() -> None:
    logging.basicConfig(level=logging.INFO)
    with Session(engine) as session:
        seed_toeic_demo(session)


if __name__ == "__main__":
    main()
