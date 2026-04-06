from __future__ import annotations

from datetime import UTC, datetime, timedelta

from sqlalchemy.orm import Session

from x_learning_loop.models import (
    CaptureDevice,
    CardType,
    Flashcard,
    JobStatus,
    KnowledgeNote,
    ProcessingJob,
    ReviewEvent,
    ReviewRating,
    SourceItem,
    SourceStatus,
)
from x_learning_loop.schemas import LearningNoteResult

from tests.conftest import FakeAIProvider, ProviderRegistry, valid_ai_result


class LearningLoopHarness:
    def __init__(self, session: Session, settings, provider: FakeAIProvider | None = None) -> None:
        self.session = session
        self.settings = settings
        self.provider_registry = ProviderRegistry(settings, injected_provider=provider)

    def capture(
        self,
        *,
        source_url: str | None = None,
        raw_text: str | None = None,
        user_note: str | None = None,
        capture_device: CaptureDevice = CaptureDevice.unknown,
    ) -> tuple[SourceItem, ProcessingJob]:
        source_item = SourceItem(
            source_url=source_url,
            raw_text=raw_text,
            user_note=user_note,
            capture_device=capture_device,
            status=SourceStatus.captured,
        )
        self.session.add(source_item)
        self.session.flush()

        job = ProcessingJob(
            source_item_id=source_item.id,
            provider=self.provider_registry.resolve().name,
            status=JobStatus.queued,
        )
        self.session.add(job)
        self.session.commit()
        return source_item, job

    def process(self, job_id: str) -> tuple[ProcessingJob, SourceItem, KnowledgeNote | None]:
        job = self.session.get(ProcessingJob, job_id)
        if job is None:
            raise LookupError("processing job not found")

        source_item = self.session.get(SourceItem, job.source_item_id)
        if source_item is None:
            raise LookupError("source item not found")

        job.status = JobStatus.running
        job.attempt_count += 1
        source_item.status = SourceStatus.processing
        self.session.flush()

        provider = self.provider_registry.resolve()
        raw_text = source_item.raw_text or source_item.source_url or ""
        result = provider.generate_learning_note(raw_text, source_item.source_url, source_item.user_note)
        note_result = LearningNoteResult.model_validate(result.__dict__)

        note = KnowledgeNote(
            source_item_id=source_item.id,
            title=note_result.title,
            question_type=note_result.question_type,
            chain_explanation=note_result.chain_explanation,
            short_answer=note_result.short_answer,
            tags=note_result.tags,
            why_it_matters=note_result.why_it_matters,
            confidence_score=note_result.confidence_score,
            needs_edit=note_result.needs_edit or note_result.confidence_score < self.settings.processing_confidence_threshold,
        )
        self.session.add(note)
        self.session.flush()

        for flashcard in note_result.flashcards:
            self.session.add(
                Flashcard(
                    knowledge_note_id=note.id,
                    prompt=flashcard.prompt,
                    answer=flashcard.answer,
                    card_type=CardType(flashcard.card_type),
                    due_at=datetime.now(tz=UTC),
                    interval=0,
                    ease=2.5,
                )
            )

        job.status = JobStatus.completed
        source_item.status = SourceStatus.needs_edit if note.needs_edit else SourceStatus.processed
        job.processed_at = datetime.now(tz=UTC)
        self.session.commit()
        return job, source_item, note

    def fail_processing(self, job_id: str, error_message: str, *, max_attempts: int = 3) -> ProcessingJob:
        job = self.session.get(ProcessingJob, job_id)
        if job is None:
            raise LookupError("processing job not found")

        job.attempt_count += 1
        job.error_message = error_message
        if job.attempt_count >= max_attempts:
            job.status = JobStatus.failed
            source = self.session.get(SourceItem, job.source_item_id)
            if source is not None:
                source.status = SourceStatus.failed
        else:
            job.status = JobStatus.queued
        self.session.commit()
        return job

    def review(self, flashcard_id: str, rating: ReviewRating) -> ReviewEvent:
        flashcard = self.session.get(Flashcard, flashcard_id)
        if flashcard is None:
            raise LookupError("flashcard not found")

        flashcard.interval, flashcard.ease, next_due_at = schedule_next_due(flashcard.interval, flashcard.ease, rating)
        flashcard.due_at = next_due_at
        event = ReviewEvent(flashcard_id=flashcard.id, reviewed_at=datetime.now(tz=UTC), rating=rating)
        self.session.add(event)
        self.session.commit()
        return event


def schedule_next_due(interval: int, ease: float, rating: ReviewRating) -> tuple[int, float, datetime]:
    now = datetime.now(tz=UTC)
    if rating == ReviewRating.again:
        next_interval = 1
        next_ease = max(1.3, ease - 0.2)
    elif rating == ReviewRating.hard:
        next_interval = 3
        next_ease = max(1.3, ease - 0.15)
    elif rating == ReviewRating.good:
        next_interval = 7 if interval == 0 else max(7, interval * 2)
        next_ease = ease
    else:
        next_interval = 14 if interval == 0 else max(14, int(interval * 3))
        next_ease = min(3.0, ease + 0.1)
    return next_interval, next_ease, now + timedelta(days=next_interval)


def make_valid_result(**overrides):
    payload = valid_ai_result(**overrides)
    return LearningNoteResult.model_validate(payload.__dict__)
