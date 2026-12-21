import uuid
from datetime import UTC, datetime

from pydantic import EmailStr
from sqlalchemy import DateTime, Text, UniqueConstraint
from sqlmodel import Field, Relationship, SQLModel


def get_datetime_utc() -> datetime:
    return datetime.now(UTC)


# Shared properties
class UserBase(SQLModel):
    email: EmailStr = Field(unique=True, index=True, max_length=255)
    is_active: bool = True
    is_superuser: bool = False
    full_name: str | None = Field(default=None, max_length=255)


# Properties to receive via API on creation
class UserCreate(UserBase):
    password: str = Field(min_length=8, max_length=128)


class UserRegister(SQLModel):
    email: EmailStr = Field(max_length=255)
    password: str = Field(min_length=8, max_length=128)
    full_name: str | None = Field(default=None, max_length=255)


# Properties to receive via API on update, all are optional
class UserUpdate(SQLModel):
    email: EmailStr | None = Field(default=None, max_length=255)
    is_active: bool | None = None
    is_superuser: bool | None = None
    full_name: str | None = Field(default=None, max_length=255)
    password: str | None = Field(default=None, min_length=8, max_length=128)


class UserUpdateMe(SQLModel):
    full_name: str | None = Field(default=None, max_length=255)
    email: EmailStr | None = Field(default=None, max_length=255)


class UpdatePassword(SQLModel):
    current_password: str = Field(min_length=8, max_length=128)
    new_password: str = Field(min_length=8, max_length=128)


