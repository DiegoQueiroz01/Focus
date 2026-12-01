from datetime import datetime, timedelta, timezone

from sqlalchemy import select

from app.core.config import DEMO_PASSWORD, DEMO_USERNAME, GUEST_USERNAME
from app.core.security import hash_password
from app.db.session import SessionLocal
from app.models.exercise import Exercise
from app.models.user import User
from app.models.workout import Workout

SAMPLE_WORKOUTS = [
    {
        "name": "Treino A - Peito e Tríceps",
        "kind": "Musculação",
        "days_ago": 1,
        "duration_min": 70,
        "exercises": [
            {"name": "Supino Reto", "sets": 4, "repetitions": 10, "load_kg": 30},
            {"name": "Crucifixo", "sets": 4, "repetitions": 12, "load_kg": 14},
            {"name": "Tríceps Polia", "sets": 4, "repetitions": 10, "load_kg": 25},
        ],
    },
    {
        "name": "Cardio em bicicleta (Casa)",
        "kind": "Cardio",
        "days_ago": 3,
        "duration_min": 30,
        "exercises": [],
    },
    {
        "name": "Corrida Leve",
        "kind": "Cardio",
        "days_ago": 5,
        "duration_min": 30,
        "exercises": [],
    },
]


def ensure_user(session, username: str, password: str | None, is_guest: bool) -> User:
    user = session.scalar(select(User).where(User.username == username))
    if user is not None:
        if password:
            user.password_hash = hash_password(password)
        user.is_guest = is_guest
        return user
    user = User(
        username=username,
        password_hash=hash_password(password) if password else None,
        is_guest=is_guest,
    )
    session.add(user)
    session.flush()
    return user


def seed_workouts(session, user: User) -> None:
    existing_id = session.scalar(
        select(Workout.id).where(Workout.user_id == user.id).limit(1)
    )
    if existing_id is not None:
        return
    now = datetime.now(timezone.utc)
    for workout_data in SAMPLE_WORKOUTS:
        workout = Workout(
            user_id=user.id,
            name=workout_data["name"],
            kind=workout_data["kind"],
            duration_min=workout_data["duration_min"],
            created_at=now - timedelta(days=workout_data["days_ago"]),
            exercises=[
                Exercise(**exercise, position=position)
                for position, exercise in enumerate(workout_data["exercises"])
            ],
        )
        session.add(workout)


def seed() -> None:
    if not DEMO_PASSWORD:
        raise RuntimeError("DEMO_PASSWORD precisa ser configurada antes de inicializar o banco.")
    if DEMO_USERNAME.strip().casefold() == GUEST_USERNAME.casefold():
        raise RuntimeError("DEMO_USERNAME precisa ser diferente do nome da conta de visitante.")
    with SessionLocal.begin() as session:
        demo_user = ensure_user(session, DEMO_USERNAME.strip(), DEMO_PASSWORD, False)
        guest_user = ensure_user(session, GUEST_USERNAME, None, True)
        seed_workouts(session, demo_user)
        seed_workouts(session, guest_user)


if __name__ == "__main__":
    seed()
