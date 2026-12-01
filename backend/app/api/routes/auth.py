from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Response, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import bearer_scheme, get_current_user
from app.core.config import GUEST_USERNAME, SESSION_DURATION
from app.core.security import (
    create_session_token,
    hash_session_token,
    verify_password,
)
from app.db.session import get_db
from app.models.session import SessionToken
from app.models.user import User
from app.schemas.auth import LoginRequest, TokenResponse, UserResponse

router = APIRouter(prefix="/auth", tags=["auth"])


def _issue_token(db: Session, user: User, is_guest: bool) -> TokenResponse:
    token = create_session_token()
    session = SessionToken(
        token_hash=hash_session_token(token),
        user_id=user.id,
        is_guest=is_guest,
        expires_at=datetime.now(timezone.utc) + SESSION_DURATION,
    )
    db.add(session)
    db.commit()
    return TokenResponse(
        access_token=token,
        user=UserResponse(id=user.id, username=user.username, is_guest=is_guest),
    )


@router.post("/login", response_model=TokenResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> TokenResponse:
    user = db.scalar(select(User).where(User.username == payload.username.strip()))
    if user is None or user.is_guest or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Nome ou senha inválidos.",
        )
    return _issue_token(db, user, False)


@router.post("/guest", response_model=TokenResponse)
def guest_login(db: Session = Depends(get_db)) -> TokenResponse:
    user = db.scalar(select(User).where(User.username == GUEST_USERNAME))
    if user is None or not user.is_guest:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="A conta de visitante não está configurada.",
        )
    return _issue_token(db, user, True)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> Response:
    if credentials is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Autenticação necessária.",
        )
    session = db.get(SessionToken, hash_session_token(credentials.credentials))
    if session is not None and session.user_id == user.id:
        db.delete(session)
        db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
