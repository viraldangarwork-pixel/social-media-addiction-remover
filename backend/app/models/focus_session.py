"""Focus session and usage override models."""

import uuid
from datetime import datetime, timezone
from typing import Optional

from sqlalchemy import DateTime, ForeignKey, Integer, String, Boolean
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class FocusSession(Base):
    """
    Records each completed focus session for streak and analytics tracking.
    A "session" is the period when a schedule was active and blocking occurred.
    """

    __tablename__ = "focus_sessions"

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

    schedule_id: Mapped[Optional[str]] = mapped_column(
        String(36),
        ForeignKey("schedules.id", ondelete="SET NULL"),
        nullable=True,
    )

    # When the session started and ended
    started_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    ended_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True), nullable=True
    )

    # Total minutes blocked (calculated from ended_at - started_at)
    blocked_minutes: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    # How many apps were blocked during this session
    apps_blocked_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    # How many override requests were used during this session
    overrides_used: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )

    # Relationships
    user: Mapped["User"] = relationship(back_populates="focus_sessions")  # noqa: F821

    def __repr__(self) -> str:
        return f"FocusSession(user={self.user_id!r}, mins={self.blocked_minutes})"


class UsageOverride(Base):
    """
    Tracks each emergency override usage.
    Users get a limited number per day (default: 3, each for 5 minutes).
    """

    __tablename__ = "usage_overrides"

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

    # Which app was overridden
    package_name: Mapped[str] = mapped_column(String(256), nullable=False)

    # When override started and ended
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)

    # Was the override used or did it expire?
    was_cancelled_early: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
    )
