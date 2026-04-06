# Architecture

## Project Type
Polyglot monorepo — Python 3.11+ FastAPI backend + Swift 6 / SwiftUI macOS menu bar app (macOS 14+)

## Directory Map
```
x-sys-des-applet/
├── Sources/                        # Swift macOS app (SPM executable target)
│   ├── XLearningLoopMacApp.swift   # App entry point
│   ├── AppDelegate.swift           # NSApplicationDelegate, menu bar setup
│   ├── AppModel.swift              # @MainActor ObservableObject — all app state
│   ├── APIClient.swift             # URLSession-based HTTP client
│   ├── Models.swift                # Swift-side Codable types
│   ├── DesignSystem.swift          # Color/Font tokens, PulsingDots, HoverRow
│   ├── QuickCapturePanelController.swift  # Floating NSPanel controller
│   ├── QuickCaptureWindowView.swift       # Phase-switching root: compose/generating/result
│   ├── CaptureFormView.swift              # Textarea + footer bar
│   ├── CaptureTextEditor.swift            # NSTextView wrapper (Barlow font, smooth caret)
│   ├── MenuBarRootView.swift              # Menu bar popover
│   ├── ReviewView.swift                   # Flashcard review UI
│   ├── InboxView.swift                    # Notes list window
│   ├── FlowTagView.swift                  # Tag chips
│   ├── HotKeyManager.swift                # Global hotkey registration
│   ├── LaunchAtLoginManager.swift         # SMAppService launch-at-login
│   ├── WindowRouter.swift / WindowRouting.swift  # Cross-window navigation
│   └── ...
├── src/x_learning_loop/            # Python FastAPI backend
│   ├── main.py                     # FastAPI app factory + all route handlers
│   ├── config.py                   # Pydantic Settings (env vars + .env)
│   ├── db.py                       # SQLAlchemy engine + Base + session factory
│   ├── models.py                   # SQLAlchemy ORM models
│   ├── schemas.py                  # Pydantic request/response schemas
│   ├── dependencies.py             # FastAPI Depends providers
│   ├── providers/                  # AI provider abstraction
│   │   ├── base.py                 # AIProvider protocol
│   │   ├── factory.py              # create_provider() — selects impl from config
│   │   ├── gemini.py               # Active impl (Gemini 2.5 Flash Lite)
│   │   ├── stub.py                 # UnconfiguredProvider for unbuilt providers
│   │   └── prompting.py            # Prompt construction
│   └── services/
│       ├── capture_service.py      # Dedup + SourceItem + Job creation
│       ├── processing_service.py   # Orchestrates content → AI → note pipeline
│       ├── ai_service.py           # Wraps AIProvider, handles retries
│       ├── content_service.py      # Text fetch/clean from URL or raw text
│       ├── note_service.py         # Creates KnowledgeNote + Flashcards, confidence gate
│       └── review_service.py       # SM-2 scheduling, today's cards
├── tests/                          # pytest suite
├── supabase/schema.sql             # Canonical DB schema (PostgreSQL)
├── scripts/                        # Utility scripts
├── docs/                           # This index
├── Package.swift                   # Swift SPM manifest
└── pyproject.toml                  # Python package manifest (hatchling)
```

## Module Overview
| Module | Purpose |
|---|---|
| `AppModel` | Single source of truth for all Mac app state; `@MainActor` class with `@Published` properties |
| `QuickCaptureWindowView` | Phase enum–driven view switcher: compose → generating → result |
| `APIClient` | All HTTP calls; URLSession + async/await; handles JSON snake_case conversion |
| `DesignSystem` | All color/font/animation tokens; `PulsingDots`, `HoverRow`, `.dsCard()` modifier |
| `CaptureService` | Deduplicates incoming captures; creates `SourceItem` + `ProcessingJob` |
| `ProcessingService` | Full pipeline: fetch content → call AI → create note + cards |
| `AIService` | Thin wrapper over `AIProvider`; retry logic lives here |
| `NoteService` | Parses AI output; applies confidence threshold; writes `KnowledgeNote` + `Flashcard` rows |
| `ReviewService` | Returns today's due cards; applies SM-2 algorithm on rating submission |
| `providers/` | Strategy pattern for AI backends; only Gemini is active; others are stubs |

## Data Flow
```
User pastes text
    → Mac: AppModel.submitCapture()
    → POST /capture
    → CaptureService: creates SourceItem (status=captured) + ProcessingJob (status=queued)
    → FastAPI BackgroundTasks queues run_processing_job()
    → Mac polls GET /jobs/{job_id} every 1s (up to 15 retries)
    → ProcessingService:
        ContentService.clean_text()
        AIService.generate_note() → GeminiProvider → Gemini API
        NoteService.create_from_ai_output() → KnowledgeNote + Flashcards
        job.status = completed
    → Mac: GET /notes/source/{source_item_id} → display ResultView
    
Review loop:
    GET /review/today → cards where due_at <= now
    User rates → POST /review/{flashcard_id}
    ReviewService.submit_review() → SM-2 updates interval/ease/due_at + writes ReviewEvent
```

## External Dependencies
| Name | Purpose |
|---|---|
| `FastAPI` | HTTP framework + OpenAPI docs |
| `SQLAlchemy 2` | ORM + DB migrations via `init_db()` |
| `Pydantic / pydantic-settings` | Schema validation + env config |
| `httpx` | Async HTTP client (content fetching + Gemini API) |
| `uvicorn` | ASGI server |
| `Gemini API` (google-genai) | Active AI provider — Gemini 2.5 Flash Lite |
| `Supabase / PostgreSQL` | Hosted DB in production; local SQLite fallback for dev |
| `SwiftUI + AppKit` | Mac UI framework |
| `SMAppService` | Launch-at-login (macOS 13+) |
