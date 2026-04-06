# X Learning Loop

X-to-system-design learning loop with:

- FastAPI backend
- Gemini-first, swappable AI providers
- SwiftUI macOS menu bar app
- iOS Shortcut capture path for mobile
- Supabase Postgres as the main database

## Local setup

1. Create a virtual environment and install dependencies:

```bash
make setup
```

2. Configure environment variables:

```bash
cp .env.example .env
```

3. Add your Supabase and Gemini values to `.env`:

```bash
DATABASE_URL=postgresql+psycopg://postgres:[PASSWORD]@db.[PROJECT-REF].supabase.co:5432/postgres
SUPABASE_URL=https://[PROJECT-REF].supabase.co
SUPABASE_ANON_KEY=your_anon_key
SUPABASE_SERVICE_ROLE_KEY=your_service_role_key
GEMINI_API_KEY=your_key_here
```

4. Start the backend:

```bash
make run-api
```

5. In a second terminal, run the Mac app:

```bash
XLEARNING_API_BASE_URL=http://127.0.0.1:8000 make run-mac
```

6. Copy a tweet URL or question, then press `Cmd+Shift+X`.

## What works now

- Capture to backend from Mac
- Quick capture panel via `Cmd+Shift+X`
- Clipboard autofill
- Inbox browsing
- Review queue with `Again / Hard / Good / Easy`
- Gemini-backed note generation
- Retryable processing jobs
- iOS Shortcut-compatible capture endpoint
- Supabase-ready Postgres persistence

## Local smoke test

With the backend running:

```bash
curl -X POST http://127.0.0.1:8000/capture \
  -H "Content-Type: application/json" \
  -d '{
    "raw_text": "User sends 50MB file. Limit is 5MB. API throws 500. What is your reply?",
    "capture_device": "mac"
  }'
```

Shortcut/mobile-friendly endpoint:

```bash
curl -X POST http://127.0.0.1:8000/capture/shortcut \
  -F "source_url=https://x.com/example/status/123" \
  -F "user_note=Seen on phone"
```

## iPhone capture

Phase 1 mobile capture uses an iOS Shortcut. Setup guide:

- [ios-shortcut.md](/Users/TT/Documents/personal/ideas/x-sys-des-applet/docs/ios-shortcut.md)

## Key environment variables

- `DATABASE_URL`
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `AI_PROVIDER`
- `GEMINI_API_KEY`
- `GEMINI_MODEL`
- `PROCESSING_CONFIDENCE_THRESHOLD`
- `PROCESSING_MAX_ATTEMPTS`
- `XLEARNING_API_BASE_URL` for the Mac app

## Commands

```bash
make setup
make run-api
make test
make build-mac
make run-mac
make db-check
make db-init
```

## Current implementation

- FastAPI app
- SQLAlchemy-backed persistence
- DB-backed processing jobs
- Gemini provider implementation
- Provider abstraction with Groq/Anthropic/OpenRouter stubs
- Supabase-compatible schema in `supabase/schema.sql`
- SwiftUI Mac menu bar shell
- iOS Shortcut capture path
