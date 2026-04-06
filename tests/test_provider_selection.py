from __future__ import annotations

from tests.conftest import FakeAIProvider, ProviderRegistry, valid_ai_result


def test_provider_registry_uses_injected_provider_first(settings) -> None:
    injected = FakeAIProvider(valid_ai_result(), name="custom")
    registry = ProviderRegistry(settings, injected_provider=injected)

    resolved = registry.resolve()

    assert resolved is injected


def test_provider_registry_falls_back_to_configured_provider(settings) -> None:
    settings.ai_provider = "groq"
    registry = ProviderRegistry(settings)

    resolved = registry.resolve()

    assert resolved.name == "groq"


def test_provider_registry_defaults_to_gemini_when_unset(settings) -> None:
    settings.ai_provider = "gemini"
    registry = ProviderRegistry(settings)

    resolved = registry.resolve()

    assert resolved.name == "gemini"
