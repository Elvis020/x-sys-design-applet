from datetime import UTC, datetime
import re

from sqlalchemy.orm import Session

from x_learning_loop.models import JobStatus, ProcessingJob, SourceItem, SourceStatus
from x_learning_loop.schemas import ProcessResponse
from x_learning_loop.services.ai_service import AIService
from x_learning_loop.services.content_service import ContentService
from x_learning_loop.services.note_service import NoteService


class ProcessingService:
    def __init__(
        self,
        session: Session,
        ai_service: AIService,
        content_service: ContentService,
        note_service: NoteService,
        max_attempts: int = 3,
    ) -> None:
        self._session = session
        self._ai_service = ai_service
        self._content_service = content_service
        self._note_service = note_service
        self._max_attempts = max_attempts

    async def process_job(self, job_id: str) -> ProcessResponse:
        job = self._session.get(ProcessingJob, job_id)
        if job is None:
            raise ValueError("Processing job not found.")

        source_item = self._session.get(SourceItem, job.source_item_id)
        if source_item is None:
            raise ValueError("Source item not found.")

        job.status = JobStatus.running
        job.attempt_count += 1
        source_item.status = SourceStatus.processing
        self._session.flush()

        try:
            source_text = await self._content_service.extract_text(source_item.source_url, source_item.raw_text)
            result = await self._ai_service.generate_learning_note(
                source_text=source_text,
                source_url=source_item.source_url,
                user_note=source_item.user_note,
            )
            note = self._note_service.persist_note(source_item, result)
            job.status = JobStatus.completed
            job.error_message = None
            job.processed_at = datetime.now(UTC)
            self._session.commit()
            return ProcessResponse(
                source_item_id=source_item.id,
                job_id=job.id,
                status=job.status,
                source_status=source_item.status,
                note_id=note.id,
            )
        except Exception as exc:
            job.error_message = self._sanitize_error(str(exc))
            # In current architecture, there is no separate retry worker that drains queued jobs.
            # Mark as failed immediately so clients can show the actual provider error.
            job.status = JobStatus.failed
            job.processed_at = datetime.now(UTC)
            source_item.status = SourceStatus.failed
            self._session.commit()
            return ProcessResponse(
                source_item_id=source_item.id,
                job_id=job.id,
                status=job.status,
                source_status=source_item.status,
                note_id=None,
            )

    @staticmethod
    def _sanitize_error(message: str) -> str:
        # Redact API keys from query strings in provider errors.
        return re.sub(r"key=[^&\s]+", "key=[REDACTED]", message)