# Database model, database table inferred from class name
class User(UserBase, table=True):
    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    hashed_password: str
    created_at: datetime | None = Field(
        default_factory=get_datetime_utc,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    items: list[Item] = Relationship(back_populates="owner", cascade_delete=True)


# Properties to return via API, id is always required
class UserPublic(UserBase):
    id: uuid.UUID
    created_at: datetime | None = None


class UsersPublic(SQLModel):
    data: list[UserPublic]
    count: int


# Shared properties
class ItemBase(SQLModel):
    title: str = Field(min_length=1, max_length=255)
    description: str | None = Field(default=None, max_length=255)


# Properties to receive on item creation
class ItemCreate(ItemBase):
    pass


# Properties to receive on item update
class ItemUpdate(SQLModel):
    title: str | None = Field(default=None, min_length=1, max_length=255)
    description: str | None = Field(default=None, max_length=255)


# Database model, database table inferred from class name
class Item(ItemBase, table=True):
    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    created_at: datetime | None = Field(
        default_factory=get_datetime_utc,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    owner_id: uuid.UUID = Field(
        foreign_key="user.id", nullable=False, ondelete="CASCADE"
    )
    owner: User | None = Relationship(back_populates="items")


# Properties to return via API, id is always required
class ItemPublic(ItemBase):
    id: uuid.UUID
    owner_id: uuid.UUID
    created_at: datetime | None = None


class ItemsPublic(SQLModel):
    data: list[ItemPublic]
    count: int


# Generic message
class Message(SQLModel):
    message: str


# JSON payload containing access token
class Token(SQLModel):
    access_token: str
    token_type: str = "bearer"


# Contents of JWT token
class TokenPayload(SQLModel):
    sub: str | None = None


class NewPassword(SQLModel):
    token: str
    new_password: str = Field(min_length=8, max_length=128)


# ============================================================================
# TOEIC Reading Exam Models (Level 1: Part 5, Level 2: Part 6 & Part 7)
# ============================================================================


class ExamBase(SQLModel):
    title: str = Field(min_length=1, max_length=255)
    description: str | None = Field(default=None, sa_type=Text)
    duration_minutes: int = Field(default=75, ge=1, le=300)
    tag_prefix: str = Field(default="2386400700", min_length=1, max_length=50)
    shuffle_questions: bool = False
    shuffle_answers: bool = False


class Exam(ExamBase, table=True):
    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    is_published: bool = Field(default=False, index=True)
    published_at: datetime | None = Field(
        default=None,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    source_filename: str | None = Field(default=None, max_length=255)
    created_by_id: uuid.UUID | None = Field(
        default=None, foreign_key="user.id", nullable=True, ondelete="SET NULL"
    )
    created_at: datetime = Field(
        default_factory=get_datetime_utc,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    updated_at: datetime = Field(
        default_factory=get_datetime_utc,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    groups: list["QuestionGroup"] = Relationship(
        back_populates="exam", cascade_delete=True
    )
    questions: list["Question"] = Relationship(
        back_populates="exam", cascade_delete=True
    )
    attempts: list["ExamAttempt"] = Relationship(
        back_populates="exam", cascade_delete=True
    )


class QuestionGroup(SQLModel, table=True):
    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    exam_id: uuid.UUID = Field(
        foreign_key="exam.id", nullable=False, ondelete="CASCADE", index=True
    )
    part: int = Field(ge=6, le=7)
    group_code: str = Field(max_length=50)
    title: str = Field(max_length=500)
    passage_content: str = Field(sa_type=Text)
    passage_image_url: str | None = Field(default=None, max_length=500)
    order_index: int = Field(default=0)
    shuffle_questions: bool = False

    exam: Exam | None = Relationship(back_populates="groups")
    questions: list["Question"] = Relationship(
        back_populates="group", cascade_delete=True
    )


class Question(SQLModel, table=True):
    __table_args__ = (
        UniqueConstraint("exam_id", "question_number", name="uq_question_exam_number"),
    )

    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    exam_id: uuid.UUID = Field(
        foreign_key="exam.id", nullable=False, ondelete="CASCADE", index=True
    )
    group_id: uuid.UUID | None = Field(
        default=None,
        foreign_key="questiongroup.id",
        nullable=True,
        ondelete="CASCADE",
        index=True,
    )
    part: int = Field(ge=5, le=7)
    question_number: int = Field(ge=1)
    content: str = Field(sa_type=Text)
    option_a: str = Field(sa_type=Text)
    option_b: str = Field(sa_type=Text)
    option_c: str = Field(sa_type=Text)
    option_d: str = Field(sa_type=Text)
    correct_option: str = Field(max_length=1)  # A, B, C, or D
    hint: str | None = Field(default=None, sa_type=Text)
    shuffle_question: bool = True
    shuffle_answers: bool = True
    order_index: int = Field(default=0)

    exam: Exam | None = Relationship(back_populates="questions")
    group: QuestionGroup | None = Relationship(back_populates="questions")


class ExamAttempt(SQLModel, table=True):
    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    exam_id: uuid.UUID = Field(
        foreign_key="exam.id", nullable=False, ondelete="CASCADE", index=True
    )
    user_id: uuid.UUID = Field(
        foreign_key="user.id", nullable=False, ondelete="CASCADE", index=True
    )
    status: str = Field(default="in_progress", max_length=20)
    started_at: datetime = Field(
        default_factory=get_datetime_utc,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    expires_at: datetime = Field(
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    submitted_at: datetime | None = Field(
        default=None,
        sa_type=DateTime(timezone=True),  # type: ignore
    )
    total_questions: int = Field(default=0)
    correct_count: int = Field(default=0)
    wrong_count: int = Field(default=0)
    skipped_count: int = Field(default=0)
    score: float = Field(default=0.0)
    toeic_score: int = Field(default=5)
    question_order_json: str | None = Field(default=None, sa_type=Text)
    option_order_json: str | None = Field(default=None, sa_type=Text)

    exam: Exam | None = Relationship(back_populates="attempts")
    answers: list["AttemptAnswer"] = Relationship(
        back_populates="attempt", cascade_delete=True
    )


class AttemptAnswer(SQLModel, table=True):
    __table_args__ = (
        UniqueConstraint(
            "attempt_id", "question_id", name="uq_attemptanswer_attempt_question"
        ),
    )

    id: uuid.UUID = Field(default_factory=uuid.uuid4, primary_key=True)
    attempt_id: uuid.UUID = Field(
        foreign_key="examattempt.id", nullable=False, ondelete="CASCADE", index=True
    )
    question_id: uuid.UUID = Field(
        foreign_key="question.id", nullable=False, ondelete="CASCADE", index=True
    )
    selected_option: str | None = Field(default=None, max_length=1)
    is_correct: bool | None = Field(default=None)
    updated_at: datetime = Field(
        default_factory=get_datetime_utc,
        sa_type=DateTime(timezone=True),  # type: ignore
    )

    attempt: ExamAttempt | None = Relationship(back_populates="answers")


# ============================================================================
# TOEIC API Schemas
# ============================================================================


class ExamUpdate(SQLModel):
    title: str | None = Field(default=None, min_length=1, max_length=255)
    description: str | None = None
    duration_minutes: int | None = Field(default=None, ge=1, le=300)
    shuffle_questions: bool | None = None
    shuffle_answers: bool | None = None


class ExamPublishUpdate(SQLModel):
    is_published: bool


class QuestionGroupUpdate(SQLModel):
    title: str | None = Field(default=None, min_length=1, max_length=500)
    passage_content: str | None = Field(default=None, min_length=1)
    passage_image_url: str | None = None
    shuffle_questions: bool | None = None


class QuestionUpdate(SQLModel):
    content: str | None = Field(default=None, min_length=1)
    option_a: str | None = Field(default=None, min_length=1)
    option_b: str | None = Field(default=None, min_length=1)
    option_c: str | None = Field(default=None, min_length=1)
    option_d: str | None = Field(default=None, min_length=1)
    correct_option: str | None = Field(default=None, pattern="^[ABCD]$")
    hint: str | None = None
    shuffle_question: bool | None = None
    shuffle_answers: bool | None = None


class QuestionPublicAdmin(SQLModel):
    id: uuid.UUID
    exam_id: uuid.UUID
    group_id: uuid.UUID | None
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


class QuestionGroupPublic(SQLModel):
    id: uuid.UUID
    exam_id: uuid.UUID
    part: int
    group_code: str
    title: str
    passage_content: str
    passage_image_url: str | None
    order_index: int
    shuffle_questions: bool


class ExamSummaryPublic(ExamBase):
    id: uuid.UUID
    is_published: bool
    published_at: datetime | None
    source_filename: str | None
    question_count: int
    group_count: int
    part5_count: int
    part6_count: int
    part7_count: int
    attempt_count: int
    created_at: datetime
    updated_at: datetime


class ExamsSummaryPublic(SQLModel):
    data: list[ExamSummaryPublic]
    count: int


class ExamDetailAdminPublic(ExamSummaryPublic):
    groups: list[QuestionGroupPublic]
    questions: list[QuestionPublicAdmin]


class ImportValidationErrorDetail(SQLModel):
    line: int | None = None
    tag: str | None = None
    message: str


class ExamImportResultPublic(SQLModel):
    exam: ExamSummaryPublic
    imported_questions: int
    imported_groups: int
    message: str


# Student Exam-Taking Schemas
class StudentOptionPublic(SQLModel):
    key: str  # Original canonical key: 'A', 'B', 'C', 'D'
    label: str  # Displayed label (A, B, C, D) in shuffled order
    text: str


class StudentQuestionPublic(SQLModel):
    id: uuid.UUID
    group_id: uuid.UUID | None
    part: int
    question_number: int
    display_index: int
    content: str
    options: list[StudentOptionPublic]
    selected_option: str | None = None


class AttemptSessionPublic(SQLModel):
    id: uuid.UUID
    exam_id: uuid.UUID
    exam_title: str
    duration_minutes: int
    status: str
    started_at: datetime
    expires_at: datetime
    remaining_seconds: int
    submitted_at: datetime | None
    total_questions: int
    groups: list[QuestionGroupPublic]
    questions: list[StudentQuestionPublic]


class SaveAnswerRequest(SQLModel):
    question_id: uuid.UUID
    selected_option: str | None = Field(default=None, pattern="^[ABCD]$")


class SaveAnswerResponse(SQLModel):
    question_id: uuid.UUID
    selected_option: str | None
    answered_count: int
    unanswered_count: int
    saved_at: datetime


class SubmitAttemptResponse(SQLModel):
    id: uuid.UUID
    exam_id: uuid.UUID
    exam_title: str
    status: str
    started_at: datetime
    submitted_at: datetime
    total_questions: int
    correct_count: int
    wrong_count: int
    skipped_count: int
    score: float
    toeic_score: int


class ReviewQuestionPublic(SQLModel):
    id: uuid.UUID
    group_id: uuid.UUID | None
    part: int
    question_number: int
    display_index: int
    content: str
    option_a: str
    option_b: str
    option_c: str
    option_d: str
    correct_option: str
    selected_option: str | None
    is_correct: bool | None
    hint: str | None


class AttemptResultDetailPublic(SubmitAttemptResponse):
    part_stats: dict[str, dict[str, int]]
    groups: list[QuestionGroupPublic]
    questions: list[ReviewQuestionPublic]


class AttemptHistoryItemPublic(SQLModel):
    id: uuid.UUID
    exam_id: uuid.UUID
    exam_title: str
    status: str
    started_at: datetime
    submitted_at: datetime | None
    total_questions: int
    correct_count: int
    wrong_count: int
    skipped_count: int
    score: float
    toeic_score: int


class AttemptHistoryPublic(SQLModel):
    data: list[AttemptHistoryItemPublic]
    count: int


# Lecturer Analytics Schemas
class TopWrongQuestionPublic(SQLModel):
    question_id: uuid.UUID
    question_number: int
    part: int
    content: str
    correct_option: str
    wrong_count: int
    answered_count: int
    wrong_rate: float


class RecentAttemptStatPublic(SQLModel):
    attempt_id: uuid.UUID
    student_email: str
    student_name: str | None
    status: str
    correct_count: int
    wrong_count: int
    skipped_count: int
    score: float
    toeic_score: int
    submitted_at: datetime | None


class ExamAnalyticsPublic(SQLModel):
    exam_id: uuid.UUID
    exam_title: str
    is_published: bool
    question_count: int
    total_attempts: int
    completed_attempts: int
    in_progress_attempts: int
    average_score: float
    average_toeic_score: float
    highest_score: float
    lowest_score: float
    part_accuracy: dict[str, float]
    top_wrong_questions: list[TopWrongQuestionPublic]
    recent_attempts: list[RecentAttemptStatPublic]
