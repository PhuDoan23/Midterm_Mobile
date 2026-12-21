"""Student exam-taking routes: start/resume, auto-save, clear choice, timer expiry, submit & review."""

from __future__ import annotations

import json
import uuid
from datetime import UTC, datetime, timedelta

from fastapi import APIRouter, HTTPException
from sqlmodel import select

from app.api.deps import CurrentUser, SessionDep
from app.models import (
    AttemptAnswer,
    AttemptHistoryItemPublic,
    AttemptHistoryPublic,
    AttemptResultDetailPublic,
    AttemptSessionPublic,
    Exam,
    ExamAttempt,
    Question,
    QuestionGroup,
    QuestionGroupPublic,
    ReviewQuestionPublic,
    SaveAnswerRequest,
    SaveAnswerResponse,
    StudentOptionPublic,
    StudentQuestionPublic,
    SubmitAttemptResponse,
)
from app.services.toeic_scoring import (
    build_attempt_orders,
    estimate_toeic_reading_score,
)

router = APIRouter(prefix="/attempts", tags=["attempts"])

DISPLAY_LABELS = ("A", "B", "C", "D")


def _utcnow() -> datetime:
    return datetime.now(UTC)


def _ensure_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


def _grade_attempt(
    session: SessionDep,
    attempt: ExamAttempt,
    *,
    mark_status: str = "submitted",
) -> ExamAttempt:
    """Auto-grade attempt against canonical Question.correct_option."""
    questions = session.exec(
        select(Question).where(Question.exam_id == attempt.exam_id)
    ).all()
    existing_answers = session.exec(
        select(AttemptAnswer).where(AttemptAnswer.attempt_id == attempt.id)
    ).all()
    ans_map = {a.question_id: a for a in existing_answers}

    correct = 0
    wrong = 0
    skipped = 0
    now = _utcnow()

    for q in questions:
        ans = ans_map.get(q.id)
        if ans is None or not ans.selected_option:
            skipped += 1
            if ans is not None:
                ans.is_correct = None
                session.add(ans)
        elif ans.selected_option == q.correct_option:
            correct += 1
            ans.is_correct = True
            session.add(ans)
        else:
            wrong += 1
            ans.is_correct = False
            session.add(ans)

    total = len(questions)
    score = round((correct / total) * 100, 2) if total > 0 else 0.0
    toeic_score = estimate_toeic_reading_score(correct, total)

    attempt.status = mark_status
    attempt.submitted_at = now
    attempt.total_questions = total
    attempt.correct_count = correct
    attempt.wrong_count = wrong
    attempt.skipped_count = skipped
    attempt.score = score
    attempt.toeic_score = toeic_score
    session.add(attempt)
    session.commit()
    session.refresh(attempt)
    return attempt


def _check_access(attempt: ExamAttempt, current_user: CurrentUser) -> None:
    if attempt.user_id != current_user.id and not current_user.is_superuser:
        raise HTTPException(
            status_code=403,
            detail="Bạn không có quyền truy cập lượt làm bài này.",
        )


