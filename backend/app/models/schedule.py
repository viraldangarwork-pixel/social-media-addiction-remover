"""Blocking schedule models."""

import uuid
from datetime import datetime, timezone
from typing import List

from sqlalchemy import (
    Boolean, DateTime, ForeignKey, Integer, String, Time, ARRAY
)
from sqlalchemy.dialects.postgresql import UUID, ARRAY as PG_ARRAY
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class Schedule(Base):
    """
    A blocking rule defining which apps to block during what times.
    Example: Block Instagram and TikTok from 9AM–6PM on Mon–Fri.
    """

    __tablename__ = "schedules"

    id: Mapped[str] = mapped_column(
        String(36),
        primary_key=True,
        default=lambda: str(uuid.uuid4()),
    )

    user_id: Mapped[str] = mapped_column(
        String(128),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    name: Mapped[str] = mapped_column(String(128), nullable=False)

    # Time range (stored as integers for simplicity — hour and minute)
    start_hour: Mapped[int] = mapped_column(Integer, nullable=False)
    start_minute: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    end_hour: Mapped[int] = mapped_column(Integer, nullable=False)
    end_minute: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    # Active days: JSON array of integers (0=Mon, 1=Tue, ..., 6=Sun)
    # Stored as PostgreSQL integer array
    active_days: Mapped[List[int]] = mapped_column(
        PG_ARRAY(Integer),
        nullable=False,
        default=list,
        comment="0=Mon, 1=Tue, 2=Wed, 3=Thu, 4=Fri, 5=Sat, 6=Sun",
    )

    is_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    # ─── Relationships ────────────────────────────────────────────────────────
    user: Mapped["User"] = relationship(back_populates="schedules")  # noqa: F821
    blocked_apps: Mapped[List["ScheduledApp"]] = relationship(
        back_populates="schedule",
        cascade="all, delete-orphan",
    )

    def __repr__(self) -> str:
        return f"Schedule(name={self.name!r}, user={self.user_id!r})"


class ScheduledApp(Base):
    """
    Maps a package name to a schedule.
    Many-to-many between schedules and app package names.
    """

    __tablename__ = "scheduled_apps"

    id: Mapped[str] = mapped_column(
        String(36),
        primary_key=True,
        default=lambda: str(uuid.uuid4()),
    )

    schedule_id: Mapped[str] = mapped_column(
        String(36),
        ForeignKey("schedules.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    # e.g., com.instagram.android, com.twitter.android
    package_name: Mapped[str] = mapped_column(String(256), nullable=False)

    # Human-readable name for display
    app_name: Mapped[str] = mapped_column(String(128), nullable=False, default="")

    schedule: Mapped["Schedule"] = relationship(back_populates="blocked_apps")

    def __repr__(self) -> str:
        return f"ScheduledApp(package={self.package_name!r})"
