from x_learning_loop.providers.base import AIProvider
from x_learning_loop.schemas import LearningNoteResult


class AIService:
    def __init__(self, provider: AIProvider) -> None:
        self._provider = provider

    @property
    def provider_name(self) -> str:
        return self._provider.name

    async def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> LearningNoteResult:
        return await self._provider.generate_learning_note(
            source_text=source_text,
            source_url=source_url,
            user_note=user_note,
        )
