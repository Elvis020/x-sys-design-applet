from __future__ import annotations

from collections.abc import Generator
from dataclasses import dataclass
from datetime import UTC, datetime

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker

from x_learning_loop.config import Settings
from x_learning_loop.db import Base


@pytest.fixture()
def engine():
    engine = create_engine("sqlite+pysqlite:///:memory:", future=True)
    Base.metadata.create_all(bind=engine)
    return engine


@pytest.fixture()
def session(engine) -> Generator[Session, None, None]:
    factory = sessionmaker(bind=engine, autoflush=False, autocommit=False, future=True)
    db = factory()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture()
def settings() -> Settings:
    return Settings(
        app_env="test",
        database_url="sqlite+pysqlite:///:memory:",
        ai_provider="gemini",
        gemini_api_key="test-key",
        gemini_model="gemini-2.5-flash-lite",
        processing_confidence_threshold=0.65,
    )


@dataclass(frozen=True)
class FakeAIResult:
    title: str
    question_type: str
    chain_explanation: list[str]
    short_answer: str
    flashcards: list[dict[str, str]]
    tags: list[str]
    why_it_matters: str
    confidence_score: float
    needs_edit: bool = False


class FakeAIProvider:
    def __init__(self, result: FakeAIResult, name: str = "gemini") -> None:
        self.result = result
        self.name = name
        self.calls: list[dict[str, str | None]] = []

    def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> FakeAIResult:
        self.calls.append(
            {
                "source_text": source_text,
                "source_url": source_url,
                "user_note": user_note,
            }
        )
        return self.result


class ProviderRegistry:
    def __init__(self, settings: Settings, injected_provider: FakeAIProvider | None = None) -> None:
        self.settings = settings
        self.injected_provider = injected_provider

    def resolve(self) -> FakeAIProvider:
        if self.injected_provider is not None:
            return self.injected_provider
        if self.settings.ai_provider == "gemini":
            return FakeAIProvider(valid_ai_result())
        if self.settings.ai_provider == "groq":
            return FakeAIProvider(valid_ai_result(), name="groq")
        if self.settings.ai_provider == "openrouter":
            return FakeAIProvider(valid_ai_result(), name="openrouter")
        if self.settings.ai_provider == "anthropic":
            return FakeAIProvider(valid_ai_result(), name="anthropic")
        raise ValueError(f"Unsupported provider: {self.settings.ai_provider}")


def valid_ai_result(
    *,
    confidence_score: float = 0.91,
    needs_edit: bool = False,
    chain_steps: int = 8,
) -> FakeAIResult:
    return FakeAIResult(
        title="How to invalidate a JWT",
        question_type="auth",
        chain_explanation=[f"Step {idx}" for idx in range(1, chain_steps + 1)],
        short_answer="JWTs are stateless, so immediate invalidation requires indirect controls.",
        flashcards=[
            {
                "prompt": "Why can't a JWT be deleted server-side?",
                "answer": "Because the server does not store per-token state.",
                "card_type": "concept",
            },
            {
                "prompt": "How do we limit JWT risk?",
                "answer": "Use short TTLs and refresh token rotation.",
                "card_type": "tradeoff",
            },
            {
                "prompt": "What if immediate revocation is required?",
                "answer": "Keep a revocation list or rotate signing keys.",
                "card_type": "scenario",
            },
        ],
        tags=["auth", "security", "jwt"],
        why_it_matters="Interview answers should show the tradeoff between statelessness and revocation.",
        confidence_score=confidence_score,
        needs_edit=needs_edit,
    )


def utcnow() -> datetime:
    return datetime.now(tz=UTC)
