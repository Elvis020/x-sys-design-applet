from __future__ import annotations

from x_learning_loop.models import CaptureDevice, Flashcard, JobStatus, SourceStatus

from tests.conftest import FakeAIProvider, valid_ai_result
from tests.helpers import LearningLoopHarness


def test_capture_to_process_flow_creates_note_cards_and_marks_processed(session, settings) -> None:
    provider = FakeAIProvider(valid_ai_result())
    harness = LearningLoopHarness(session, settings, provider=provider)

    source_item, job = harness.capture(
        source_url="https://x.com/example/status/123",
        raw_text="How do you invalidate a JWT token?",
        user_note="Interview prep",
        capture_device=CaptureDevice.mac,
    )

    processed_job, processed_source, note = harness.process(job.id)

    assert source_item.id == processed_source.id
    assert processed_job.status == JobStatus.completed
    assert processed_source.status == SourceStatus.processed
    assert note is not None
    assert note.title == "How to invalidate a JWT"
    assert len(note.chain_explanation) == 8
    assert len(note.tags) == 3
    assert len(note.flashcards) == 3
    assert session.query(Flashcard).count() == 3
    assert provider.calls[0]["source_text"] == "How do you invalidate a JWT token?"
    assert provider.calls[0]["source_url"] == "https://x.com/example/status/123"
