from __future__ import annotations

import re
from html import unescape

import httpx

META_PATTERNS = [
    r'<meta\s+property="og:description"\s+content="([^"]+)"',
    r'<meta\s+name="description"\s+content="([^"]+)"',
    r'<meta\s+property="og:title"\s+content="([^"]+)"',
]


class ContentService:
    def __init__(self, client: httpx.AsyncClient | None = None) -> None:
        self._client = client or httpx.AsyncClient(timeout=15.0, follow_redirects=True)

    async def extract_text(self, source_url: str | None, raw_text: str | None) -> str:
        if raw_text and raw_text.strip():
            return raw_text.strip()
        if not source_url:
            raise ValueError("No source text available.")

        response = await self._client.get(source_url)
        response.raise_for_status()
        html = response.text
        for pattern in META_PATTERNS:
            match = re.search(pattern, html, re.IGNORECASE)
            if match:
                return unescape(match.group(1)).strip()

        stripped = re.sub(r"<[^>]+>", " ", html)
        stripped = re.sub(r"\s+", " ", stripped).strip()
        if not stripped:
            raise ValueError("Unable to extract useful text from source_url.")
        return stripped[:5000]
