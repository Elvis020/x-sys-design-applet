# Architectural Decisions

> ADR entries explain WHY — not what was built, but why it was built that way.

---

## Polyglot stack: Python backend + Swift Mac client
**Date:** 2026-04
**Why:** FastAPI gives rapid AI pipeline iteration (easy to swap providers, add endpoints). SwiftUI gives a native macOS menu bar app that no web or Electron approach can match for feel and system integration (global hotkey, menu bar badge, NSPanel).
**Why (inferred):** — not determinable from git history (no git history in repo)
**Tradeoffs:** Two languages to maintain; no code sharing between client and server.
**Alternatives considered:** All-Swift (Vapor backend) — rejected because Python AI ecosystem is richer. Electron/Tauri — rejected because Apple-native was a stated hard requirement.

---

## AI provider abstraction layer (strategy pattern)
**Date:** 2026-04
**Why:** Gemini was chosen as the initial provider, but the config supports `gemini | groq | openrouter | anthropic`. The abstraction prevents lock-in and lets the provider be swapped without touching service code.
**Why (inferred):** — not determinable from git history
**Tradeoffs:** Extra indirection; `UnconfiguredProvider` stubs must be maintained as placeholders.
**Alternatives considered:** Direct Gemini SDK calls inline — rejected early to avoid provider lock-in.

---

## FastAPI BackgroundTasks over a persistent job queue
**Date:** 2026-04
**Why:** Personal-use app with low volume. `BackgroundTasks` requires zero infrastructure (no Redis, no Celery worker). Acceptable because a lost job just means the user retries.
**Why (inferred):** — not determinable from git history
**Tradeoffs:** Tasks are lost on process restart. No retry visibility from outside the process.
**Alternatives considered:** ARQ (asyncio-based Redis queue), Celery — both require a running Redis and a separate worker process. Not worth the complexity for a single-user tool.

---

## SPM executable over a standard Xcode project
**Date:** 2026-04
**Why:** Personal project run directly from Xcode or `swift run`. SPM avoids `.xcodeproj` file churn and is version-control–friendlier for a solo developer.
**Why (inferred):** — not determinable from git history
**Tradeoffs:** No `.xcassets` for icons or bundled resources (fonts must be system-installed). No Info.plist without extra SPM config. Notarization / App Store distribution not possible without migrating to a proper Xcode project.
**Alternatives considered:** Standard `.xcodeproj` — would be needed if distributing to others.

---

## No authentication layer
**Date:** 2026-04
**Why:** Personal-use only. The API is expected to run locally or on a personal Railway instance with no public exposure.
**Why (inferred):** — not determinable from git history
**Tradeoffs:** API is wide open — do not expose on a public port.
**Alternatives considered:** Supabase JWT auth — deferred to a future multi-user phase.

---

## Fonts installed system-wide, not bundled
**Date:** 2026-04
**Why:** SPM executable targets cannot easily bundle resources without custom Package.swift `resources` config and explicit font registration. For a personal dev tool, `brew install --cask font-barlow` is acceptable.
**Why (inferred):** — not determinable from git history
**Tradeoffs:** App silently falls back to system font if the cask is not installed.
**Alternatives considered:** Bundle fonts via SPM `.process("Resources")` — requires adding font files to the repo and calling `CTFontManagerRegisterFontsForURL` at launch.
