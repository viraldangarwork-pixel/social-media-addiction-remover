"""Focus session tracking endpoints."""

from datetime import datetime, timezone
from typing import List, Optional
import uuid

import structlog
from fastapi import APIRouter, Depends, status
from pydantic import BaseModel
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_current_user
from app.core.database import get_db
from app.models.focus_session import FocusSession
from app.models.user import User

logger = structlog.get_logger(__name__)
router = APIRouter()


class SessionCreateRequest(BaseModel):
    schedule_id: Optional[str] = None
    started_at: datetime
    ended_at: datetime
    blocked_minutes: int
    apps_blocked_count: int
    overrides_used: int = 0


class SessionResponse(BaseModel):
    id: str
    schedule_id: Optional[str]
    started_at: datetime
    ended_at: Optional[datetime]
    blocked_minutes: int
    apps_blocked_count: int
    overrides_used: int
    created_at: datetime

    class Config:
        from_attributes = True


class DashboardStatsResponse(BaseModel):
    """Stats for the dashboard today card."""
    today_blocked_minutes: int
    today_apps_blocked_count: int
    today_overrides_used: int
    current_streak_days: int
    total_blocked_hours: float


@router.post("", response_model=SessionResponse, status_code=status.HTTP_201_CREATED)
async def record_session(
    body: SessionCreateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> SessionResponse:
    """Record a completed focus session from the mobile app."""
    session = FocusSession(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        schedule_id=body.schedule_id,
        started_at=body.started_at,
        ended_at=body.ended_at,
        blocked_minutes=body.blocked_minutes,
        apps_blocked_count=body.apps_blocked_count,
        overrides_used=body.overrides_used,
    )
    db.add(session)
    await db.flush()

    logger.info(
        "Focus session recorded",
        user_id=current_user.id,
        minutes=body.blocked_minutes,
    )

    return SessionResponse.model_validate(session)


@router.get("/stats", response_model=DashboardStatsResponse)
async def get_dashboard_stats(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> DashboardStatsResponse:
    """
    Returns aggregated focus stats for the dashboard.
    Used for: today's blocked time, streak counter, weekly chart.
    """
    today = datetime.now(timezone.utc).date()

    # Today's stats
    today_result = await db.execute(
        select(
            func.coalesce(func.sum(FocusSession.blocked_minutes), 0),
            func.coalesce(func.sum(FocusSession.apps_blocked_count), 0),
            func.coalesce(func.sum(FocusSession.overrides_used), 0),
        ).where(
            FocusSession.user_id == current_user.id,
            func.date(FocusSession.started_at) == today,
        )
    )
    today_mins, today_apps, today_overrides = today_result.one()

    # Total blocked hours (all time)
    total_result = await db.execute(
        select(func.coalesce(func.sum(FocusSession.blocked_minutes), 0)).where(
            FocusSession.user_id == current_user.id
        )
    )
    total_mins = total_result.scalar() or 0

    # Streak calculation (simplified — count consecutive days with sessions)
    streak = await _calculate_streak(current_user.id, db)

    return DashboardStatsResponse(
        today_blocked_minutes=int(today_mins),
        today_apps_blocked_count=int(today_apps),
        today_overrides_used=int(today_overrides),
        current_streak_days=streak,
        total_blocked_hours=round(total_mins / 60, 1),
    )


async def _calculate_streak(user_id: str, db: AsyncSession) -> int:
    """
    Calculate consecutive focus days.
    A day counts if user had at least 60 minutes blocked (configurable).
    """
    MIN_MINUTES_FOR_STREAK = 60

    result = await db.execute(
        select(
            func.date(FocusSession.started_at).label("day"),
            func.sum(FocusSession.blocked_minutes).label("total_mins"),
        )
        .where(FocusSession.user_id == user_id)
        .group_by(func.date(FocusSession.started_at))
        .order_by(func.date(FocusSession.started_at).desc())
    )

    rows = result.all()
    if not rows:
        return 0

    streak = 0
    today = datetime.now(timezone.utc).date()

    for i, row in enumerate(rows):
        day = row.day
        total_mins = row.total_mins or 0

        expected_day = today - __import__("datetime").timedelta(days=i)
        if day != expected_day:
            break
        if total_mins < MIN_MINUTES_FOR_STREAK:
            break
        streak += 1

    return streak
