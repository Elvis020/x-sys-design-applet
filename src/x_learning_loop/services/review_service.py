from datetime import UTC, datetime, timedelta
from collections import defaultdict

from sqlalchemy import select, func
from sqlalchemy.orm import Session

from x_learning_loop.models import Flashcard, KnowledgeNote, ReviewEvent, ReviewRating
from x_learning_loop.schemas import (
    ReviewCardResponse,
    ReviewSubmissionResponse,
    StreakResponse,
)

REVIEW_DAY_OFFSETS = {
    ReviewRating.again: 1,
    ReviewRating.hard: 3,
    ReviewRating.good: 7,
    ReviewRating.easy: 14,
}

REVIEW_EASE_UPDATES = {
    ReviewRating.again: 2.0,
    ReviewRating.hard: 2.3,
    ReviewRating.good: 2.5,
    ReviewRating.easy: 2.8,
}

# Weekly recap lanes:
# Wednesday -> Monday notes
# Friday -> Tuesday + Wednesday notes
# Sunday -> Monday..Saturday notes
WEEKLY_RECAP_MAP = {
    2: {0},  # Wednesday
    4: {1, 2},  # Friday
    6: {0, 1, 2, 3, 4, 5},  # Sunday
}


class ReviewService:
    def __init__(self, session: Session) -> None:
        self._session = session

    def get_today_cards(self) -> list[ReviewCardResponse]:
        now = datetime.now(UTC)
        stmt = (
            select(Flashcard, KnowledgeNote)
            .join(KnowledgeNote, Flashcard.knowledge_note_id == KnowledgeNote.id)
            .where(Flashcard.due_at <= now)
            .order_by(Flashcard.due_at.asc())
        )
        cards: list[ReviewCardResponse] = []
        seen_flashcard_ids: set[str] = set()
        for flashcard, note in self._session.execute(stmt).all():
            seen_flashcard_ids.add(str(flashcard.id))
            cards.append(
                ReviewCardResponse(
                    flashcard_id=flashcard.id,
                    knowledge_note_id=note.id,
                    note_title=note.title,
                    prompt=flashcard.prompt,
                    answer=flashcard.answer,
                    card_type=flashcard.card_type,
                    due_at=flashcard.due_at,
                    tags=note.tags,
                )
            )

        cards.extend(
            self._weekly_recap_cards(now=now, seen_flashcard_ids=seen_flashcard_ids)
        )
        return cards

    def submit_review(
        self, flashcard_id: str, rating: ReviewRating
    ) -> ReviewSubmissionResponse:
        flashcard = self._session.get(Flashcard, flashcard_id)
        if flashcard is None:
            raise ValueError("Flashcard not found.")

        offset = REVIEW_DAY_OFFSETS[rating]
        flashcard.interval = offset
        flashcard.ease = REVIEW_EASE_UPDATES[rating]
        flashcard.due_at = datetime.now(UTC) + timedelta(days=offset)

        self._session.add(ReviewEvent(flashcard_id=flashcard.id, rating=rating))
        self._session.flush()

        return ReviewSubmissionResponse(
            flashcard_id=flashcard.id,
            rating=rating,
            next_due_at=flashcard.due_at,
            interval=flashcard.interval,
            ease=flashcard.ease,
        )

    def _weekly_recap_cards(
        self, now: datetime, seen_flashcard_ids: set[str]
    ) -> list[ReviewCardResponse]:
        target_weekdays = WEEKLY_RECAP_MAP.get(now.weekday())
        if not target_weekdays:
            return []

        window_start = now - timedelta(days=7)
        stmt = (
            select(Flashcard, KnowledgeNote)
            .join(KnowledgeNote, Flashcard.knowledge_note_id == KnowledgeNote.id)
            .where(KnowledgeNote.created_at >= window_start)
            .order_by(KnowledgeNote.created_at.desc(), Flashcard.created_at.asc())
        )

        # Keep recap concise: one flashcard per note.
        note_seen: set[str] = set()
        recap_cards: list[ReviewCardResponse] = []
        for flashcard, note in self._session.execute(stmt).all():
            flashcard_id = str(flashcard.id)
            note_id = str(note.id)
            if flashcard_id in seen_flashcard_ids or note_id in note_seen:
                continue
            if note.created_at.weekday() not in target_weekdays:
                continue

            note_seen.add(note_id)
            recap_cards.append(
                ReviewCardResponse(
                    flashcard_id=flashcard.id,
                    knowledge_note_id=note.id,
                    note_title=note.title,
                    prompt=flashcard.prompt,
                    answer=flashcard.answer,
                    card_type=flashcard.card_type,
                    due_at=flashcard.due_at,
                    tags=note.tags,
                )
            )

        return recap_cards

    def get_streak(self) -> StreakResponse:
        now = datetime.now(UTC)
        today = now.date()

        stmt = (
            select(func.date(ReviewEvent.reviewed_at).label("review_date"))
            .distinct()
            .order_by(func.date(ReviewEvent.reviewed_at).desc())
        )

        review_dates = [row[0] for row in self._session.execute(stmt).fetchall()]
        if not review_dates:
            return StreakResponse(current_streak=0)

        streak = 0
        check_date = today

        for review_date in review_dates:
            if isinstance(review_date, datetime):
                review_date = review_date.date()

            if review_date == check_date:
                streak += 1
                check_date -= timedelta(days=1)
            elif review_date == check_date + timedelta(days=1):
                continue
            else:
                break

        return StreakResponse(current_streak=streak)
