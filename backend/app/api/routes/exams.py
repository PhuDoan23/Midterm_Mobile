"""Exam management, DOCX import (strict rollback), publishing, editing, and analytics routes."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime
from typing import Any

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from fastapi.responses import JSONResponse
from sqlmodel import func, select

from app.api.deps import CurrentUser, SessionDep, get_current_active_superuser
from app.models import (
    AttemptAnswer,
    Exam,
    ExamAnalyticsPublic,
    ExamAttempt,
    ExamDetailAdminPublic,
    ExamImportResultPublic,
    ExamPublishUpdate,
    ExamsSummaryPublic,
    ExamSummaryPublic,
    ExamUpdate,
    Message,
    Question,
    QuestionGroup,
    QuestionGroupPublic,
    QuestionGroupUpdate,
    QuestionPublicAdmin,
    QuestionUpdate,
    RecentAttemptStatPublic,
    TopWrongQuestionPublic,
    User,
)
from app.services.docx_parser import parse_toeic_docx

router = APIRouter(prefix="/exams", tags=["exams"])


def _utcnow() -> datetime:
    return datetime.now(UTC)


def _build_exam_summary(session: SessionDep, exam: Exam) -> ExamSummaryPublic:
    questions = session.exec(
        select(Question.part).where(Question.exam_id == exam.id)
    ).all()
    group_count = session.exec(
        select(func.count()).select_from(QuestionGroup).where(QuestionGroup.exam_id == exam.id)
    ).one()
    attempt_count = session.exec(
        select(func.count()).select_from(ExamAttempt).where(ExamAttempt.exam_id == exam.id)
    ).one()

    part5_count = sum(1 for p in questions if p == 5)
    part6_count = sum(1 for p in questions if p == 6)
    part7_count = sum(1 for p in questions if p == 7)

    return ExamSummaryPublic(
        id=exam.id,
        title=exam.title,
        description=exam.description,
        duration_minutes=exam.duration_minutes,
        tag_prefix=exam.tag_prefix,
        shuffle_questions=exam.shuffle_questions,
        shuffle_answers=exam.shuffle_answers,
        is_published=exam.is_published,
        published_at=exam.published_at,
        source_filename=exam.source_filename,
        question_count=len(questions),
        group_count=int(group_count),
        part5_count=part5_count,
        part6_count=part6_count,
        part7_count=part7_count,
        attempt_count=int(attempt_count),
        created_at=exam.created_at,
        updated_at=exam.updated_at,
    )


# ---------------------------------------------------------------------------
# Student endpoints (published exams only)
# ---------------------------------------------------------------------------


@router.get("/", response_model=ExamsSummaryPublic)
def list_published_exams(
    session: SessionDep,
    current_user: CurrentUser,  # noqa: ARG001
) -> ExamsSummaryPublic:
    """List all published TOEIC exams available for students to take."""
    statement = (
        select(Exam)
        .where(Exam.is_published == True)  # noqa: E712
        .order_by(Exam.published_at.desc(), Exam.created_at.desc())  # type: ignore[union-attr]
    )
    exams = session.exec(statement).all()
    summaries = [_build_exam_summary(session, exam) for exam in exams]
    return ExamsSummaryPublic(data=summaries, count=len(summaries))


# ---------------------------------------------------------------------------
# Lecturer / Admin endpoints (require superuser)
# ---------------------------------------------------------------------------


@router.get(
    "/manage",
    response_model=ExamsSummaryPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
def list_all_exams_for_lecturer(session: SessionDep) -> ExamsSummaryPublic:
    """List all exams (draft and published) for lecturer management."""
    exams = session.exec(
        select(Exam).order_by(Exam.created_at.desc())  # type: ignore[attr-defined]
    ).all()
    summaries = [_build_exam_summary(session, exam) for exam in exams]
    return ExamsSummaryPublic(data=summaries, count=len(summaries))


@router.post(
    "/import",
    response_model=ExamImportResultPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
async def import_exam_docx(
    session: SessionDep,
    current_user: CurrentUser,
    file: UploadFile = File(...),
    expected_prefix: str | None = Form(default=None),
) -> Any:
    """Import a standardized [MSSV_TAG] TOEIC Reading .docx file.

    STRICT ROLLBACK: if ANY validation error occurs, NO records are written to
    the database and HTTP 422 is returned with the full list of errors.
    """
    filename = file.filename or "exam.docx"
    if not filename.lower().endswith(".docx"):
        return JSONResponse(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            content={
                "message": "Chỉ hỗ trợ tệp Microsoft Word (.docx).",
                "errors": [
                    {
                        "line": None,
                        "tag": "FILE",
                        "message": f"Định dạng tệp '{filename}' không hợp lệ. Vui lòng chọn tệp .docx.",
                    }
                ],
            },
        )

    raw_bytes = await file.read()
    if len(raw_bytes) > 25 * 1024 * 1024:
        return JSONResponse(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            content={
                "message": "Kích thước tệp vượt quá giới hạn 25 MB.",
                "errors": [],
            },
        )

    parsed_exam, parse_errors = parse_toeic_docx(
        raw_bytes,
        expected_prefix=expected_prefix.strip() if expected_prefix else None,
    )
    if parse_errors or parsed_exam is None:
        return JSONResponse(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            content={
                "message": (
                    f"Phát hiện {len(parse_errors)} lỗi định dạng trong tệp '{filename}'. "
                    "Hệ thống đã hủy (rollback) toàn bộ quá trình import và chưa lưu vào CSDL."
                ),
                "errors": [
                    {"line": e.line, "tag": e.tag, "message": e.message}
                    for e in parse_errors
                ],
            },
        )

    # Atomic DB insert — roll back completely on any error
    try:
        now = _utcnow()
        exam = Exam(
            title=parsed_exam.title,
            description=parsed_exam.description,
            duration_minutes=parsed_exam.duration_minutes,
            tag_prefix=parsed_exam.tag_prefix,
            shuffle_questions=parsed_exam.shuffle_questions,
            shuffle_answers=parsed_exam.shuffle_answers,
            is_published=False,
            source_filename=filename,
            created_by_id=current_user.id,
            created_at=now,
            updated_at=now,
        )
        session.add(exam)
        session.flush()

        group_map: dict[str, QuestionGroup] = {}
        for pg in parsed_exam.groups:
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

        for pq in parsed_exam.questions:
            grp = group_map.get(pq.group_code) if pq.group_code else None
            q = Question(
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
            session.add(q)

        session.commit()
        session.refresh(exam)
    except Exception as exc:
        session.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Lỗi lưu cơ sở dữ liệu (đã rollback toàn bộ): {exc}",
        )

    summary = _build_exam_summary(session, exam)
    return ExamImportResultPublic(
        exam=summary,
        imported_questions=len(parsed_exam.questions),
        imported_groups=len(parsed_exam.groups),
        message=(
            f"Import thành công đề thi '{exam.title}' với "
            f"{len(parsed_exam.questions)} câu hỏi và {len(parsed_exam.groups)} nhóm bài đọc."
        ),
    )


@router.get(
    "/{exam_id}/manage",
    response_model=ExamDetailAdminPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
def get_exam_detail_for_lecturer(
    session: SessionDep,
    exam_id: uuid.UUID,
) -> ExamDetailAdminPublic:
    """Full preview of an exam including all passages, questions, keys, and hints."""
    exam = session.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")

    groups = session.exec(
        select(QuestionGroup)
        .where(QuestionGroup.exam_id == exam_id)
        .order_by(QuestionGroup.order_index)
    ).all()
    questions = session.exec(
        select(Question)
        .where(Question.exam_id == exam_id)
        .order_by(Question.order_index, Question.question_number)
    ).all()

    summary = _build_exam_summary(session, exam)
    return ExamDetailAdminPublic(
        **summary.model_dump(),
        groups=[QuestionGroupPublic.model_validate(g) for g in groups],
        questions=[QuestionPublicAdmin.model_validate(q) for q in questions],
    )


@router.patch(
    "/{exam_id}",
    response_model=ExamSummaryPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
def update_exam(
    session: SessionDep,
    exam_id: uuid.UUID,
    exam_in: ExamUpdate,
) -> ExamSummaryPublic:
    """Edit exam metadata (title, duration, description, shuffle flags)."""
    exam = session.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")
    update_data = exam_in.model_dump(exclude_unset=True)
    exam.sqlmodel_update(update_data)
    exam.updated_at = _utcnow()
    session.add(exam)
    session.commit()
    session.refresh(exam)
    return _build_exam_summary(session, exam)


@router.patch(
    "/{exam_id}/publish",
    response_model=ExamSummaryPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
def set_exam_publish_status(
    session: SessionDep,
    exam_id: uuid.UUID,
    body: ExamPublishUpdate,
) -> ExamSummaryPublic:
    """Publish (activate exam session) or unpublish an exam."""
    exam = session.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")
    q_count = session.exec(
        select(func.count()).select_from(Question).where(Question.exam_id == exam_id)
    ).one()
    if body.is_published and q_count == 0:
        raise HTTPException(
            status_code=400,
            detail="Không thể xuất bản đề thi chưa có câu hỏi.",
        )
    exam.is_published = body.is_published
    exam.published_at = _utcnow() if body.is_published else None
    exam.updated_at = _utcnow()
    session.add(exam)
    session.commit()
    session.refresh(exam)
    return _build_exam_summary(session, exam)


@router.patch(
    "/{exam_id}/groups/{group_id}",
    response_model=QuestionGroupPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
def update_question_group(
    session: SessionDep,
    exam_id: uuid.UUID,
    group_id: uuid.UUID,
    group_in: QuestionGroupUpdate,
) -> QuestionGroupPublic:
    """Update passage content/title/shuffle flag for a Part 6/7 group."""
    group = session.get(QuestionGroup, group_id)
    if not group or group.exam_id != exam_id:
        raise HTTPException(status_code=404, detail="Không tìm thấy nhóm bài đọc.")
    group.sqlmodel_update(group_in.model_dump(exclude_unset=True))
    exam = session.get(Exam, exam_id)
    if exam:
        exam.updated_at = _utcnow()
        session.add(exam)
    session.add(group)
    session.commit()
    session.refresh(group)
    return QuestionGroupPublic.model_validate(group)


@router.patch(
    "/{exam_id}/questions/{question_id}",
    response_model=QuestionPublicAdmin,
    dependencies=[Depends(get_current_active_superuser)],
)
def update_question(
    session: SessionDep,
    exam_id: uuid.UUID,
    question_id: uuid.UUID,
    question_in: QuestionUpdate,
) -> QuestionPublicAdmin:
    """Update question text, choices, correct answer, hint, or shuffle flags."""
    question = session.get(Question, question_id)
    if not question or question.exam_id != exam_id:
        raise HTTPException(status_code=404, detail="Không tìm thấy câu hỏi.")
    question.sqlmodel_update(question_in.model_dump(exclude_unset=True))
    exam = session.get(Exam, exam_id)
    if exam:
        exam.updated_at = _utcnow()
        session.add(exam)
    session.add(question)
    session.commit()
    session.refresh(question)
    return QuestionPublicAdmin.model_validate(question)


@router.delete(
    "/{exam_id}",
    response_model=Message,
    dependencies=[Depends(get_current_active_superuser)],
)
def delete_exam(
    session: SessionDep,
    exam_id: uuid.UUID,
) -> Message:
    """Delete an exam and all associated groups, questions, and attempts."""
    exam = session.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")
    session.delete(exam)
    session.commit()
    return Message(message="Đã xóa đề thi thành công.")


@router.get(
    "/{exam_id}/analytics",
    response_model=ExamAnalyticsPublic,
    dependencies=[Depends(get_current_active_superuser)],
)
def get_exam_analytics(
    session: SessionDep,
    exam_id: uuid.UUID,
) -> ExamAnalyticsPublic:
    """Compute instructor analytics: attempts, avg score, part accuracy, top 10 missed questions."""
    exam = session.get(Exam, exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")

    questions = session.exec(
        select(Question).where(Question.exam_id == exam_id)
    ).all()
    q_map = {q.id: q for q in questions}

    attempts = session.exec(
        select(ExamAttempt)
        .where(ExamAttempt.exam_id == exam_id)
        .order_by(ExamAttempt.started_at.desc())  # type: ignore[attr-defined]
    ).all()
    completed = [a for a in attempts if a.status in ("submitted", "expired")]
    in_progress = [a for a in attempts if a.status == "in_progress"]

    scores = [a.score for a in completed]
    toeic_scores = [a.toeic_score for a in completed]
    avg_score = round(sum(scores) / len(scores), 2) if scores else 0.0
    avg_toeic = round(sum(toeic_scores) / len(toeic_scores), 1) if toeic_scores else 0.0
    highest_score = round(max(scores), 2) if scores else 0.0
    lowest_score = round(min(scores), 2) if scores else 0.0

    # Aggregate question-level accuracy across completed attempts
    completed_ids = [a.id for a in completed]
    answers_by_q: dict[uuid.UUID, list[AttemptAnswer]] = {}
    part_totals: dict[int, list[int]] = {5: [0, 0], 6: [0, 0], 7: [0, 0]}

    if completed_ids:
        all_answers = session.exec(
            select(AttemptAnswer).where(
                AttemptAnswer.attempt_id.in_(completed_ids)  # type: ignore[attr-defined]
            )
        ).all()
        for ans in all_answers:
            answers_by_q.setdefault(ans.question_id, []).append(ans)
            q = q_map.get(ans.question_id)
            if q and q.part in part_totals:
                part_totals[q.part][1] += 1
                if ans.is_correct:
                    part_totals[q.part][0] += 1

    # Account for skipped questions with no AttemptAnswer row
    for q in questions:
        total_for_q = len(completed_ids)
        existing_for_q = len(answers_by_q.get(q.id, []))
        missing = max(0, total_for_q - existing_for_q)
        if missing and q.part in part_totals:
            part_totals[q.part][1] += missing

    part_accuracy: dict[str, float] = {}
    for p_num, (corr, tot) in part_totals.items():
        part_accuracy[f"Part {p_num}"] = round((corr / tot) * 100, 1) if tot > 0 else 0.0

    wrong_stats: list[TopWrongQuestionPublic] = []
    if completed_ids:
        for q in questions:
            q_answers = answers_by_q.get(q.id, [])
            correct_hits = sum(1 for a in q_answers if a.is_correct is True)
            wrong_hits = len(completed_ids) - correct_hits
            if wrong_hits > 0:
                wrong_stats.append(
                    TopWrongQuestionPublic(
                        question_id=q.id,
                        question_number=q.question_number,
                        part=q.part,
                        content=q.content,
                        correct_option=q.correct_option,
                        wrong_count=wrong_hits,
                        answered_count=len(completed_ids),
                        wrong_rate=round((wrong_hits / len(completed_ids)) * 100, 1),
                    )
                )
    wrong_stats.sort(key=lambda item: (-item.wrong_count, item.question_number))
    top_wrong = wrong_stats[:10]

    # Recent attempts with user info
    user_ids = list({a.user_id for a in attempts[:20]})
    users_map: dict[uuid.UUID, User] = {}
    if user_ids:
        users = session.exec(
            select(User).where(User.id.in_(user_ids))  # type: ignore[attr-defined]
        ).all()
        users_map = {u.id: u for u in users}

    recent = [
        RecentAttemptStatPublic(
            attempt_id=a.id,
            student_email=users_map[a.user_id].email if a.user_id in users_map else "unknown",
            student_name=users_map[a.user_id].full_name if a.user_id in users_map else None,
            status=a.status,
            correct_count=a.correct_count,
            wrong_count=a.wrong_count,
            skipped_count=a.skipped_count,
            score=a.score,
            toeic_score=a.toeic_score,
            submitted_at=a.submitted_at,
        )
        for a in attempts[:20]
    ]

    return ExamAnalyticsPublic(
        exam_id=exam.id,
        exam_title=exam.title,
        is_published=exam.is_published,
        question_count=len(questions),
        total_attempts=len(attempts),
        completed_attempts=len(completed),
        in_progress_attempts=len(in_progress),
        average_score=avg_score,
        average_toeic_score=avg_toeic,
        highest_score=highest_score,
        lowest_score=lowest_score,
        part_accuracy=part_accuracy,
        top_wrong_questions=top_wrong,
        recent_attempts=recent,
    )
