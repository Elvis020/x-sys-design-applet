from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    HttpUrl,
    field_validator,
    model_validator,
)

from x_learning_loop.models import (
    CaptureDevice,
    CardType,
    JobStatus,
    ReviewRating,
    SourceStatus,
)


class CaptureRequest(BaseModel):
    source_url: HttpUrl | None = None
    raw_text: str | None = None
    user_note: str | None = None
    capture_device: CaptureDevice = CaptureDevice.unknown

    @model_validator(mode="after")
    def validate_payload(self) -> "CaptureRequest":
        if not self.source_url and not self.raw_text:
            raise ValueError("Either source_url or raw_text is required.")
        return self


class CaptureResponse(BaseModel):
    source_item_id: UUID
    job_id: UUID
    status: SourceStatus


class ShortcutCaptureRequest(BaseModel):
    source_url: HttpUrl | None = None
    raw_text: str | None = None
    user_note: str | None = None

    @model_validator(mode="after")
    def validate_payload(self) -> "ShortcutCaptureRequest":
        if not self.source_url and not self.raw_text:
            raise ValueError("Either source_url or raw_text is required.")
        return self


class ShortcutCaptureResponse(BaseModel):
    ok: bool = True
    source_item_id: UUID
    job_id: UUID
    message: str


class FlashcardResult(BaseModel):
    prompt: str
    answer: str
    card_type: Literal["concept", "tradeoff", "scenario"]


class LearningNoteResult(BaseModel):
    title: str
    question_type: str
    chain_explanation: list[str] = Field(min_length=1)
    short_answer: str
    flashcards: list[FlashcardResult] = Field(min_length=3, max_length=7)
    tags: list[str] = Field(min_length=2, max_length=5)
    why_it_matters: str
    confidence_score: float = Field(ge=0.0, le=1.0)
    needs_edit: bool = False

    @field_validator("chain_explanation")
    @classmethod
    def validate_chain(cls, value: list[str]) -> list[str]:
        if not 7 <= len(value) <= 12:
            raise ValueError("chain_explanation must contain 7-12 short steps.")
        return value


class NoteResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    source_item_id: UUID
    title: str
    question_type: str
    original_question: str | None = None
    chain_explanation: list[str]
    short_answer: str
    tags: list[str]
    why_it_matters: str
    confidence_score: float
    needs_edit: bool
    created_at: datetime


class JobResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    source_item_id: UUID
    provider: str
    status: JobStatus
    attempt_count: int
    error_message: str | None
    queued_at: datetime
    processed_at: datetime | None


class ProcessResponse(BaseModel):
    source_item_id: UUID
    job_id: UUID
    status: JobStatus
    source_status: SourceStatus
    note_id: UUID | None = None


class ReviewCardResponse(BaseModel):
    flashcard_id: UUID
    knowledge_note_id: UUID
    note_title: str
    prompt: str
    answer: str
    card_type: CardType
    due_at: datetime
    tags: list[str]


class ReviewTodayResponse(BaseModel):
    cards: list[ReviewCardResponse]


class ReviewSubmissionRequest(BaseModel):
    rating: ReviewRating


class ReviewSubmissionResponse(BaseModel):
    flashcard_id: UUID
    rating: ReviewRating
    next_due_at: datetime
    interval: int
    ease: float


class StreakResponse(BaseModel):
    current_streak: int
