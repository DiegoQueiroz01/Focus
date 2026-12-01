from datetime import datetime

from pydantic import Field, field_validator

from app.schemas.common import ApiSchema, PageResponse


class ExerciseInput(ApiSchema):
    name: str = Field(min_length=1, max_length=120)
    sets: int = Field(ge=0, le=100)
    repetitions: int = Field(default=0, ge=0, le=1000)
    load_kg: int = Field(default=0, ge=0, le=9999)

    @field_validator("name")
    @classmethod
    def normalize_name(cls, value: str) -> str:
        normalized = value.strip()
        if not normalized:
            raise ValueError("O nome do exercício não pode ficar vazio.")
        return normalized


class WorkoutInput(ApiSchema):
    name: str = Field(min_length=1, max_length=120)
    kind: str = Field(default="Musculação", min_length=1, max_length=40)
    duration_min: int = Field(default=0, ge=0, le=1440)
    exercises: list[ExerciseInput] = Field(default_factory=list, max_length=100)

    @field_validator("name", "kind")
    @classmethod
    def normalize_required_text(cls, value: str) -> str:
        normalized = value.strip()
        if not normalized:
            raise ValueError("O campo não pode ficar vazio.")
        return normalized


class ExerciseResponse(ApiSchema):
    name: str
    sets: int
    repetitions: int
    load_kg: int


class WorkoutResponse(ApiSchema):
    id: int
    name: str
    kind: str
    data: datetime
    duration_min: int
    total_sets: int
    exercises: list[ExerciseResponse]


class WorkoutPage(PageResponse[WorkoutResponse]):
    pass


class DashboardSummary(ApiSchema):
    duration_min: int
    total_sets: int
    days: int


class ExerciseProgressPoint(ApiSchema):
    id: int
    workout_name: str
    data: datetime
    load_kg: int
    repetitions: int


class ExerciseProgressPage(PageResponse[ExerciseProgressPoint]):
    pass