def _serialize_session(
    session: SessionDep,
    attempt: ExamAttempt,
    exam: Exam,
) -> AttemptSessionPublic:
    groups = session.exec(
        select(QuestionGroup)
        .where(QuestionGroup.exam_id == exam.id)
        .order_by(QuestionGroup.order_index)
    ).all()
    questions = session.exec(
        select(Question).where(Question.exam_id == exam.id)
    ).all()
    q_by_id = {str(q.id): q for q in questions}

    answers = session.exec(
        select(AttemptAnswer).where(AttemptAnswer.attempt_id == attempt.id)
    ).all()
    selected_by_qid = {str(a.question_id): a.selected_option for a in answers}

    try:
        q_order: list[str] = json.loads(attempt.question_order_json or "[]")
    except json.JSONDecodeError:
        q_order = []
    if not q_order:
        q_order = [
            str(q.id)
            for q in sorted(questions, key=lambda x: (x.part, x.order_index, x.question_number))
        ]

    try:
        opt_order_map: dict[str, list[str]] = json.loads(attempt.option_order_json or "{}")
    except json.JSONDecodeError:
        opt_order_map = {}

    ordered_student_qs: list[StudentQuestionPublic] = []
    for idx, qid_str in enumerate(q_order, start=1):
        q = q_by_id.get(qid_str)
        if not q:
            continue
        opt_keys = opt_order_map.get(qid_str, ["A", "B", "C", "D"])
        raw_options = {
            "A": q.option_a,
            "B": q.option_b,
            "C": q.option_c,
            "D": q.option_d,
        }
        options = [
            StudentOptionPublic(
                key=orig_key,
                label=DISPLAY_LABELS[opt_idx],
                text=raw_options[orig_key],
            )
            for opt_idx, orig_key in enumerate(opt_keys)
            if orig_key in raw_options
        ]
        ordered_student_qs.append(
            StudentQuestionPublic(
                id=q.id,
                group_id=q.group_id,
                part=q.part,
                question_number=q.question_number,
                display_index=idx,
                content=q.content,
                options=options,
                selected_option=selected_by_qid.get(qid_str),
            )
        )

    now = _utcnow()
    remaining = max(0, int((_ensure_utc(attempt.expires_at) - now).total_seconds()))
    if attempt.status != "in_progress":
        remaining = 0

    return AttemptSessionPublic(
        id=attempt.id,
        exam_id=exam.id,
        exam_title=exam.title,
        duration_minutes=exam.duration_minutes,
        status=attempt.status,
        started_at=attempt.started_at,
        expires_at=attempt.expires_at,
        remaining_seconds=remaining,
        submitted_at=attempt.submitted_at,
        total_questions=len(ordered_student_qs),
        groups=[QuestionGroupPublic.model_validate(g) for g in groups],
        questions=ordered_student_qs,
    )


@router.get("/me", response_model=AttemptHistoryPublic)
def list_my_attempts(
    session: SessionDep,
    current_user: CurrentUser,
) -> AttemptHistoryPublic:
    """List current student's exam attempts (in-progress and completed)."""
    attempts = session.exec(
        select(ExamAttempt)
        .where(ExamAttempt.user_id == current_user.id)
        .order_by(ExamAttempt.started_at.desc())  # type: ignore[attr-defined]
    ).all()
    exam_ids = list({a.exam_id for a in attempts})
    exams_map: dict[uuid.UUID, Exam] = {}
    if exam_ids:
        exams = session.exec(
            select(Exam).where(Exam.id.in_(exam_ids))  # type: ignore[attr-defined]
        ).all()
        exams_map = {e.id: e for e in exams}

    data = [
        AttemptHistoryItemPublic(
            id=a.id,
            exam_id=a.exam_id,
            exam_title=exams_map[a.exam_id].title if a.exam_id in exams_map else "Đề thi đã xóa",
            status=a.status,
            started_at=a.started_at,
            submitted_at=a.submitted_at,
            total_questions=a.total_questions,
            correct_count=a.correct_count,
            wrong_count=a.wrong_count,
            skipped_count=a.skipped_count,
            score=a.score,
            toeic_score=a.toeic_score,
        )
        for a in attempts
    ]
    return AttemptHistoryPublic(data=data, count=len(data))


@router.post("/start/{exam_id}", response_model=AttemptSessionPublic)
def start_or_resume_exam(
    session: SessionDep,
    current_user: CurrentUser,
    exam_id: uuid.UUID,
) -> AttemptSessionPublic:
    """Start a new exam attempt or resume an existing active in-progress attempt."""
    exam = session.get(Exam, exam_id)
    if not exam or (not exam.is_published and not current_user.is_superuser):
        raise HTTPException(
            status_code=404,
            detail="Không tìm thấy đề thi hoặc đề thi chưa được xuất bản.",
        )

    now = _utcnow()
    # Check for existing in-progress attempt
    active_attempt = session.exec(
        select(ExamAttempt)
        .where(
            ExamAttempt.exam_id == exam_id,
            ExamAttempt.user_id == current_user.id,
            ExamAttempt.status == "in_progress",
        )
        .order_by(ExamAttempt.started_at.desc())  # type: ignore[attr-defined]
    ).first()

    if active_attempt:
        if now >= _ensure_utc(active_attempt.expires_at):
            _grade_attempt(session, active_attempt, mark_status="expired")
        else:
            return _serialize_session(session, active_attempt, exam)

    groups = session.exec(
        select(QuestionGroup).where(QuestionGroup.exam_id == exam_id)
    ).all()
    questions = session.exec(
        select(Question).where(Question.exam_id == exam_id)
    ).all()
    if not questions:
        raise HTTPException(status_code=400, detail="Đề thi chưa có câu hỏi nào.")

    q_order, opt_order = build_attempt_orders(exam, list(groups), list(questions))
    expires_at = now + timedelta(minutes=exam.duration_minutes)

    attempt = ExamAttempt(
        exam_id=exam.id,
        user_id=current_user.id,
        status="in_progress",
        started_at=now,
        expires_at=expires_at,
        total_questions=len(questions),
        skipped_count=len(questions),
        question_order_json=json.dumps(q_order),
        option_order_json=json.dumps(opt_order),
    )
    session.add(attempt)
    session.commit()
    session.refresh(attempt)
    return _serialize_session(session, attempt, exam)


