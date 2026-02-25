"""
Authentication endpoints.

POST /auth/firebase    — Exchange Firebase ID token for JWT pair
POST /auth/refresh     — Refresh JWT using refresh token
POST /auth/logout      — Invalidate session (client clears tokens)
"""

from datetime import datetime, timezone

import structlog
from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from slowapi import Limiter
from slowapi.util import get_remote_address

from app.api.dependencies import get_current_user
from app.core.database import get_db
from app.core.config import settings
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    verify_firebase_id_token,
)
from app.models.user import User
from app.schemas.auth_schema import (
    FirebaseAuthRequest,
    RefreshTokenRequest,
    TokenResponse,
    UserResponse,
)

logger = structlog.get_logger(__name__)
router = APIRouter()
limiter = Limiter(key_func=get_remote_address)


@router.post(
    "/firebase",
    response_model=TokenResponse,
    status_code=status.HTTP_200_OK,
    summary="Exchange Firebase ID Token for JWT",
    description="Verifies a Firebase ID token from Google Sign-In and returns a JWT pair.",
)
@limiter.limit("10/minute")
async def firebase_auth(
    request: Request,
    body: FirebaseAuthRequest,
    db: AsyncSession = Depends(get_db),
) -> TokenResponse:
    """
    1. Verify Firebase ID token with Firebase Admin SDK
    2. Create/update user record in database
    3. Return JWT access + refresh tokens
    """
    try:
        # Step 1: Verify Firebase token
        firebase_claims = await verify_firebase_id_token(body.id_token)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(e),
        )

    firebase_uid = firebase_claims["uid"]
    email = firebase_claims.get("email", "")
    display_name = firebase_claims.get("name")
    photo_url = firebase_claims.get("picture")

    # Step 2: Create or update user
    result = await db.execute(select(User).where(User.id == firebase_uid))
    user = result.scalar_one_or_none()

    if user is None:
        # New user
        user = User(
            id=firebase_uid,
            email=email,
            display_name=display_name,
            photo_url=photo_url,
            last_login_at=datetime.now(timezone.utc),
        )
        db.add(user)
        logger.info("New user registered", user_id=firebase_uid, email=email)
    else:
        # Returning user — update profile from Firebase
        user.last_login_at = datetime.now(timezone.utc)
        if display_name:
            user.display_name = display_name
        if photo_url:
            user.photo_url = photo_url
        logger.info("User logged in", user_id=firebase_uid)

    await db.flush()

    # Step 3: Issue JWT tokens
    access_token = create_access_token(firebase_uid)
    refresh_token = create_refresh_token(firebase_uid)

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        token_type="bearer",
        expires_in=settings.JWT_ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.post(
    "/refresh",
    response_model=TokenResponse,
    summary="Refresh JWT Tokens",
)
@limiter.limit("30/minute")
async def refresh_tokens(
    request: Request,
    body: RefreshTokenRequest,
    db: AsyncSession = Depends(get_db),
) -> TokenResponse:
    """Exchange a valid refresh token for a new access + refresh token pair."""
    try:
        payload = decode_token(body.refresh_token)
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token",
        )

    if payload.get("type") != "refresh":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token is not a refresh token",
        )

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token claims",
        )

    # Verify user still exists and is active
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()

    if user is None or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found or deactivated",
        )

    new_access = create_access_token(user_id)
    new_refresh = create_refresh_token(user_id)

    return TokenResponse(
        access_token=new_access,
        refresh_token=new_refresh,
        token_type="bearer",
        expires_in=settings.JWT_ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.post(
    "/logout",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Logout",
    description="Client must clear tokens locally. Server is stateless for V1.",
)
async def logout(current_user: User = Depends(get_current_user)):
    """
    V1: Logout is client-side only (delete tokens from secure storage).
    In future SaaS version: add token blocklist in Redis.
    """
    logger.info("User logged out", user_id=current_user.id)
    return None
