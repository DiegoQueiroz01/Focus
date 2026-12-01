from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.security import hash_password
from app.db.base import Base
from app.db.session import get_db
from app.main import app
from app.models.exercise import Exercise
from app.models.user import User
from app.models.workout import Workout


@pytest.fixture
def client():
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)

    def override_get_db():
        with Session(engine) as session:
            yield session

    app.dependency_overrides[get_db] = override_get_db
    with Session(engine) as session:
        demo_user = User(
            username="User",
            password_hash=hash_password("admin"),
            is_guest=False,
        )
        guest_user = User(username="Visitante", is_guest=True)
        session.add_all([demo_user, guest_user])
        session.flush()
        now = datetime.now(timezone.utc)
        first = Workout(
            user_id=demo_user.id,
            name="Treino de força",
            kind="Musculação",
            duration_min=60,
            created_at=now - timedelta(days=1),
            exercises=[
                Exercise(
                    name="Supino",
                    sets=4,
                    repetitions=10,
                    load_kg=30,
                    position=0,
                )
            ],
        )
        second = Workout(
            user_id=demo_user.id,
            name="Corrida",
            kind="Cardio",
            duration_min=30,
            created_at=now - timedelta(days=2),
        )
        session.add_all([first, second])
        session.commit()

    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    engine.dispose()
