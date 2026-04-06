from __future__ import annotations

from datetime import UTC, datetime

from x_learning_loop.models import Flashcard, JobStatus, ProcessingJob, ReviewEvent, ReviewRating, SourceStatus, SourceItem

from tests.conftest import FakeAIProvider, valid_ai_result
from tests.helpers import LearningLoopHarness, schedule_next_due


def test_processing_job_retries_then_fails(session, settings) -> None:
    provider = FakeAIProvider(valid_ai_result())
    harness = LearningLoopHarness(session, settings, provider=provider)

    source_item, job = harness.capture(
        source_url="https://x.com/example/status/789",
        raw_text="What is the right reply to a 500 on oversized uploads?",
    )

    assert harness.fail_processing(job.id, "temporary provider failure", max_attempts=3).status == JobStatus.queued
    assert harness.fail_processing(job.id, "temporary provider failure", max_attempts=3).status == JobStatus.queued
    assert harness.fail_processing(job.id, "temporary provider failure", max_attempts=3).status == JobStatus.failed

    persisted_job = session.get(ProcessingJob, job.id)
    persisted_source = session.get(SourceItem, source_item.id)

    assert persisted_job is not None
    assert persisted_job.status == JobStatus.failed
    assert persisted_job.attempt_count == 3
    assert persisted_source is not None
    assert persisted_source.status == SourceStatus.failed


def test_review_schedule_uses_rating_offsets() -> None:
    again_interval, again_ease, again_due = schedule_next_due(0, 2.5, ReviewRating.again)
    hard_interval, hard_ease, hard_due = schedule_next_due(0, 2.5, ReviewRating.hard)
    good_interval, good_ease, good_due = schedule_next_due(0, 2.5, ReviewRating.good)
    easy_interval, easy_ease, easy_due = schedule_next_due(0, 2.5, ReviewRating.easy)

    assert again_interval == 1
    assert hard_interval == 3
    assert good_interval == 7
    assert easy_interval == 14
    assert again_ease < 2.5
    assert hard_ease < 2.5
    assert good_ease == 2.5
    assert easy_ease > 2.5
    assert again_due > datetime.now(tz=UTC)
    assert hard_due > again_due
    assert good_due > hard_due
    assert easy_due > good_due


def test_review_submission_persists_event_and_updates_due_date(session, settings) -> None:
    provider = FakeAIProvider(valid_ai_result())
    harness = LearningLoopHarness(session, settings, provider=provider)

    _, job = harness.capture(
        source_url="https://x.com/example/status/999",
        raw_text="How do you invalidate a JWT token?",
    )
    harness.process(job.id)

    flashcard = session.query(Flashcard).first()
    assert flashcard is not None

    before = flashcard.due_at
    event = harness.review(flashcard.id, ReviewRating.good)

    refreshed = session.get(Flashcard, flashcard.id)
    assert event.rating == ReviewRating.good
    assert session.query(ReviewEvent).count() == 1
    assert refreshed is not None
    assert refreshed.due_at > before
