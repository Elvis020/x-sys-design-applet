## Codebase Index

This project has a living `docs/` folder with patterns, decisions, and changelog files.

### Session Start
- Read `docs/architecture.md` and `docs/implementation.md` if they exist before doing any work.
- These files contain the project map — do not re-scan the codebase from scratch.

### Updating Docs (run /codebase-indexer or invoke explicitly)

Update docs at natural checkpoints — before committing, before a PR, or when explicitly asked. Do not update after every small change.

To identify what changed, suggest the user run:
```
git diff --name-only $(git merge-base HEAD HEAD~1)..HEAD
```
or share the output with you. Do not run this autonomously unless the project's CLAUDE.md explicitly allows autonomous shell commands.

Once you know what changed, apply targeted edits to the relevant doc files:
- New module/package → update `docs/architecture.md`, `docs/implementation.md`
- New class/function/endpoint → update `docs/implementation.md`
- Renamed files/folders → update `docs/architecture.md`, `docs/patterns.md`
- New dependency → update `docs/architecture.md`
- New naming/code pattern → update `docs/patterns.md`

Then:
1. Ask: "Did this change involve making or reversing an architectural decision?"
   - If yes → append an ADR entry to `docs/decisions.md`
   - If no → skip
2. Append a dated changelog entry to `docs/changelog.md`
