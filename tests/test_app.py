from pathlib import Path

from fastapi.testclient import TestClient

from x_learning_loop.config import Settings
from x_learning_loop.main import create_app
from x_learning_loop.models import ReviewRating
from x_learning_loop.providers.base import AIProvider
from x_learning_loop.schemas import LearningNoteResult


class FakeProvider(AIProvider):
    def __init__(self, name: str = "fake", confidence: float = 0.92, needs_edit: bool = False) -> None:
        self.name = name
        self._confidence = confidence
        self._needs_edit = needs_edit

    async def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> LearningNoteResult:
        return LearningNoteResult(
            title="JWT Invalidation",
            question_type="auth",
            chain_explanation=[
                "JWT is stateless",
                "Server does not track each token by default",
                "You cannot directly delete a signed token",
                "Token stays valid until expiry",
                "Immediate invalidation needs extra state",
                "Short TTL reduces exposure",
                "Refresh token rotation narrows risk",
                "A denylist can revoke known tokens",
            ],
            short_answer="Use short-lived access tokens plus refresh rotation or a denylist for immediate revocation.",
            flashcards=[
                {
                    "prompt": "Why can JWT invalidation be difficult?",
                    "answer": "Because stateless JWTs are not tracked server-side by default.",
                    "card_type": "concept",
                },
                {
                    "prompt": "What HTTP-side tactic reduces JWT invalidation risk?",
                    "answer": "Use short-lived access tokens.",
                    "card_type": "tradeoff",
                },
                {
                    "prompt": "When do you need a denylist for JWTs?",
                    "answer": "When you need immediate revocation before token expiry.",
                    "card_type": "scenario",
                },
            ],
            tags=["auth", "jwt"],
            why_it_matters="Interviewers want to see that you understand statelessness versus revocation needs.",
            confidence_score=self._confidence,
            needs_edit=self._needs_edit,
        )


class FailingProvider(AIProvider):
    name = "failing"

    async def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> LearningNoteResult:
        raise RuntimeError("provider exploded")


def build_client(
    tmp_path: Path,
    provider: AIProvider,
    threshold: float = 0.65,
    max_attempts: int = 3,
) -> TestClient:
    settings = Settings(
        app_env="test",
        database_url=f"sqlite:///{tmp_path / 'test.db'}",
        ai_provider="gemini",
        processing_confidence_threshold=threshold,
        processing_max_attempts=max_attempts,
    )
    app = create_app(settings=settings, provider=provider)
    return TestClient(app)


def test_capture_processes_and_creates_review_cards(tmp_path: Path) -> None:
    client = build_client(tmp_path, FakeProvider())

    response = client.post(
        "/capture",
        json={
            "raw_text": "How do you invalidate a JWT?",
            "capture_device": "mac",
        },
    )
    assert response.status_code == 200
    payload = response.json()

    job = client.get(f"/jobs/{payload['job_id']}")
    assert job.status_code == 200
    assert job.json()["status"] == "completed"
    assert job.json()["provider"] == "fake"

    notes = client.get("/notes")
    assert notes.status_code == 200
    note = notes.json()[0]
    assert note["title"] == "JWT Invalidation"
    assert note["needs_edit"] is False

    source_note = client.get(f"/notes/source/{payload['source_item_id']}")
    assert source_note.status_code == 200
    assert source_note.json()["source_item_id"] == payload["source_item_id"]

    review = client.get("/review/today")
    assert review.status_code == 200
    assert len(review.json()["cards"]) >= 1


def test_low_confidence_marks_note_for_editing(tmp_path: Path) -> None:
    client = build_client(tmp_path, FakeProvider(confidence=0.4))

    response = client.post(
        "/capture",
        json={
            "raw_text": "Your team needs to build a search feature for 50M records.",
            "capture_device": "mac",
        },
    )
    assert response.status_code == 200

    notes = client.get("/notes")
    note = notes.json()[0]
    assert note["needs_edit"] is True


def test_provider_failure_marks_job_failed_and_preserves_source_item(tmp_path: Path) -> None:
    client = build_client(tmp_path, FailingProvider(), max_attempts=1)

    response = client.post(
        "/capture",
        json={
            "raw_text": "User sends 50MB file. Limit is 5MB. API throws 500. What's your reply?",
            "capture_device": "shortcut",
        },
    )
    assert response.status_code == 200
    payload = response.json()

    job = client.get(f"/jobs/{payload['job_id']}")
    assert job.status_code == 200
    assert job.json()["status"] == "failed"
    assert "provider exploded" in job.json()["error_message"]

    notes = client.get("/notes")
    assert notes.status_code == 200
    assert notes.json() == []


def test_review_submission_uses_expected_day_offsets(tmp_path: Path) -> None:
    client = build_client(tmp_path, FakeProvider())

    capture = client.post(
        "/capture",
        json={
            "raw_text": "How do you invalidate a JWT?",
            "capture_device": "browser",
        },
    )
    assert capture.status_code == 200

    cards = client.get("/review/today").json()["cards"]
    card_id = cards[0]["flashcard_id"]

    expected = {
        ReviewRating.again.value: 1,
        ReviewRating.hard.value: 3,
        ReviewRating.good.value: 7,
        ReviewRating.easy.value: 14,
    }

    for rating, interval in expected.items():
        response = client.post(f"/review/{card_id}", json={"rating": rating})
        assert response.status_code == 200
        assert response.json()["interval"] == interval


def test_custom_provider_is_swappable_without_endpoint_changes(tmp_path: Path) -> None:
    client = build_client(tmp_path, FakeProvider(name="groq"))

    response = client.post(
        "/capture",
        json={
            "raw_text": "Pick one: SQL LIKE, Elasticsearch, Postgres full text search, or hope for the best.",
            "capture_device": "mac",
        },
    )
    assert response.status_code == 200
    job = client.get(f"/jobs/{response.json()['job_id']}")
    assert job.status_code == 200
    assert job.json()["provider"] == "groq"


def test_shortcut_capture_endpoint_accepts_form_submission(tmp_path: Path) -> None:
    client = build_client(tmp_path, FakeProvider())

    response = client.post(
        "/capture/shortcut",
        data={
            "source_url": "https://x.com/example/status/321",
            "user_note": "Found this on mobile",
        },
    )
    assert response.status_code == 200
    payload = response.json()
    assert payload["ok"] is True
    assert "Processing started" in payload["message"]

    job = client.get(f"/jobs/{payload['job_id']}")
    assert job.status_code == 200
    assert job.json()["status"] == "completed"


def test_capture_dedupes_identical_text_payloads(tmp_path: Path) -> None:
    client = build_client(tmp_path, FakeProvider())

    first = client.post(
        "/capture",
        json={
            "raw_text": "User sends 50MB file. Limit is 5MB. API throws 500. What's your reply?",
            "capture_device": "mac",
        },
    )
    assert first.status_code == 200
    first_payload = first.json()

    second = client.post(
        "/capture",
        json={
            "raw_text": "  user sends   50mb file. limit is 5mb. api throws 500. what's your reply?  ",
            "capture_device": "mac",
        },
    )
    assert second.status_code == 200
    second_payload = second.json()

    assert second_payload["source_item_id"] == first_payload["source_item_id"]
    assert second_payload["job_id"] == first_payload["job_id"]

    notes = client.get("/notes")
    assert notes.status_code == 200
    assert len(notes.json()) == 1
