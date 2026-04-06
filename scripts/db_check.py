from sqlalchemy import create_engine, text

from x_learning_loop.config import get_settings


def mask_url(url: str) -> str:
    if "://" not in url or "@" not in url:
        return url
    prefix, rest = url.split("://", 1)
    creds, suffix = rest.split("@", 1)
    if ":" in creds:
        user, _ = creds.split(":", 1)
        creds = f"{user}:***"
    else:
        creds = "***"
    return f"{prefix}://{creds}@{suffix}"


def main() -> None:
    settings = get_settings()
    url = settings.normalized_database_url
    print(f"DATABASE_URL={mask_url(url)}")
    engine = create_engine(url, future=True)
    with engine.connect() as conn:
        value = conn.execute(text("select 1")).scalar_one()
    print(f"SELECT_1={value}")
    print("DB connection OK")


if __name__ == "__main__":
    main()
