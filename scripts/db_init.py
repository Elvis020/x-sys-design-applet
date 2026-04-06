from pathlib import Path

from sqlalchemy import create_engine, text

from x_learning_loop.config import get_settings


def main() -> None:
    settings = get_settings()
    schema_path = Path("supabase/schema.sql")
    schema_sql = schema_path.read_text()

    engine = create_engine(settings.normalized_database_url, future=True)
    with engine.begin() as conn:
        conn.execute(text(schema_sql))

    print(f"Applied schema from {schema_path}")


if __name__ == "__main__":
    main()
