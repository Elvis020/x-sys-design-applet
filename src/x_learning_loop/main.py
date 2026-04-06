from contextlib import asynccontextmanager
from uuid import UUID

from fastapi import BackgroundTasks, Depends, FastAPI, Form, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from x_learning_loop.config import Settings, get_settings
from x_learning_loop.db import create_session_factory, init_db
from x_learning_loop.dependencies import (
    get_provider,
    get_session,
    get_settings_dependency,
)
from x_learning_loop.models import KnowledgeNote, ProcessingJob
from x_learning_loop.providers import AIProvider, create_provider
from x_learning_loop.schemas import (
    CaptureRequest,
    CaptureResponse,
    JobResponse,
    NoteResponse,
    ProcessResponse,
    ShortcutCaptureRequest,
    ShortcutCaptureResponse,
    ReviewSubmissionRequest,
    ReviewSubmissionResponse,
    ReviewTodayResponse,
    StreakResponse,
)
from x_learning_loop.services.ai_service import AIService
from x_learning_loop.services.capture_service import CaptureService
from x_learning_loop.services.content_service import ContentService
from x_learning_loop.services.note_service import NoteService
from x_learning_loop.services.processing_service import ProcessingService
from x_learning_loop.services.review_service import ReviewService


@asynccontextmanager
async def lifespan(app: FastAPI):
    yield


def create_app(
    settings: Settings | None = None, provider: AIProvider | None = None
) -> FastAPI:
    settings = settings or get_settings()
    session_factory = create_session_factory(settings)
    init_db(session_factory)
    provider = provider or create_provider(settings)

    app = FastAPI(title="X Learning Loop API", lifespan=lifespan)
    app.state.settings = settings
    app.state.session_factory = session_factory
    app.state.provider = provider

    @app.get("/health")
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    @app.post("/capture", response_model=CaptureResponse)
    async def capture(
        payload: CaptureRequest,
        background_tasks: BackgroundTasks,
        session: Session = Depends(get_session),
        ai_provider: AIProvider = Depends(get_provider),
    ) -> CaptureResponse:
        service = CaptureService(session, provider_name=ai_provider.name)
        item, job, should_process = service.create_capture(payload)
        session.commit()
        if should_process:
            background_tasks.add_task(run_processing_job, app, job.id)
        return CaptureResponse(
            source_item_id=item.id, job_id=job.id, status=item.status
        )

    @app.post("/capture/shortcut", response_model=ShortcutCaptureResponse)
    async def capture_shortcut(
        background_tasks: BackgroundTasks,
        source_url: str | None = Form(default=None),
        raw_text: str | None = Form(default=None),
        user_note: str | None = Form(default=None),
        session: Session = Depends(get_session),
        ai_provider: AIProvider = Depends(get_provider),
    ) -> ShortcutCaptureResponse:
        try:
            shortcut_payload = ShortcutCaptureRequest(
                source_url=source_url,
                raw_text=raw_text,
                user_note=user_note,
            )
        except ValueError as exc:
            raise HTTPException(status_code=422, detail=str(exc)) from exc

        payload = CaptureRequest(
            source_url=shortcut_payload.source_url,
            raw_text=shortcut_payload.raw_text,
            user_note=shortcut_payload.user_note,
            capture_device="shortcut",
        )
        service = CaptureService(session, provider_name=ai_provider.name)
        item, job, should_process = service.create_capture(payload)
        session.commit()
        if should_process:
            background_tasks.add_task(run_processing_job, app, job.id)
        return ShortcutCaptureResponse(
            source_item_id=item.id,
            job_id=job.id,
            message="Saved to your learning inbox. Processing started.",
        )

    @app.post("/process/{job_id}", response_model=ProcessResponse)
    async def process_job_endpoint(
        job_id: UUID,
        session: Session = Depends(get_session),
        app_settings: Settings = Depends(get_settings_dependency),
        ai_provider: AIProvider = Depends(get_provider),
    ) -> ProcessResponse:
        try:
            return await _build_processing_service(
                session, ai_provider, app_settings
            ).process_job(job_id)
        except ValueError as exc:
            raise HTTPException(status_code=404, detail=str(exc)) from exc

    @app.get("/review/today", response_model=ReviewTodayResponse)
    async def review_today(
        session: Session = Depends(get_session),
    ) -> ReviewTodayResponse:
        service = ReviewService(session)
        return ReviewTodayResponse(cards=service.get_today_cards())

    @app.post("/review/{flashcard_id}", response_model=ReviewSubmissionResponse)
    async def submit_review(
        flashcard_id: UUID,
        payload: ReviewSubmissionRequest,
        session: Session = Depends(get_session),
    ) -> ReviewSubmissionResponse:
        service = ReviewService(session)
        try:
            result = service.submit_review(flashcard_id, payload.rating)
        except ValueError as exc:
            raise HTTPException(status_code=404, detail=str(exc)) from exc
        session.commit()
        return result

    @app.get("/streak", response_model=StreakResponse)
    async def get_streak(session: Session = Depends(get_session)) -> StreakResponse:
        service = ReviewService(session)
        return service.get_streak()

    @app.get("/notes", response_model=list[NoteResponse])
    async def list_notes(
        tag: str | None = None, session: Session = Depends(get_session)
    ) -> list[NoteResponse]:
        stmt = select(KnowledgeNote).order_by(KnowledgeNote.created_at.desc())
        notes = list(session.scalars(stmt))
        if tag:
            notes = [note for note in notes if tag in note.tags]
        return [NoteResponse.model_validate(note) for note in notes]

    @app.get("/notes/source/{source_item_id}", response_model=NoteResponse)
    async def get_note_for_source_item(
        source_item_id: UUID, session: Session = Depends(get_session)
    ) -> NoteResponse:
        stmt = select(KnowledgeNote).where(
            KnowledgeNote.source_item_id == source_item_id
        )
        note = session.scalar(stmt)
        if note is None:
            raise HTTPException(
                status_code=404, detail="Note not found for source item."
            )
        return NoteResponse.model_validate(note)

    @app.get("/jobs/{job_id}", response_model=JobResponse)
    async def get_job(
        job_id: UUID, session: Session = Depends(get_session)
    ) -> JobResponse:
        job = session.get(ProcessingJob, job_id)
        if job is None:
            raise HTTPException(status_code=404, detail="Job not found.")
        return JobResponse.model_validate(job)

    return app


def _build_processing_service(
    session: Session, ai_provider: AIProvider, settings: Settings
) -> ProcessingService:
    return ProcessingService(
        session=session,
        ai_service=AIService(ai_provider),
        content_service=ContentService(),
        note_service=NoteService(
            session, confidence_threshold=settings.processing_confidence_threshold
        ),
        max_attempts=settings.processing_max_attempts,
    )


async def run_processing_job(app: FastAPI, job_id: UUID) -> None:
    session = app.state.session_factory()
    try:
        service = _build_processing_service(
            session, app.state.provider, app.state.settings
        )
        await service.process_job(job_id)
    finally:
        session.close()


def get_app() -> FastAPI:
    return create_app()
