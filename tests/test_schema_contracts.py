from __future__ import annotations

import pytest
from pydantic import ValidationError

from x_learning_loop.schemas import CaptureRequest, LearningNoteResult


def test_capture_request_requires_source_url_or_raw_text() -> None:
    with pytest.raises(ValidationError):
        CaptureRequest()


def test_learning_note_result_requires_chain_and_flashcards() -> None:
    with pytest.raises(ValidationError):
        LearningNoteResult(
            title="Example",
            question_type="auth",
            chain_explanation=["too short"],
            short_answer="answer",
            flashcards=[],
            tags=["auth", "jwt"],
            why_it_matters="why",
            confidence_score=0.8,
        )
