from pydantic import Field, field_validator

from app.schemas.common import ApiSchema


class LoginRequest(ApiSchema):
    username: str = Field(min_length=1, max_length=80)
    password: str = Field(min_length=1, max_length=256)

    @field_validator("username")
    @classmethod
    def normalize_username(cls, value: str) -> str:
        normalized = value.strip()
        if not normalized:
            raise ValueError("O nome não pode ficar vazio.")
        return normalized


class UserResponse(ApiSchema):
    id: int
    username: str
    is_guest: bool


class TokenResponse(ApiSchema):
    access_token: str
    token_type: str = "bearer"
    user: UserResponse
