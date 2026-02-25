"""
app_config table — stores global feature flags for the application.

V1: All flags default to False.
To enable SaaS mode in future: UPDATE app_config SET enable_saas_mode = TRUE WHERE id = 1;
"""

from datetime import datetime, timezone

from sqlalchemy import Boolean, DateTime, Integer
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class AppConfig(Base):
    """
    Global application configuration / feature flags.

    There is exactly ONE row in this table (singleton pattern).
    The mobile app fetches this via GET /api/v1/config on boot.

    ┌──────────────────────────────────────────────────────────────────────┐
    │                    Feature Flag System                                │
    │                                                                      │
    │  enable_saas_mode = FALSE  →  Standalone app (V1 default)            │
    │  enable_saas_mode = TRUE   →  SaaS features activate on next boot    │
    │                                                                      │
    │  To activate SaaS:                                                   │
    │  UPDATE app_config SET enable_saas_mode = TRUE WHERE id = 1;         │
    └──────────────────────────────────────────────────────────────────────┘
    """

    __tablename__ = "app_config"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, default=1)

    # ─── Core Feature Flags ──────────────────────────────────────────────────

    # When true: Multi-tenant SaaS features become available
    enable_saas_mode: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        comment="Activates SaaS organization features when true",
    )

    # When true: Stripe payment flows and subscription management enabled
    enable_payments: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        comment="Activates in-app purchases and subscription billing when true",
    )

    # When true: Advanced analytics dashboard available to users
    enable_advanced_analytics: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        comment="Activates detailed usage analytics and reports when true",
    )

    # When true: Admins can push blocking rules to managed devices
    enable_remote_policy: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        comment="Activates remote policy push from admin dashboard when true",
    )

    # ─── Timestamps ──────────────────────────────────────────────────────────

    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    def __repr__(self) -> str:
        return (
            f"AppConfig(saas={self.enable_saas_mode}, "
            f"payments={self.enable_payments})"
        )
