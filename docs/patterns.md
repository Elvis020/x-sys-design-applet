# Patterns

## Naming Conventions
- **Swift files:** PascalCase, one view/class per file, suffix reflects role (`View`, `Model`, `Manager`, `Controller`)
- **Python files:** snake_case; service files suffixed `_service.py`; test files prefixed `test_`
- **Swift types:** PascalCase structs/classes; `enum` cases camelCase
- **Python types:** PascalCase for Pydantic models and SQLAlchemy ORM classes; snake_case for functions/vars
- **API routes:** REST-style snake_case JSON keys; Swift client converts via `keyDecodingStrategy = .convertFromSnakeCase`

## Folder Conventions
- `Sources/` — all Swift source flat in one directory (SPM executable, no sub-packages)
- `src/x_learning_loop/services/` — one file per domain service; no god services
- `src/x_learning_loop/providers/` — strategy pattern; one file per AI provider impl
- `tests/` — flat; one test file per concern, not per source file

## Recurring Code Patterns

**Error handling (Python):**
- Services raise `ValueError` for not-found or validation errors; routes catch and re-raise as `HTTPException`
- Processing failures write `error_message` to `ProcessingJob` row; never crash the background task

**Error handling (Swift):**
- `AppModel` catches errors from `APIClient` and writes to `lastError: String?`; UI observes this via `@Published`
- `LoadState` enum (`idle | loading | success(String) | failure(String)`) used for per-operation feedback

**Async (Python):**
- Routes are `async def`; services are sync (SQLAlchemy sync session); `ProcessingService.process_job()` is async to call the async AI provider
- Background tasks use FastAPI `BackgroundTasks` — not a persistent queue; tasks are lost on process restart

**Async (Swift):**
- All `AppModel` mutations run on `@MainActor`; network calls use `async/await`; `Task { }` bridges button actions to async context

**Dependency injection (Python):**
- FastAPI `Depends()` injects `Session`, `AIProvider`, `Settings` into routes
- `dependencies.py` contains the provider functions; `app.state` carries singletons set at startup

**Dependency injection (Swift):**
- `AppModel.shared` singleton; passed as `@EnvironmentObject` to all views from the app entry point

**AI provider abstraction:**
- `AIProvider` protocol in `base.py` with a single `generate_note(text) → AIResult` method
- `factory.py` returns the correct impl; `UnconfiguredProvider` stubs unbuilt providers cleanly
- `prompting.py` owns all prompt text — never inline in provider impls

**View state machine (Swift):**
- `CapturePhase` enum in `QuickCaptureWindowView` drives which child view renders; enum value used as `animation(value:)` key
- `LoadState` enum in `AppModel` drives button states in `CaptureFormView`

## Testing Conventions
- Test file location: `tests/` (flat)
- Runner: `pytest` via `uv run pytest`
- Shared fixtures: `tests/conftest.py`
- Helpers: `tests/helpers.py` (test data builders, stubs)
- Integration tests use in-memory SQLite via `app_env=test`

## Anti-Patterns Observed
- `ProcessingService` uses `BackgroundTasks` — tasks are ephemeral and will be lost if the server restarts mid-job. Acceptable for personal use; would need a persistent queue (Celery, ARQ) for multi-user scale.
- No auth layer on the API — intentional for personal-use-only v1.
