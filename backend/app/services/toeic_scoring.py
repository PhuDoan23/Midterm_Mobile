"""Scoring and shuffling utilities for TOEIC Reading attempts."""

from __future__ import annotations

import random

from app.models import Exam, Question, QuestionGroup


def estimate_toeic_reading_score(correct_count: int, total_questions: int) -> int:
    """Convert raw reading correct answers to approximate TOEIC Reading score (5-495)."""
    if total_questions <= 0:
        return 5
    ratio = max(0.0, min(1.0, correct_count / total_questions))
    # Approximate ETS Reading conversion curve (rounded to nearest 5)
    raw = 5 + ratio * 490
    score = int(round(raw / 5.0) * 5)
    return max(5, min(495, score))


def build_attempt_orders(
    exam: Exam,
    groups: list[QuestionGroup],
    questions: list[Question],
) -> tuple[list[str], dict[str, list[str]]]:
    """Generate deterministic-for-this-attempt shuffled question & answer orders.

    Respects shuffle_questions / shuffle_answers flags at exam, group, and
    question levels. Grouped Part 6/7 questions stay attached to their passage
    so passages remain coherent!
    """
    part5 = [q for q in questions if q.part == 5]
    part5.sort(key=lambda x: x.order_index)

    if exam.shuffle_questions:
        fixed_p5 = [(i, q) for i, q in enumerate(part5) if not q.shuffle_question]
        movable_p5 = [q for q in part5 if q.shuffle_question]
        random.shuffle(movable_p5)
        result_p5: list[Question] = []
        movable_iter = iter(movable_p5)
        fixed_map = dict(fixed_p5)
        for i in range(len(part5)):
            if i in fixed_map:
                result_p5.append(fixed_map[i])
            else:
                result_p5.append(next(movable_iter))
        part5 = result_p5

    groups_by_part: dict[int, list[QuestionGroup]] = {6: [], 7: []}
    for g in sorted(groups, key=lambda x: x.order_index):
        if g.part in groups_by_part:
            groups_by_part[g.part].append(g)

    questions_by_group: dict[str, list[Question]] = {}
    for q in sorted(questions, key=lambda x: x.order_index):
        if q.group_id is not None:
            questions_by_group.setdefault(str(q.group_id), []).append(q)

    ordered_questions: list[Question] = list(part5)
    for part_num in (6, 7):
        part_groups = list(groups_by_part[part_num])
        # Optionally shuffle group order within Part 7 when exam-level shuffle is enabled
        if exam.shuffle_questions and part_num == 7:
            random.shuffle(part_groups)
        for g in part_groups:
            g_qs = list(questions_by_group.get(str(g.id), []))
            if g.shuffle_questions:
                fixed_g = [(i, q) for i, q in enumerate(g_qs) if not q.shuffle_question]
                movable_g = [q for q in g_qs if q.shuffle_question]
                random.shuffle(movable_g)
                merged: list[Question] = []
                it = iter(movable_g)
                fmap = dict(fixed_g)
                for i in range(len(g_qs)):
                    merged.append(fmap[i] if i in fmap else next(it))
                g_qs = merged
            ordered_questions.extend(g_qs)

    question_order = [str(q.id) for q in ordered_questions]

    option_order: dict[str, list[str]] = {}
    for q in questions:
        keys = ["A", "B", "C", "D"]
        if exam.shuffle_answers and q.shuffle_answers:
            random.shuffle(keys)
        option_order[str(q.id)] = keys

    return question_order, option_order
