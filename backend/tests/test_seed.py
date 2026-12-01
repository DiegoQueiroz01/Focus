from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.core.security import hash_password, verify_password
from app.db.base import Base
from app.models.user import User
from app.seed import ensure_user


def test_ensure_user_updates_password_for_existing_account():
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)

    with Session(engine) as session:
        user = User(
            username="admin",
            password_hash=hash_password("old-password"),
            is_guest=False,
        )
        session.add(user)
        session.flush()

        updated_user = ensure_user(session, "admin", "admin123", False)

        assert updated_user.id == user.id
        assert verify_password("admin123", updated_user.password_hash)
        assert not verify_password("old-password", updated_user.password_hash)

    engine.dispose()
