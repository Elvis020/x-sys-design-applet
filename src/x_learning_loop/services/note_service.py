from datetime import UTC, datetime, timedelta

from sqlalchemy.orm import Session

from x_learning_loop.models import Flashcard, KnowledgeNote, SourceItem, SourceStatus
from x_learning_loop.schemas import LearningNoteResult


class NoteService:
    def __init__(self, session: Session, confidence_threshold: float) -> None:
        self._session = session
        self._confidence_threshold = confidence_threshold

    def persist_note(self, source_item: SourceItem, result: LearningNoteResult) -> KnowledgeNote:
        needs_edit = result.needs_edit or result.confidence_score < self._confidence_threshold

        note = KnowledgeNote(
            source_item_id=source_item.id,
            title=result.title,
            question_type=result.question_type,
            chain_explanation=result.chain_explanation,
            short_answer=result.short_answer,
            tags=result.tags,
            why_it_matters=result.why_it_matters,
            confidence_score=result.confidence_score,
            needs_edit=needs_edit,
        )
        self._session.add(note)
        self._session.flush()

        now = datetime.now(UTC)
        for idx, flashcard in enumerate(result.flashcards):
            self._session.add(
                Flashcard(
                    knowledge_note_id=note.id,
                    prompt=flashcard.prompt,
                    answer=flashcard.answer,
                    card_type=flashcard.card_type,
                    due_at=now + timedelta(minutes=self._same_day_offset_minutes(idx)),
                    interval=0,
                    ease=2.5,
                )
            )

        source_item.status = SourceStatus.needs_edit if needs_edit else SourceStatus.processed
        self._session.flush()
        return note

    @staticmethod
    def _same_day_offset_minutes(index: int) -> int:
        # Lightweight same-day resurfacing cadence: now, +30m, +3h, +6h, +10h, then +2h steps.
        preset = [0, 30, 180, 360, 600]
        if index < len(preset):
            return preset[index]
        return preset[-1] + ((index - len(preset) + 1) * 120)
