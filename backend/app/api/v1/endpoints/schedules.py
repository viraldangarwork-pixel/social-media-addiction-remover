"""Schedule CRUD endpoints."""

import uuid
from datetime import datetime, timezone
from typing import List

import structlog
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.api.dependencies import get_current_user
from app.core.database import get_db
from app.models.schedule import Schedule, ScheduledApp
from app.models.user import User

logger = structlog.get_logger(__name__)
router = APIRouter()


# ─── Schemas (inline for brevity — move to schemas/ in production) ───────────

class ScheduledAppSchema(BaseModel):
    package_name: str
    app_name: str = ""


class ScheduleCreateRequest(BaseModel):
    name: str = Field(max_length=128)
    start_hour: int = Field(ge=0, le=23)
    start_minute: int = Field(ge=0, le=59, default=0)
    end_hour: int = Field(ge=0, le=23)
    end_minute: int = Field(ge=0, le=59, default=0)
    active_days: List[int] = Field(description="0=Mon, 6=Sun")
    blocked_packages: List[ScheduledAppSchema] = []
    is_enabled: bool = True


class ScheduleResponse(BaseModel):
    id: str
    name: str
    start_hour: int
    start_minute: int
    end_hour: int
    end_minute: int
    active_days: List[int]
    blocked_packages: List[ScheduledAppSchema]
    is_enabled: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


# ─── Endpoints ────────────────────────────────────────────────────────────────

@router.get("", response_model=List[ScheduleResponse])
async def list_schedules(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> List[ScheduleResponse]:
    """List all schedules for the authenticated user."""
    result = await db.execute(
        select(Schedule)
        .where(Schedule.user_id == current_user.id)
        .options(selectinload(Schedule.blocked_apps))
        .order_by(Schedule.created_at.desc())
    )
    schedules = result.scalars().all()

    return [
        ScheduleResponse(
            id=s.id,
            name=s.name,
            start_hour=s.start_hour,
            start_minute=s.start_minute,
            end_hour=s.end_hour,
            end_minute=s.end_minute,
            active_days=s.active_days,
            blocked_packages=[
                ScheduledAppSchema(
                    package_name=a.package_name,
                    app_name=a.app_name,
                )
                for a in s.blocked_apps
            ],
            is_enabled=s.is_enabled,
            created_at=s.created_at,
            updated_at=s.updated_at,
        )
        for s in schedules
    ]


@router.post("", response_model=ScheduleResponse, status_code=status.HTTP_201_CREATED)
async def create_schedule(
    body: ScheduleCreateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> ScheduleResponse:
    """Create a new blocking schedule."""
    # Validate active_days
    if not body.active_days or any(d < 0 or d > 6 for d in body.active_days):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="active_days must be between 0 (Mon) and 6 (Sun)",
        )

    schedule = Schedule(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        name=body.name,
        start_hour=body.start_hour,
        start_minute=body.start_minute,
        end_hour=body.end_hour,
        end_minute=body.end_minute,
        active_days=body.active_days,
        is_enabled=body.is_enabled,
    )
    db.add(schedule)
    await db.flush()

    # Add blocked apps
    for app in body.blocked_packages:
        db.add(ScheduledApp(
            id=str(uuid.uuid4()),
            schedule_id=schedule.id,
            package_name=app.package_name,
            app_name=app.app_name,
        ))

    await db.flush()

    logger.info(
        "Schedule created",
        schedule_id=schedule.id,
        user_id=current_user.id,
        name=body.name,
    )

    return ScheduleResponse(
        id=schedule.id,
        name=schedule.name,
        start_hour=schedule.start_hour,
        start_minute=schedule.start_minute,
        end_hour=schedule.end_hour,
        end_minute=schedule.end_minute,
        active_days=schedule.active_days,
        blocked_packages=[
            ScheduledAppSchema(
                package_name=a.package_name,
                app_name=a.app_name,
            )
            for a in await _get_apps(schedule.id, db)
        ],
        is_enabled=schedule.is_enabled,
        created_at=schedule.created_at,
        updated_at=schedule.updated_at,
    )


@router.delete("/{schedule_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_schedule(
    schedule_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> None:
    """Delete a schedule. Cascades to all associated ScheduledApp records."""
    result = await db.execute(
        select(Schedule).where(
            Schedule.id == schedule_id,
            Schedule.user_id == current_user.id,
        )
    )
    schedule = result.scalar_one_or_none()

    if schedule is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Schedule not found")

    await db.delete(schedule)
    logger.info("Schedule deleted", schedule_id=schedule_id, user_id=current_user.id)
    return None


@router.patch("/{schedule_id}/toggle", response_model=ScheduleResponse)
async def toggle_schedule(
    schedule_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> ScheduleResponse:
    """Enable or disable a schedule."""
    result = await db.execute(
        select(Schedule)
        .where(Schedule.id == schedule_id, Schedule.user_id == current_user.id)
        .options(selectinload(Schedule.blocked_apps))
    )
    schedule = result.scalar_one_or_none()

    if schedule is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Schedule not found")

    schedule.is_enabled = not schedule.is_enabled
    await db.flush()

    return ScheduleResponse(
        id=schedule.id,
        name=schedule.name,
        start_hour=schedule.start_hour,
        start_minute=schedule.start_minute,
        end_hour=schedule.end_hour,
        end_minute=schedule.end_minute,
        active_days=schedule.active_days,
        blocked_packages=[
            ScheduledAppSchema(package_name=a.package_name, app_name=a.app_name)
            for a in schedule.blocked_apps
        ],
        is_enabled=schedule.is_enabled,
        created_at=schedule.created_at,
        updated_at=schedule.updated_at,
    )


async def _get_apps(schedule_id: str, db: AsyncSession) -> List[ScheduledApp]:
    result = await db.execute(
        select(ScheduledApp).where(ScheduledApp.schedule_id == schedule_id)
    )
    return result.scalars().all()
