setup:
	uv sync --extra dev

run-api:
	uv run uvicorn x_learning_loop.main:get_app --factory --reload

test:
	uv run pytest -q

run-mac:
	swift run

build-mac:
	swift build

db-check:
	uv run python scripts/db_check.py

db-init:
	uv run python scripts/db_init.py
