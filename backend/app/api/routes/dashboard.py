from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, Query
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.api.deps import get_current_user
from app.core.config import DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE
from app.db.session import get_db
from app.models.exercise import Exercise
from app.models.user import User
from app.models.workout import Workout
from app.schemas.workout import (
    DashboardSummary,
    ExerciseProgressPage,
    ExerciseProgressPoint,
    WorkoutPage,
)
from app.api.routes.workouts import list_user_workouts

router = APIRouter(prefix="/dashboard", tags=["dashboard"])


@router.get("/summary", response_model=DashboardSummary)
def get_summary(
    days: int = Query(default=7, ge=1, le=365),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> DashboardSummary:
    cutoff = datetime.now(timezone.utc) - timedelta(days=days)
    duration_min = db.scalar(
        select(func.coalesce(func.sum(Workout.duration_min), 0)).where(
            Workout.user_id == user.id,
            Workout.created_at >= cutoff,
        )
    ) or 0
    total_sets = db.scalar(
        select(func.coalesce(func.sum(Exercise.sets), 0))
        .join(Workout, Exercise.workout_id == Workout.id)
        .where(
            Workout.user_id == user.id,
            Workout.created_at >= cutoff,
        )
    ) or 0
    return DashboardSummary(
        duration_min=int(duration_min),
        total_sets=int(total_sets),
        days=days,
    )


@router.get("/activities", response_model=WorkoutPage)
def get_activities(
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=DEFAULT_PAGE_SIZE, ge=1, le=MAX_PAGE_SIZE),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> WorkoutPage:
    return list_user_workouts(db, user.id, page, page_size)


@router.get("/progress/exercises", response_model=dict[str, list[str]])
def list_progress_exercises(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict[str, list[str]]:
    names = db.scalars(
        select(Exercise.name)
        .join(Workout, Exercise.workout_id == Workout.id)
        .where(Workout.user_id == user.id)
        .distinct()
        .order_by(Exercise.name)
    ).all()
    return {"items": list(names)}


@router.get("/progress", response_model=ExerciseProgressPage)
def get_exercise_progress(
    exercise_name: str = Query(min_length=1, max_length=120),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=DEFAULT_PAGE_SIZE, ge=1, le=MAX_PAGE_SIZE),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> ExerciseProgressPage:
    normalized_name = exercise_name.strip().casefold()
    matching = (
        select(Exercise, Workout.name.label("workout_name"), Workout.created_at)
        .join(Workout, Exercise.workout_id == Workout.id)
        .where(
            Workout.user_id == user.id,
            func.lower(Exercise.name) == normalized_name,
        )
    )
    total = db.scalar(
        select(func.count())
        .select_from(Exercise)
        .join(Workout, Exercise.workout_id == Workout.id)
        .where(
            Workout.user_id == user.id,
            func.lower(Exercise.name) == normalized_name,
        )
    ) or 0
    rows = db.execute(
        matching
        .order_by(Workout.created_at.desc(), Exercise.id.desc())
        .offset((page - 1) * page_size)
        .limit(page_size)
    ).all()
    return ExerciseProgressPage(
        items=[
            ExerciseProgressPoint(
                id=exercise.id,
                workout_name=workout_name,
                data=created_at,
                load_kg=exercise.load_kg,
                repetitions=exercise.repetitions,
            )
            for exercise, workout_name, created_at in rows
        ],
        total=total,
        page=page,
        page_size=page_size,
        has_more=page * page_size < total,
    )
