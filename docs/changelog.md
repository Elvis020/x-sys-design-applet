# Changelog

## 2026-04-06 — Tier 3 polish
- **Card type badge**: CONCEPT/TRADEOFF/SCENARIO label on review cards, color-coded (concept=secondary, tradeoff=accent, scenario=success)
- **Counter pill pulse**: Char counter animates with amber scale pulse (1.18x) at 50 and 100 chars
- **"Why this matters" expand**: Collapsible section below answer in ResultView

## 2026-04-06 — Tier 2 UX enhancements
- **Streak counter**: Shows "↑N" (N≥4) in compose header when streak >= 4 days; fetches from new `/streak` endpoint
- **Tag filter in history**: Horizontal scrollable chip row above history list; tap to filter by tag, tap again to clear
- **Confidence indicator**: Amber warning badge ("⚠ low confidence") under title when confidenceScore < 0.65

## 2026-04-06 — Tier 1 review improvements
- **Keyboard-driven review**: space = reveal answer, 1/2/3/4 = again/hard/good/easy
- **Key hints**: Faint "space" hint on reveal button, "1"–"4" hints on rating buttons
- **Copy answer button**: Icon button in ResultView nav bar, copies shortAnswer to clipboard, shows checkmark confirmation for 1.2s
- **Session summary**: After last card rated, shows "X reviewed · Y easy · Z again" for 2.5s before "all clear"

## 2026-04-06 — Initial index
- First scan of codebase
- Generated architecture.md, implementation.md, patterns.md, decisions.md, changelog.md
- Project state: Phase 1 complete — capture → AI processing → flashcard review loop working end-to-end
- Mac app: SwiftUI menu bar app with inline capture, review, and history views
- Backend: FastAPI + SQLAlchemy + Gemini 2.5 Flash Lite; deployed to Railway
- UI: Barlow font, amber accent design system, sentence-split answer view, screen-anchored panel
