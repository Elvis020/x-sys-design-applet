from __future__ import annotations

from datetime import UTC, datetime
from enum import Enum
from uuid import UUID, uuid4

from sqlalchemy import JSON, Boolean, DateTime, Enum as SqlEnum, Float, ForeignKey, Integer, String, Text, Uuid
from sqlalchemy.orm import Mapped, mapped_column, relationship

from x_learning_loop.db import Base


def new_id() -> UUID:
    return uuid4()


class SourceStatus(str, Enum):
    captured = "captured"
    processing = "processing"
    processed = "processed"
    needs_edit = "needs_edit"
    failed = "failed"


class CaptureDevice(str, Enum):
    mac = "mac"
    iphone = "iphone"
    shortcut = "shortcut"
    browser = "browser"
    unknown = "unknown"


class JobStatus(str, Enum):
    queued = "queued"
    running = "running"
    completed = "completed"
    failed = "failed"


class ReviewRating(str, Enum):
    again = "again"
    hard = "hard"
    good = "good"
    easy = "easy"


class CardType(str, Enum):
    concept = "concept"
    tradeoff = "tradeoff"
    scenario = "scenario"


class SourceItem(Base):
    __tablename__ = "source_items"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=new_id)
    source_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    raw_text: Mapped[str | None] = mapped_column(Text, nullable=True)
    user_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    capture_device: Mapped[CaptureDevice] = mapped_column(SqlEnum(CaptureDevice), default=CaptureDevice.unknown)
    status: Mapped[SourceStatus] = mapped_column(SqlEnum(SourceStatus), default=SourceStatus.captured)
    captured_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))

    knowledge_note: Mapped["KnowledgeNote | None"] = relationship(back_populates="source_item", uselist=False)
    jobs: Mapped[list["ProcessingJob"]] = relationship(back_populates="source_item")


class ProcessingJob(Base):
    __tablename__ = "processing_jobs"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=new_id)
    source_item_id: Mapped[UUID] = mapped_column(ForeignKey("source_items.id"), index=True)
    provider: Mapped[str] = mapped_column(String(32))
    status: Mapped[JobStatus] = mapped_column(SqlEnum(JobStatus), default=JobStatus.queued)
    attempt_count: Mapped[int] = mapped_column(Integer, default=0)
    error_message: Mapped[str | None] = mapped_column(Text, nullable=True)
    queued_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    processed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    source_item: Mapped[SourceItem] = relationship(back_populates="jobs")


class KnowledgeNote(Base):
    __tablename__ = "knowledge_notes"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=new_id)
    source_item_id: Mapped[UUID] = mapped_column(ForeignKey("source_items.id"), unique=True, index=True)
    title: Mapped[str] = mapped_column(String(255))
    question_type: Mapped[str] = mapped_column(String(64))
    chain_explanation: Mapped[list[str]] = mapped_column(JSON)
    short_answer: Mapped[str] = mapped_column(Text)
    tags: Mapped[list[str]] = mapped_column(JSON)
    why_it_matters: Mapped[str] = mapped_column(Text)
    confidence_score: Mapped[float] = mapped_column(Float)
    needs_edit: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))

    source_item: Mapped[SourceItem] = relationship(back_populates="knowledge_note")
    flashcards: Mapped[list["Flashcard"]] = relationship(back_populates="knowledge_note", cascade="all, delete-orphan")

    @property
    def original_question(self) -> str | None:
        source = self.source_item.raw_text if self.source_item and self.source_item.raw_text else None
        if not source:
            return None
        return " ".join(source.split())


class Flashcard(Base):
    __tablename__ = "flashcards"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=new_id)
    knowledge_note_id: Mapped[UUID] = mapped_column(ForeignKey("knowledge_notes.id"), index=True)
    prompt: Mapped[str] = mapped_column(Text)
    answer: Mapped[str] = mapped_column(Text)
    card_type: Mapped[CardType] = mapped_column(SqlEnum(CardType))
    due_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    interval: Mapped[int] = mapped_column(Integer, default=0)
    ease: Mapped[float] = mapped_column(Float, default=2.5)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))

    knowledge_note: Mapped[KnowledgeNote] = relationship(back_populates="flashcards")
    review_events: Mapped[list["ReviewEvent"]] = relationship(back_populates="flashcard", cascade="all, delete-orphan")


class ReviewEvent(Base):
    __tablename__ = "review_events"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=new_id)
    flashcard_id: Mapped[UUID] = mapped_column(ForeignKey("flashcards.id"), index=True)
    reviewed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(UTC))
    rating: Mapped[ReviewRating] = mapped_column(SqlEnum(ReviewRating))

    flashcard: Mapped[Flashcard] = relationship(back_populates="review_events")