@router.get("/{attempt_id}", response_model=AttemptSessionPublic)
def get_attempt_session(
    session: SessionDep,
    current_user: CurrentUser,
    attempt_id: uuid.UUID,
) -> AttemptSessionPublic:
    """Retrieve active exam session (auto-expires & grades if timer ran out)."""
    attempt = session.get(ExamAttempt, attempt_id)
    if not attempt:
        raise HTTPException(status_code=404, detail="Không tìm thấy lượt làm bài.")
    _check_access(attempt, current_user)

    exam = session.get(Exam, attempt.exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")

    if attempt.status == "in_progress" and _utcnow() >= _ensure_utc(attempt.expires_at):
        attempt = _grade_attempt(session, attempt, mark_status="expired")

    return _serialize_session(session, attempt, exam)


@router.put("/{attempt_id}/answer", response_model=SaveAnswerResponse)
def save_answer(
    session: SessionDep,
    current_user: CurrentUser,
    attempt_id: uuid.UUID,
    payload: SaveAnswerRequest,
) -> SaveAnswerResponse:
    """Temporarily save or clear (selected_option=null) an answer during an active exam."""
    attempt = session.get(ExamAttempt, attempt_id)
    if not attempt:
        raise HTTPException(status_code=404, detail="Không tìm thấy lượt làm bài.")
    _check_access(attempt, current_user)

    if attempt.status != "in_progress":
        raise HTTPException(
            status_code=400,
            detail="Bài thi đã kết thúc hoặc đã được nộp, không thể thay đổi đáp án.",
        )

    now = _utcnow()
    if now >= _ensure_utc(attempt.expires_at):
        _grade_attempt(session, attempt, mark_status="expired")
        raise HTTPException(
            status_code=400,
            detail="Đã hết thời gian làm bài. Hệ thống đã tự động nộp bài và khóa lựa chọn.",
        )

    question = session.get(Question, payload.question_id)
    if not question or question.exam_id != attempt.exam_id:
        raise HTTPException(status_code=404, detail="Câu hỏi không thuộc đề thi này.")

    ans = session.exec(
        select(AttemptAnswer).where(
            AttemptAnswer.attempt_id == attempt.id,
            AttemptAnswer.question_id == payload.question_id,
        )
    ).first()
    if ans is None:
        ans = AttemptAnswer(
            attempt_id=attempt.id,
            question_id=payload.question_id,
            selected_option=payload.selected_option,
            updated_at=now,
        )
    else:
        ans.selected_option = payload.selected_option
        ans.updated_at = now
    session.add(ans)
    session.commit()

    all_answers = session.exec(
        select(AttemptAnswer).where(AttemptAnswer.attempt_id == attempt.id)
    ).all()
    answered_count = sum(1 for a in all_answers if a.selected_option is not None)
    unanswered_count = max(0, attempt.total_questions - answered_count)

    return SaveAnswerResponse(
        question_id=payload.question_id,
        selected_option=payload.selected_option,
        answered_count=answered_count,
        unanswered_count=unanswered_count,
        saved_at=now,
    )


@router.post("/{attempt_id}/submit", response_model=SubmitAttemptResponse)
def submit_attempt(
    session: SessionDep,
    current_user: CurrentUser,
    attempt_id: uuid.UUID,
) -> SubmitAttemptResponse:
    """Submit an exam attempt and immediately auto-grade."""
    attempt = session.get(ExamAttempt, attempt_id)
    if not attempt:
        raise HTTPException(status_code=404, detail="Không tìm thấy lượt làm bài.")
    _check_access(attempt, current_user)

    exam = session.get(Exam, attempt.exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")

    if attempt.status == "in_progress":
        mark_status = (
            "expired" if _utcnow() >= _ensure_utc(attempt.expires_at) else "submitted"
        )
        attempt = _grade_attempt(session, attempt, mark_status=mark_status)

    return SubmitAttemptResponse(
        id=attempt.id,
        exam_id=attempt.exam_id,
        exam_title=exam.title,
        status=attempt.status,
        started_at=attempt.started_at,
        submitted_at=attempt.submitted_at or _utcnow(),
        total_questions=attempt.total_questions,
        correct_count=attempt.correct_count,
        wrong_count=attempt.wrong_count,
        skipped_count=attempt.skipped_count,
        score=attempt.score,
        toeic_score=attempt.toeic_score,
    )


@router.get("/{attempt_id}/result", response_model=AttemptResultDetailPublic)
def get_attempt_result(
    session: SessionDep,
    current_user: CurrentUser,
    attempt_id: uuid.UUID,
) -> AttemptResultDetailPublic:
    """Detailed exam result with summary counts, part stats, correct keys, and hints."""
    attempt = session.get(ExamAttempt, attempt_id)
    if not attempt:
        raise HTTPException(status_code=404, detail="Không tìm thấy lượt làm bài.")
    _check_access(attempt, current_user)

    if attempt.status == "in_progress":
        if _utcnow() >= _ensure_utc(attempt.expires_at):
            attempt = _grade_attempt(session, attempt, mark_status="expired")
        else:
            raise HTTPException(
                status_code=400,
                detail="Bài thi chưa được nộp nên chưa có kết quả chi tiết.",
            )

    exam = session.get(Exam, attempt.exam_id)
    if not exam:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề thi.")

    groups = session.exec(
        select(QuestionGroup)
        .where(QuestionGroup.exam_id == exam.id)
        .order_by(QuestionGroup.order_index)
    ).all()
    questions = session.exec(
        select(Question).where(Question.exam_id == exam.id)
    ).all()
    q_by_id = {str(q.id): q for q in questions}

    answers = session.exec(
        select(AttemptAnswer).where(AttemptAnswer.attempt_id == attempt.id)
    ).all()
    ans_by_qid = {str(a.question_id): a for a in answers}

    try:
        q_order: list[str] = json.loads(attempt.question_order_json or "[]")
    except json.JSONDecodeError:
        q_order = []
    if not q_order:
        q_order = [
            str(q.id)
            for q in sorted(questions, key=lambda x: (x.part, x.order_index, x.question_number))
        ]

    part_stats: dict[str, dict[str, int]] = {
        "Part 5": {"correct": 0, "wrong": 0, "skipped": 0, "total": 0},
        "Part 6": {"correct": 0, "wrong": 0, "skipped": 0, "total": 0},
        "Part 7": {"correct": 0, "wrong": 0, "skipped": 0, "total": 0},
    }

    review_qs: list[ReviewQuestionPublic] = []
    for idx, qid_str in enumerate(q_order, start=1):
        q = q_by_id.get(qid_str)
        if not q:
            continue
        ans = ans_by_qid.get(qid_str)
        sel = ans.selected_option if ans else None
        is_corr = ans.is_correct if ans else None
        p_key = f"Part {q.part}"
        part_stats[p_key]["total"] += 1
        if sel is None:
            part_stats[p_key]["skipped"] += 1
        elif is_corr:
            part_stats[p_key]["correct"] += 1
        else:
            part_stats[p_key]["wrong"] += 1

        review_qs.append(
            ReviewQuestionPublic(
                id=q.id,
                group_id=q.group_id,
                part=q.part,
                question_number=q.question_number,
                display_index=idx,
                content=q.content,
                option_a=q.option_a,
                option_b=q.option_b,
                option_c=q.option_c,
                option_d=q.option_d,
                correct_option=q.correct_option,
                selected_option=sel,
                is_correct=is_corr,
                hint=q.hint,
            )
        )

    return AttemptResultDetailPublic(
        id=attempt.id,
        exam_id=attempt.exam_id,
        exam_title=exam.title,
        status=attempt.status,
        started_at=attempt.started_at,
        submitted_at=attempt.submitted_at or _utcnow(),
        total_questions=attempt.total_questions,
        correct_count=attempt.correct_count,
        wrong_count=attempt.wrong_count,
        skipped_count=attempt.skipped_count,
        score=attempt.score,
        toeic_score=attempt.toeic_score,
        part_stats=part_stats,
        groups=[QuestionGroupPublic.model_validate(g) for g in groups],
        questions=review_qs,
    )
