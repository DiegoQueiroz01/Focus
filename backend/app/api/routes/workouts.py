from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import get_current_user
from app.core.config import DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE
from app.db.session import get_db
from app.models.exercise import Exercise
from app.models.user import User
from app.models.workout import Workout
from app.schemas.workout import (
    ExerciseResponse,
    WorkoutInput,
    WorkoutPage,
    WorkoutResponse,
)

router = APIRouter(prefix="/workouts", tags=["workouts"])


def serialize_workout(workout: Workout) -> WorkoutResponse:
    return WorkoutResponse(
        id=workout.id,
        name=workout.name,
        kind=workout.kind,
        data=workout.created_at,
        duration_min=workout.duration_min,
        total_sets=sum(exercise.sets for exercise in workout.exercises),
        exercises=[
            ExerciseResponse(
                name=exercise.name,
                sets=exercise.sets,
                repetitions=exercise.repetitions,
                load_kg=exercise.load_kg,
            )
            for exercise in workout.exercises
        ],
    )


def list_user_workouts(
    db: Session,
    user_id: int,
    page: int,
    page_size: int,
) -> WorkoutPage:
    total = db.scalar(
        select(func.count()).select_from(Workout).where(Workout.user_id == user_id)
    ) or 0
    workouts = db.scalars(
        select(Workout)
        .options(selectinload(Workout.exercises))
        .where(Workout.user_id == user_id)
        .order_by(Workout.created_at.desc(), Workout.id.desc())
        .offset((page - 1) * page_size)
        .limit(page_size)
    ).all()
    return WorkoutPage(
        items=[serialize_workout(workout) for workout in workouts],
        total=total,
        page=page,
        page_size=page_size,
        has_more=page * page_size < total,
    )


@router.get("", response_model=WorkoutPage)
def list_workouts(
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=DEFAULT_PAGE_SIZE, ge=1, le=MAX_PAGE_SIZE),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> WorkoutPage:
    return list_user_workouts(db, user.id, page, page_size)


@router.get("/{workout_id}", response_model=WorkoutResponse)
def get_workout(
    workout_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> WorkoutResponse:
    workout = db.scalar(
        select(Workout)
        .options(selectinload(Workout.exercises))
        .where(Workout.id == workout_id, Workout.user_id == user.id)
    )
    if workout is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Treino não encontrado.")
    return serialize_workout(workout)


@router.post("", response_model=WorkoutResponse, status_code=status.HTTP_201_CREATED)
def create_workout(
    payload: WorkoutInput,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> WorkoutResponse:
    workout = Workout(
        user_id=user.id,
        name=payload.name.strip(),
        kind=payload.kind.strip(),
        duration_min=payload.duration_min,
        exercises=[
            Exercise(
                name=exercise.name.strip(),
                sets=exercise.sets,
                repetitions=exercise.repetitions,
                load_kg=exercise.load_kg,
                position=position,
            )
            for position, exercise in enumerate(payload.exercises)
        ],
    )
    db.add(workout)
    db.commit()
    db.refresh(workout)
    db.refresh(workout, attribute_names=["exercises"])
    return serialize_workout(workout)
