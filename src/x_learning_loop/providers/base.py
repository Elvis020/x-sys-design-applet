from abc import ABC, abstractmethod

from x_learning_loop.schemas import LearningNoteResult


class AIProvider(ABC):
    name: str

    @abstractmethod
    async def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> LearningNoteResult:
        raise NotImplementedError
