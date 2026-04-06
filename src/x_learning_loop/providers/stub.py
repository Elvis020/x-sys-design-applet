from x_learning_loop.providers.base import AIProvider
from x_learning_loop.schemas import LearningNoteResult


class UnconfiguredProvider(AIProvider):
    def __init__(self, name: str) -> None:
        self.name = name

    async def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> LearningNoteResult:
        raise NotImplementedError(f"{self.name} provider is not implemented yet.")
