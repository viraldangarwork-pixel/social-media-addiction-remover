"""
API v1 router — aggregates all feature routers.

Route structure:
  /api/v1/config        Feature flags (no auth required)
  /api/v1/auth/...      Authentication endpoints
  /api/v1/users/...     User profile management
  /api/v1/schedules/... Schedule CRUD
  /api/v1/sessions/...  Focus session tracking
"""

from fastapi import APIRouter

from app.api.v1.endpoints import config, auth, users, schedules, sessions

api_router = APIRouter()

# ─── Public endpoints (no authentication required) ────────────────────────────

api_router.include_router(
    config.router,
    prefix="/config",
    tags=["Config"],
)

api_router.include_router(
    auth.router,
    prefix="/auth",
    tags=["Authentication"],
)

# ─── Protected endpoints (JWT required) ──────────────────────────────────────

api_router.include_router(
    users.router,
    prefix="/users",
    tags=["Users"],
)

api_router.include_router(
    schedules.router,
    prefix="/schedules",
    tags=["Schedules"],
)

api_router.include_router(
    sessions.router,
    prefix="/sessions",
    tags=["Focus Sessions"],
)
