"""User profile management endpoints."""

import structlog
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_current_user
from app.core.database import get_db
from app.models.user import User
from app.schemas.auth_schema import UpdateUserRequest, UserResponse

logger = structlog.get_logger(__name__)
router = APIRouter()


@router.get(
    "/me",
    response_model=UserResponse,
    summary="Get Current User Profile",
)
async def get_me(current_user: User = Depends(get_current_user)) -> UserResponse:
    """Returns the authenticated user's profile."""
    return UserResponse.model_validate(current_user)


@router.patch(
    "/me",
    response_model=UserResponse,
    summary="Update User Profile",
)
async def update_me(
    body: UpdateUserRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> UserResponse:
    """Update the authenticated user's profile preferences."""
    if body.biometric_enabled is not None:
        current_user.biometric_enabled = body.biometric_enabled

    if body.pin_enabled is not None:
        current_user.pin_enabled = body.pin_enabled

    if body.display_name is not None:
        current_user.display_name = body.display_name

    db.add(current_user)
    await db.flush()

    logger.info("User profile updated", user_id=current_user.id)
    return UserResponse.model_validate(current_user)


@router.delete(
    "/me",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete Account (GDPR Right to Erasure)",
)
async def delete_me(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> None:
    """
    Permanently delete the user account and all associated data.
    Complies with GDPR Article 17 (Right to Erasure).
    Cascades to: schedules, focus_sessions, usage_overrides.
    """
    user_id = current_user.id
    await db.delete(current_user)
    await db.flush()
    logger.info("User account deleted (GDPR erasure)", user_id=user_id)
    return None
