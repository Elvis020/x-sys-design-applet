import json

import httpx

from x_learning_loop.config import Settings
from x_learning_loop.providers.base import AIProvider
from x_learning_loop.providers.prompting import SYSTEM_PROMPT, build_user_prompt
from x_learning_loop.schemas import LearningNoteResult


class GeminiProvider(AIProvider):
    name = "gemini"

    def __init__(self, settings: Settings, client: httpx.AsyncClient | None = None) -> None:
        self._settings = settings
        self._client = client or httpx.AsyncClient(timeout=30.0)

    async def generate_learning_note(
        self,
        source_text: str,
        source_url: str | None = None,
        user_note: str | None = None,
    ) -> LearningNoteResult:
        if not self._settings.gemini_api_key:
            raise RuntimeError("GEMINI_API_KEY is not configured.")

        url = (
            "https://generativelanguage.googleapis.com/v1beta/models/"
            f"{self._settings.gemini_model}:generateContent?key={self._settings.gemini_api_key}"
        )
        payload = {
            "system_instruction": {"parts": [{"text": SYSTEM_PROMPT}]},
            "contents": [{"parts": [{"text": build_user_prompt(source_text, source_url, user_note)}]}],
            "generationConfig": {
                "temperature": 0.3,
                "responseMimeType": "application/json",
            },
        }
        response = await self._client.post(url, json=payload)
        response.raise_for_status()
        body = response.json()
        try:
            text = body["candidates"][0]["content"]["parts"][0]["text"]
        except (KeyError, IndexError) as exc:
            raise RuntimeError("Gemini response did not contain a JSON text payload.") from exc

        return LearningNoteResult.model_validate(json.loads(text))
