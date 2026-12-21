"""add toeic exam models

Revision ID: a1b2c3d4e5f6
Revises: fe56fa70289e
Create Date: 2026-12-21 08:02:00.000000

"""

import sqlalchemy as sa
import sqlmodel.sql.sqltypes
from alembic import op

# revision identifiers, used by Alembic.
revision = "a1b2c3d4e5f6"
down_revision = "fe56fa70289e"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "exam",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("title", sqlmodel.sql.sqltypes.AutoString(length=255), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("duration_minutes", sa.Integer(), nullable=False, server_default="75"),
        sa.Column(
            "tag_prefix",
            sqlmodel.sql.sqltypes.AutoString(length=50),
            nullable=False,
            server_default="2386400700",
        ),
        sa.Column("shuffle_questions", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("shuffle_answers", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("is_published", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("source_filename", sqlmodel.sql.sqltypes.AutoString(length=255), nullable=True),
        sa.Column("created_by_id", sa.Uuid(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["created_by_id"], ["user.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_exam_is_published"), "exam", ["is_published"], unique=False)

    op.create_table(
        "questiongroup",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("exam_id", sa.Uuid(), nullable=False),
        sa.Column("part", sa.Integer(), nullable=False),
        sa.Column("group_code", sqlmodel.sql.sqltypes.AutoString(length=50), nullable=False),
        sa.Column("title", sqlmodel.sql.sqltypes.AutoString(length=500), nullable=False),
        sa.Column("passage_content", sa.Text(), nullable=False),
        sa.Column("passage_image_url", sqlmodel.sql.sqltypes.AutoString(length=500), nullable=True),
        sa.Column("order_index", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("shuffle_questions", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.ForeignKeyConstraint(["exam_id"], ["exam.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_questiongroup_exam_id"), "questiongroup", ["exam_id"], unique=False)

    op.create_table(
        "question",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("exam_id", sa.Uuid(), nullable=False),
        sa.Column("group_id", sa.Uuid(), nullable=True),
        sa.Column("part", sa.Integer(), nullable=False),
        sa.Column("question_number", sa.Integer(), nullable=False),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("option_a", sa.Text(), nullable=False),
        sa.Column("option_b", sa.Text(), nullable=False),
        sa.Column("option_c", sa.Text(), nullable=False),
        sa.Column("option_d", sa.Text(), nullable=False),
        sa.Column("correct_option", sqlmodel.sql.sqltypes.AutoString(length=1), nullable=False),
        sa.Column("hint", sa.Text(), nullable=True),
        sa.Column("shuffle_question", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("shuffle_answers", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("order_index", sa.Integer(), nullable=False, server_default="0"),
        sa.ForeignKeyConstraint(["exam_id"], ["exam.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["group_id"], ["questiongroup.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("exam_id", "question_number", name="uq_question_exam_number"),
    )
    op.create_index(op.f("ix_question_exam_id"), "question", ["exam_id"], unique=False)
    op.create_index(op.f("ix_question_group_id"), "question", ["group_id"], unique=False)

    op.create_table(
        "examattempt",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("exam_id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column(
            "status",
            sqlmodel.sql.sqltypes.AutoString(length=20),
            nullable=False,
            server_default="in_progress",
        ),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("submitted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("total_questions", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("correct_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("wrong_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("skipped_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("score", sa.Float(), nullable=False, server_default="0"),
        sa.Column("toeic_score", sa.Integer(), nullable=False, server_default="5"),
        sa.Column("question_order_json", sa.Text(), nullable=True),
        sa.Column("option_order_json", sa.Text(), nullable=True),
        sa.ForeignKeyConstraint(["exam_id"], ["exam.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["user.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_examattempt_exam_id"), "examattempt", ["exam_id"], unique=False)
    op.create_index(op.f("ix_examattempt_user_id"), "examattempt", ["user_id"], unique=False)

    op.create_table(
        "attemptanswer",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("attempt_id", sa.Uuid(), nullable=False),
        sa.Column("question_id", sa.Uuid(), nullable=False),
        sa.Column("selected_option", sqlmodel.sql.sqltypes.AutoString(length=1), nullable=True),
        sa.Column("is_correct", sa.Boolean(), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["attempt_id"], ["examattempt.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["question_id"], ["question.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("attempt_id", "question_id", name="uq_attemptanswer_attempt_question"),
    )
    op.create_index(op.f("ix_attemptanswer_attempt_id"), "attemptanswer", ["attempt_id"], unique=False)
    op.create_index(op.f("ix_attemptanswer_question_id"), "attemptanswer", ["question_id"], unique=False)


def downgrade() -> None:
    op.drop_index(op.f("ix_attemptanswer_question_id"), table_name="attemptanswer")
    op.drop_index(op.f("ix_attemptanswer_attempt_id"), table_name="attemptanswer")
    op.drop_table("attemptanswer")

    op.drop_index(op.f("ix_examattempt_user_id"), table_name="examattempt")
    op.drop_index(op.f("ix_examattempt_exam_id"), table_name="examattempt")
    op.drop_table("examattempt")

    op.drop_index(op.f("ix_question_group_id"), table_name="question")
    op.drop_index(op.f("ix_question_exam_id"), table_name="question")
    op.drop_table("question")

    op.drop_index(op.f("ix_questiongroup_exam_id"), table_name="questiongroup")
    op.drop_table("questiongroup")

    op.drop_index(op.f("ix_exam_is_published"), table_name="exam")
    op.drop_table("exam")
