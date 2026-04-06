from __future__ import annotations

from x_learning_loop.models import SourceStatus

from tests.conftest import FakeAIProvider, valid_ai_result
from tests.helpers import LearningLoopHarness


def test_low_confidence_results_are_marked_needs_edit(session, settings) -> None:
    provider = FakeAIProvider(valid_ai_result(confidence_score=0.41, needs_edit=False))
    harness = LearningLoopHarness(session, settings, provider=provider)

    _, job = harness.capture(
        source_url="https://x.com/example/status/456",
        raw_text="Should UI or backend reject oversized uploads?",
    )

    _, source_item, note = harness.process(job.id)

    assert note is not None
    assert note.needs_edit is True
    assert source_item.status == SourceStatus.needs_edit
