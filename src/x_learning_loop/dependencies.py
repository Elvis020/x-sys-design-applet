from collections.abc import Generator

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from x_learning_loop.config import Settings
from x_learning_loop.providers import AIProvider


def get_settings_dependency(request: Request) -> Settings:
    return request.app.state.settings


def get_session(request: Request) -> Generator[Session, None, None]:
    session_factory = request.app.state.session_factory
    session = session_factory()
    try:
        yield session
    finally:
        session.close()


def get_provider(request: Request) -> AIProvider:
    return request.app.state.provider


SettingsDep = Depends(get_settings_dependency)
SessionDep = Depends(get_session)
ProviderDep = Depends(get_provider)
