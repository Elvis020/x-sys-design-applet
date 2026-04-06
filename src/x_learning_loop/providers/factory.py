from x_learning_loop.config import Settings
from x_learning_loop.providers.base import AIProvider
from x_learning_loop.providers.gemini import GeminiProvider
from x_learning_loop.providers.stub import UnconfiguredProvider


def create_provider(settings: Settings) -> AIProvider:
    if settings.ai_provider == "gemini":
        return GeminiProvider(settings)
    if settings.ai_provider == "groq":
        return UnconfiguredProvider("groq")
    if settings.ai_provider == "openrouter":
        return UnconfiguredProvider("openrouter")
    if settings.ai_provider == "anthropic":
        return UnconfiguredProvider("anthropic")
    raise ValueError(f"Unsupported AI provider: {settings.ai_provider}")
