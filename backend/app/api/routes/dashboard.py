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
from app.schemas.workout import DashboardSummary, WorkoutPage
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
