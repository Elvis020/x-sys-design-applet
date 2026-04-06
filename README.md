# X Learning Loop

<div align="center">

Turn system-design posts into interview-ready notes and spaced reviews.

![macOS](https://img.shields.io/badge/macOS-14%2B-black?style=flat-square&logo=apple)
![Swift](https://img.shields.io/badge/Swift-6-black?style=flat-square&logo=swift)
![Python](https://img.shields.io/badge/Python-3.11%2B-black?style=flat-square&logo=python)
![FastAPI](https://img.shields.io/badge/FastAPI-black?style=flat-square)
![Supabase](https://img.shields.io/badge/Supabase-Postgres-black?style=flat-square&logo=supabase)

</div>

## Why This Exists

You see a strong system-design question on X, save it, and forget it.

X Learning Loop solves that by giving you a tight loop:

`Capture -> Generate -> Review -> Repeat`

- Capture from desktop (and shortcut on phone)
- Convert raw prompt text into structured learning notes
- Generate flashcards automatically
- Review with keyboard-first flow throughout the day

## What You Get

- Native macOS menu bar app (SwiftUI + AppKit)
- FastAPI backend with provider abstraction
- Gemini 2.5 Flash-Lite as default provider
- Swappable provider interface (`GeminiProvider` now, stubs ready)
- Supabase/Postgres-backed storage
- Review scheduling + streak tracking

## Screenshots

Add screenshots in `docs/screenshots/` and wire them here.

```md
![Capture](docs/screenshots/capture.png)
![History](docs/screenshots/history.png)
![Review](docs/screenshots/review.png)
```

## Architecture

```text
macOS app / iOS shortcut
        |
        v
   FastAPI API
        |
        +--> Processing service --> AI provider (Gemini)
        |
        +--> Supabase Postgres (notes, flashcards, reviews, jobs)
```

Main boundaries:

- `capture_service`: validate + create source + enqueue processing
- `content_service`: resolve/fallback text for processing
- `ai_service`: provider selection + structured output validation
- `note_service`: persist notes + flashcards
- `review_service`: fetch due cards + apply rating scheduling

## Repo Structure

```text
x-sys-des-applet/
├── Sources/                    # macOS app (Swift)
├── src/x_learning_loop/        # backend app (FastAPI)
├── supabase/schema.sql         # database schema
├── docs/                       # architecture + product notes
├── tests/                      # backend tests
├── Makefile                    # common dev commands
└── pyproject.toml              # Python project config
```

## Local Setup

### 1) Install dependencies

```bash
make setup
```

### 2) Configure environment

```bash
cp .env.example .env
# fill in Supabase + Gemini values
```

### 3) Start backend

```bash
make run-api
```

### 4) Start macOS app

```bash
XLEARNING_API_BASE_URL=http://127.0.0.1:8000 make run-mac
```

## Core Shortcuts

- Global capture: `Cmd+Shift+X` (fallback: `Cmd+Option+X`)
- Review reveal: `Space`
- Review ratings: `1/2/3/4` = Again/Hard/Good/Easy

## Configuration

Required env vars (minimum for production):

- `DATABASE_URL`
- `AI_PROVIDER=gemini`
- `GEMINI_API_KEY`

Common vars:

- `GEMINI_MODEL` (default `gemini-2.5-flash-lite`)
- `PROCESSING_CONFIDENCE_THRESHOLD`
- `PROCESSING_MAX_ATTEMPTS`
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

## API Surface

- `POST /capture`
- `POST /capture/shortcut`
- `POST /process/{job_id}`
- `GET /notes`
- `GET /notes/source/{source_item_id}`
- `GET /review/today`
- `POST /review/{flashcard_id}`
- `GET /streak`
- `GET /jobs/{job_id}`
- `GET /health`

## Deploy (Railway)

Use this same repo; no separate backend-only repo required.

- Build command: `pip install -e .`
- Start command:

```bash
uvicorn x_learning_loop.main:get_app --factory --host 0.0.0.0 --port $PORT
```

Then point the mac app base URL to your Railway domain.

## iPhone Capture (Current)

Use the iOS Shortcut flow in [`docs/ios-shortcut.md`](docs/ios-shortcut.md).

## Roadmap

- iOS Share Extension (replace shortcut-only flow)
- Better tweet content extraction reliability
- Review session caps + deeper spaced repetition options
- Provider expansion (Groq/OpenRouter/Anthropic)

## Development Commands

```bash
make setup      # install deps
make run-api    # run backend
make run-mac    # run mac app
make test       # run backend tests
make db-init    # initialize db
make db-check   # test db connectivity
```

## Docs

- [Architecture](docs/architecture.md)
- [Implementation Notes](docs/implementation.md)
- [Decisions](docs/decisions.md)
- [Patterns](docs/patterns.md)
- [Changelog](docs/changelog.md)

## License

MIT
