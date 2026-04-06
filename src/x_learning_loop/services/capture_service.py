from sqlalchemy import select
from sqlalchemy.orm import Session

from x_learning_loop.models import JobStatus, ProcessingJob, SourceItem, SourceStatus
from x_learning_loop.schemas import CaptureRequest


class CaptureService:
    def __init__(self, session: Session, provider_name: str) -> None:
        self._session = session
        self._provider_name = provider_name

    def create_capture(self, payload: CaptureRequest) -> tuple[SourceItem, ProcessingJob, bool]:
        duplicate = self._find_duplicate(payload)
        if duplicate is not None:
            item, job = duplicate
            return item, job, False

        item = SourceItem(
            source_url=str(payload.source_url) if payload.source_url else None,
            raw_text=payload.raw_text,
            user_note=payload.user_note,
            capture_device=payload.capture_device,
            status=SourceStatus.captured,
        )
        self._session.add(item)
        self._session.flush()

        job = ProcessingJob(
            source_item_id=item.id,
            provider=self._provider_name,
        )
        self._session.add(job)
        self._session.flush()
        return item, job, True

    def _find_duplicate(self, payload: CaptureRequest) -> tuple[SourceItem, ProcessingJob] | None:
        source_url = str(payload.source_url) if payload.source_url else None

        # URL match is the strongest duplicate signal.
        if source_url:
            existing = self._session.scalar(
                select(SourceItem)
                .where(SourceItem.source_url == source_url)
                .where(SourceItem.status.in_([SourceStatus.captured, SourceStatus.processing, SourceStatus.processed, SourceStatus.needs_edit]))
                .order_by(SourceItem.captured_at.desc())
            )
            if existing:
                return existing, self._latest_or_new_job(existing)

        normalized_raw = self._normalize(payload.raw_text)
        if not normalized_raw:
            return None

        # Fallback to normalized text dedupe for copy/paste captures.
        candidates = self._session.scalars(
            select(SourceItem)
            .where(SourceItem.raw_text.is_not(None))
            .where(SourceItem.status.in_([SourceStatus.captured, SourceStatus.processing, SourceStatus.processed, SourceStatus.needs_edit]))
            .order_by(SourceItem.captured_at.desc())
            .limit(200)
        ).all()
        for item in candidates:
            if self._normalize(item.raw_text) == normalized_raw:
                return item, self._latest_or_new_job(item)
        return None

    def _latest_or_new_job(self, item: SourceItem) -> ProcessingJob:
        job = self._session.scalar(
            select(ProcessingJob)
            .where(ProcessingJob.source_item_id == item.id)
            .order_by(ProcessingJob.queued_at.desc())
        )
        if job is not None:
            return job

        # Safety fallback: create one if older data has no job row.
        job = ProcessingJob(
            source_item_id=item.id,
            provider=self._provider_name,
            status=JobStatus.queued,
        )
        self._session.add(job)
        self._session.flush()
        return job

    @staticmethod
    def _normalize(text: str | None) -> str:
        if text is None:
            return ""
        return " ".join(text.lower().split())
