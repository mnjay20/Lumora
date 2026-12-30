from pydantic import BaseModel, EmailStr, Field
from datetime import datetime



class RegisterRequest(BaseModel):

    username: str = Field(
        min_length=3,
        max_length=30
    )

    email: EmailStr

    password: str = Field(
        min_length=8,
        max_length=128
    )


class LoginRequest(BaseModel):

    email: EmailStr

    password: str = Field(
        min_length=1,
        max_length=128
    )

class RefreshTokenRequest(BaseModel):

    refresh_token: str = Field(
        min_length=1,
        max_length=512
    )

class PlayerMeData(BaseModel):
    player_id: str
    username: str
    email: EmailStr
    email_verified: bool
    account_status: str
    created_at: datetime


class PlayerMeResponse(BaseModel):
    success: bool
    player: PlayerMeData


