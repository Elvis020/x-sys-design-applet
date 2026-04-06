# X Learning Loop

<div align="center">

![macOS](https://img.shields.io/badge/macOS-14%2B-black?style=flat-square&logo=apple)
![Swift](https://img.shields.io/badge/Swift-6-black?style=flat-square&logo=swift)
![Python](https://img.shields.io/badge/Python-3.11%2B-black?style=flat-square&logo=python)
![FastAPI](https://img.shields.io/badge/FastAPI-0.115-black?style=flat-square)

A spaced repetition system for learning system design from tweets, articles, and technical content.

</div>

---

## What is this?

X Learning Loop turns content you save into flashcards you can review. Paste a tweet about distributed systems, and it generates concept cards, tradeoffs, and scenarios you can study over time.

**Capture → Generate → Review → Repeat**

---

## Features

### Capture
- **Global hotkey**: `Cmd+Shift+X` opens a floating capture panel from anywhere
- **Clipboard autofill**: Panel auto-fills with your clipboard content
- **iOS Shortcut**: Capture from your phone via the iOS Shortcut

### AI-Powered Generation
- Generates 3-7 flashcards per piece of content
- Three card types: **Concept** (explain), **Tradeoff** (pros/cons), **Scenario** (what-if)
- Confidence scoring filters low-quality output
- Swappable AI providers (Gemini, OpenAI, Anthropic)

### Review
- **SM-2 spaced repetition** algorithm
- Keyboard-driven: `Space` to reveal, `1/2/3/4` for Again/Hard/Good/Easy
- Visual key hints on every button
- Session summary shows your stats after each review
- Streak tracking to keep you motivated

### History & Organization
- Tag-based filtering in history view
- Confidence indicators highlight low-confidence notes
- "Why this matters" expand on each note
- Quick copy answer to clipboard

---

## Screenshots

> _Add your screenshots here_

```
┌─────────────────────────────────────────┐
│  ↑4   [▦] [↺]                          │  ← Streak + Quick access
├─────────────────────────────────────────┤
│                                         │
│  What is a circuit breaker?             │
│                                         │
│  ┌─ prompt ─────────────────────────┐  │
│  │ In distributed systems, what     │  │
│  │ protects downstream services     │  │
│  │ when a dependency fails?         │  │
│  └──────────────────────────────────┘  │
│                                         │
│  ┌─ answer ──────────────────────────┐ │
│  │ A circuit breaker pattern        │ │
│  │ prevents cascading failures...   │ │
│  └──────────────────────────────────┘  │
│                                         │
│  ┌───────┬───────┬───────┬───────┐    │
│  │ again │  hard │  good │  easy │    │
│  │   1   │   2   │   3   │   4   │    │
│  └───────┴───────┴───────┴───────┘    │
│                                         │
└─────────────────────────────────────────┘
```

---

## Quick Start

```bash
# 1. Clone and setup
git clone https://github.com/yourusername/x-sys-des-applet.git
cd x-sys-des-applet
make setup

# 2. Configure environment
cp .env.example .env
# Edit .env with your Supabase and Gemini credentials

# 3. Start the backend
make run-api

# 4. Run the Mac app (in another terminal)
XLEARNING_API_BASE_URL=http://127.0.0.1:8000 make run-mac
```

Press `Cmd+Shift+X` to open the capture panel.

---

## Environment Variables

| Variable | Description |
|----------|-------------|
| `DATABASE_URL` | PostgreSQL connection string |
| `SUPABASE_URL` | Your Supabase project URL |
| `SUPABASE_ANON_KEY` | Supabase anonymous key |
| `SUPABASE_SERVICE_ROLE_KEY` | Service role key (for migrations) |
| `GEMINI_API_KEY` | Google AI API key |
| `AI_PROVIDER` | Which provider to use (default: `gemini`) |

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| **Frontend** | SwiftUI + AppKit (macOS 14+) |
| **Backend** | FastAPI + SQLAlchemy 2.0 |
| **Database** | PostgreSQL (Supabase) |
| **AI** | Gemini 2.5 Flash Lite |

---

## Project Structure

```
x-sys-des-applet/
├── Sources/                    # Swift macOS app
│   ├── AppModel.swift          # Central state management
│   ├── QuickCaptureWindowView  # Main capture UI
│   ├── ReviewView.swift        # Flashcard review
│   └── ...
├── src/x_learning_loop/        # Python FastAPI backend
│   ├── main.py                 # Route handlers
│   ├── services/               # Business logic
│   └── providers/              # AI provider abstraction
├── docs/                       # Architecture docs
└── supabase/                   # Database schema
```

---

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| `POST` | `/capture` | Create a new capture |
| `GET` | `/notes` | List all notes (optional `?tag=`) |
| `GET` | `/review/today` | Get due flashcards |
| `POST` | `/review/{id}` | Submit a review rating |
| `GET` | `/streak` | Get current streak count |

---

## Development

```bash
make setup          # Install dependencies
make run-api        # Start backend
make run-mac        # Build & run Mac app
make test           # Run Python tests
make db-init        # Initialize database
```

---

## Changelog

See [docs/changelog.md](docs/changelog.md) for feature history.

---

## License

MIT