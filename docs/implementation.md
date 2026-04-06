# Implementation

## Entry Points

| File | Role |
|---|---|
| `Sources/XLearningLoopMacApp.swift` | `@main` SwiftUI app entry; injects `AppModel`, `WindowRouter`, etc. as environment objects |
| `src/x_learning_loop/main.py` | `create_app()` factory — wires settings, DB, provider, all routes; `get_app()` is the ASGI entry used by uvicorn |

## Per-Module Breakdown

### AppModel (`Sources/AppModel.swift`)
- **Entry point:** Singleton `AppModel.shared`
- **Key functions:** `submitCapture()`, `waitForGeneratedNote()` (polls job), `refreshReviewCards()`, `submitReview()`, `backToCompose()`, `resetCaptureComposer()`
- **Initialization:** `bootstrap()` called on init — autofills clipboard + refreshes inbox + review cards
- **Non-obvious logic:** `waitForGeneratedNote()` polls up to 15×1s. `backToCompose()` clears `latestGeneratedNote` without clearing `captureText` (intentional — lets user see what they pasted)

### QuickCaptureWindowView (`Sources/QuickCaptureWindowView.swift`)
- **Key pattern:** `CapturePhase` enum (`compose | generating | result(String)`) drives which child view renders; the `id` in `result(noteId)` is used as the `animation(value:)` key to prevent spurious transitions
- **Sub-views:** `ComposeView`, `GeneratingView`, `ResultView` (contains `sentences()` splitter and history browsing)
- **Non-obvious:** `ResultView` builds `notesList` on `.onAppear` by prepending `initialNote` then filtering `inboxItems` — handles the race where the latest note may not yet be in `inboxItems`

### CaptureService (`src/x_learning_loop/services/capture_service.py`)
- **Key function:** `create_capture(payload)` — deduplicates by hashing `raw_text`; returns `(item, job, should_process)` tuple
- **Non-obvious:** Returns `should_process=False` for duplicates so the caller can skip background task enqueue

### ProcessingService (`src/x_learning_loop/services/processing_service.py`)
- **Key function:** `process_job(job_id)` — async; marks job `running`, calls pipeline, handles exceptions → `failed`
- **Pipeline:** `ContentService.clean_text()` → `AIService.generate_note()` → `NoteService.create_from_ai_output()`
- **Non-obvious:** Uses `max_attempts` guard; on retry the existing job record's `attempt_count` is incremented

### NoteService (`src/x_learning_loop/services/note_service.py`)
- **Key function:** `create_from_ai_output(source_item, ai_result)` — applies `confidence_threshold` from settings; if below threshold sets `needs_edit=True` on note
- **Non-obvious:** Creates all flashcards in the same DB transaction; sets `due_at = now()` for immediate review

### ReviewService (`src/x_learning_loop/services/review_service.py`)
- **Key function:** `get_today_cards()` — returns cards where `due_at <= now()`; `submit_review(flashcard_id, rating)` — SM-2 algorithm updates `ease`, `interval`, `due_at`
- **SM-2 mapping:** `again` → interval 1d, ease−0.2; `hard` → interval×1.2, ease−0.15; `good` → interval×ease; `easy` → interval×ease×1.3, ease+0.1

### AIProvider / GeminiProvider (`src/x_learning_loop/providers/`)
- **Protocol:** `AIProvider.generate_note(text: str) → AIResult` in `base.py`
- **Active impl:** `GeminiProvider` in `gemini.py` — calls Gemini 2.5 Flash Lite; prompt in `prompting.py`
- **Non-obvious:** `factory.py` returns `UnconfiguredProvider` for groq/openrouter/anthropic — they raise `NotImplementedError` to remind that only Gemini is wired

### DesignSystem (`Sources/DesignSystem.swift`)
- **All tokens here:** `Color.dsBg/dsSurface/dsAccent/dsSuccess/dsError`, `Font.mono()` scale, `.dsCard()` modifier, `PulsingDots`, `HoverRow`
- **Font:** Barlow (currently); requires `brew install --cask font-barlow`; falls back to system font
- **Non-obvious:** `dsDisplay/dsTitle/dsBody/dsCaption/dsLabel` are static lets that call `mono()` — they are lazily initialized so safe to reference before app setup

## Configuration
| Variable | Default | Purpose |
|---|---|---|
| `DATABASE_URL` | `postgresql+psycopg://postgres:postgres@localhost:5432/x_learning_loop` | DB connection |
| `AI_PROVIDER` | `gemini` | Which AI backend (`gemini` is the only active one) |
| `GEMINI_API_KEY` | `None` | Required for production |
| `GEMINI_MODEL` | `gemini-2.5-flash-lite` | Model name passed to Gemini API |
| `PROCESSING_CONFIDENCE_THRESHOLD` | `0.65` | Below this → `needs_edit=True` on note |
| `PROCESSING_MAX_ATTEMPTS` | `3` | Retry cap per job |
| `APP_ENV` | `development` | `test` disables certain side effects |

## Test Coverage
> Claude-inferred — not a coverage report.

| Module / Function | Test File |
|---|---|
| `capture_service.create_capture()` | `tests/test_capture_process_flow.py` |
| `processing_service.process_job()` | `tests/test_capture_process_flow.py` |
| `review_service.submit_review()` | `tests/test_retry_and_review.py` |
| `note_service` confidence threshold | `tests/test_low_confidence.py` |
| `AIProvider` selection / factory | `tests/test_provider_selection.py` |
| Schema validation (Pydantic) | `tests/test_schema_contracts.py` |
| App routes (integration) | `tests/test_app.py` |
| `AppModel` (Swift) | — no test found |
| `APIClient` (Swift) | — no test found |
| `ReviewView` (Swift) | — no test found |
