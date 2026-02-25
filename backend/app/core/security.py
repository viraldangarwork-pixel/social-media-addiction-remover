"""
JWT security utilities for FocusShield backend.
- Access tokens (15 min) for API calls
- Refresh tokens (7 days) for token renewal
- Firebase ID token verification for Google Sign-In
"""

from datetime import datetime, timedelta, timezone
from typing import Optional

import firebase_admin
from firebase_admin import auth as firebase_auth, credentials
from jose import JWTError, jwt
from passlib.context import CryptContext

from app.core.config import settings

# ─── Password Hashing ─────────────────────────────────────────────────────────

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def hash_password(password: str) -> str:
    return pwd_context.hash(password)


def verify_password(plain_password: str, hashed_password: str) -> bool:
    return pwd_context.verify(plain_password, hashed_password)


# ─── JWT Tokens ───────────────────────────────────────────────────────────────

def create_access_token(user_id: str, extra_claims: dict | None = None) -> str:
    """
    Create a short-lived JWT access token.
    Expires in JWT_ACCESS_TOKEN_EXPIRE_MINUTES minutes (default: 15).
    """
    expire = datetime.now(tz=timezone.utc) + timedelta(
        minutes=settings.JWT_ACCESS_TOKEN_EXPIRE_MINUTES
    )
    payload = {
        "sub": user_id,
        "type": "access",
        "iat": datetime.now(tz=timezone.utc),
        "exp": expire,
    }
    if extra_claims:
        payload.update(extra_claims)

    return jwt.encode(payload, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)


def create_refresh_token(user_id: str) -> str:
    """
    Create a long-lived JWT refresh token.
    Expires in JWT_REFRESH_TOKEN_EXPIRE_DAYS days (default: 7).
    """
    expire = datetime.now(tz=timezone.utc) + timedelta(
        days=settings.JWT_REFRESH_TOKEN_EXPIRE_DAYS
    )
    payload = {
        "sub": user_id,
        "type": "refresh",
        "iat": datetime.now(tz=timezone.utc),
        "exp": expire,
    }

    return jwt.encode(payload, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)


def decode_token(token: str) -> dict:
    """
    Decode and validate a JWT token.
    Raises JWTError if token is invalid or expired.
    """
    return jwt.decode(
        token,
        settings.JWT_SECRET_KEY,
        algorithms=[settings.JWT_ALGORITHM],
    )


def get_user_id_from_token(token: str) -> Optional[str]:
    """Extract user ID from token without raising on failure."""
    try:
        payload = decode_token(token)
        return payload.get("sub")
    except JWTError:
        return None


# ─── Firebase Admin ───────────────────────────────────────────────────────────

_firebase_initialized = False


def init_firebase():
    """Initialize Firebase Admin SDK (called once at startup)."""
    global _firebase_initialized
    if _firebase_initialized:
        return

    if not settings.FIREBASE_PROJECT_ID:
        import structlog
        structlog.get_logger().warning(
            "Firebase not configured — Google Sign-In verification will fail"
        )
        return

    cred = credentials.Certificate({
        "type": "service_account",
        "project_id": settings.FIREBASE_PROJECT_ID,
        "private_key_id": settings.FIREBASE_PRIVATE_KEY_ID,
        "private_key": settings.FIREBASE_PRIVATE_KEY.replace("\\n", "\n"),
        "client_email": settings.FIREBASE_CLIENT_EMAIL,
        "auth_uri": "https://accounts.google.com/o/oauth2/auth",
        "token_uri": "https://oauth2.googleapis.com/token",
    })

    firebase_admin.initialize_app(cred)
    _firebase_initialized = True


async def verify_firebase_id_token(id_token: str) -> dict:
    """
    Verify a Firebase ID token sent from the mobile app.
    Returns the decoded token claims (uid, email, etc.) on success.
    Raises ValueError on invalid token.
    """
    try:
        decoded = firebase_auth.verify_id_token(id_token)
        return decoded
    except firebase_auth.InvalidIdTokenError as e:
        raise ValueError(f"Invalid Firebase ID token: {e}")
    except firebase_auth.ExpiredIdTokenError:
        raise ValueError("Firebase ID token has expired")
    except Exception as e:
        raise ValueError(f"Firebase token verification failed: {e}")
