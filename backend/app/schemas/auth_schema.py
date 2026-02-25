"""Pydantic schemas for authentication endpoints."""

from datetime import datetime
from typing import Optional
from pydantic import BaseModel, EmailStr, Field


class FirebaseAuthRequest(BaseModel):
    """Request body for POST /auth/firebase — exchange Firebase token for JWT."""
    id_token: str = Field(
        description="Firebase ID token from the mobile app after Google Sign-In",
        min_length=1,
    )


class TokenResponse(BaseModel):
    """JWT token pair returned after successful authentication."""
    access_token: str = Field(description="Short-lived JWT (15 min)")
    refresh_token: str = Field(description="Long-lived refresh JWT (7 days)")
    token_type: str = Field(default="bearer")
    expires_in: int = Field(description="Access token lifetime in seconds")


class RefreshTokenRequest(BaseModel):
    """Request body for POST /auth/refresh."""
    refresh_token: str


class UserResponse(BaseModel):
    """User profile returned from authenticated endpoints."""
    id: str
    email: EmailStr
    display_name: Optional[str] = None
    photo_url: Optional[str] = None
    biometric_enabled: bool = False
    pin_enabled: bool = False
    created_at: datetime

    class Config:
        from_attributes = True


class UpdateUserRequest(BaseModel):
    """Request body for PATCH /users/me."""
    biometric_enabled: Optional[bool] = None
    pin_enabled: Optional[bool] = None
    display_name: Optional[str] = Field(None, max_length=128)
