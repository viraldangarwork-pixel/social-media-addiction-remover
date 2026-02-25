"""Initial schema — FocusShield V1

Creates all tables:
  - app_config      (feature flags — singleton)
  - users           (registered users)
  - schedules       (blocking schedules)
  - scheduled_apps  (apps assigned to each schedule)
  - focus_sessions  (recorded focus sessions)
  - usage_overrides (emergency override log)

Revision ID: 001
Revises: None
Create Date: 2024-01-01 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# ─── Migration metadata ───────────────────────────────────────────────────────

revision = "001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    """Create all tables and seed app_config with V1 defaults."""

    # ─── app_config ─────────────────────────────────────────────────────────
    op.create_table(
        "app_config",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column(
            "enable_saas_mode",
            sa.Boolean(),
            nullable=False,
            server_default="FALSE",
            comment="Activates SaaS organization features when true",
        ),
        sa.Column(
            "enable_payments",
            sa.Boolean(),
            nullable=False,
            server_default="FALSE",
            comment="Activates in-app purchases when true",
        ),
        sa.Column(
            "enable_advanced_analytics",
            sa.Boolean(),
            nullable=False,
            server_default="FALSE",
        ),
        sa.Column(
            "enable_remote_policy",
            sa.Boolean(),
            nullable=False,
            server_default="FALSE",
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
    )

    # Seed the singleton config row with V1 defaults (all false)
    op.execute(
        """
        INSERT INTO app_config (id, enable_saas_mode, enable_payments,
                                 enable_advanced_analytics, enable_remote_policy)
        VALUES (1, FALSE, FALSE, FALSE, FALSE)
        ON CONFLICT (id) DO NOTHING;
        """
    )

    # ─── users ──────────────────────────────────────────────────────────────
    op.create_table(
        "users",
        sa.Column("id", sa.String(128), primary_key=True, comment="Firebase UID"),
        sa.Column("email", sa.String(320), nullable=False, unique=True),
        sa.Column("display_name", sa.String(128), nullable=True),
        sa.Column("photo_url", sa.Text(), nullable=True),
        sa.Column("biometric_enabled", sa.Boolean(), nullable=False, server_default="FALSE"),
        sa.Column("pin_enabled", sa.Boolean(), nullable=False, server_default="FALSE"),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default="TRUE"),
        sa.Column("gdpr_consent_given", sa.Boolean(), nullable=False, server_default="FALSE"),
        sa.Column("gdpr_consent_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
        sa.Column("last_login_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index("ix_users_email", "users", ["email"])

    # ─── schedules ──────────────────────────────────────────────────────────
    op.create_table(
        "schedules",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "user_id",
            sa.String(128),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
            index=True,
        ),
        sa.Column("name", sa.String(128), nullable=False),
        sa.Column("start_hour", sa.Integer(), nullable=False),
        sa.Column("start_minute", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("end_hour", sa.Integer(), nullable=False),
        sa.Column("end_minute", sa.Integer(), nullable=False, server_default="0"),
        sa.Column(
            "active_days",
            postgresql.ARRAY(sa.Integer()),
            nullable=False,
            server_default="{}",
            comment="0=Mon, 1=Tue, ..., 6=Sun",
        ),
        sa.Column("is_enabled", sa.Boolean(), nullable=False, server_default="TRUE"),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
    )
    op.create_index("ix_schedules_user_id", "schedules", ["user_id"])

    # ─── scheduled_apps ─────────────────────────────────────────────────────
    op.create_table(
        "scheduled_apps",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "schedule_id",
            sa.String(36),
            sa.ForeignKey("schedules.id", ondelete="CASCADE"),
            nullable=False,
            index=True,
        ),
        sa.Column("package_name", sa.String(256), nullable=False),
        sa.Column("app_name", sa.String(128), nullable=False, server_default=""),
    )
    op.create_index("ix_scheduled_apps_schedule_id", "scheduled_apps", ["schedule_id"])

    # ─── focus_sessions ─────────────────────────────────────────────────────
    op.create_table(
        "focus_sessions",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "user_id",
            sa.String(128),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
            index=True,
        ),
        sa.Column(
            "schedule_id",
            sa.String(36),
            sa.ForeignKey("schedules.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("blocked_minutes", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("apps_blocked_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("overrides_used", sa.Integer(), nullable=False, server_default="0"),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
    )
    op.create_index("ix_focus_sessions_user_id", "focus_sessions", ["user_id"])
    op.create_index("ix_focus_sessions_started_at", "focus_sessions", ["started_at"])

    # ─── usage_overrides ────────────────────────────────────────────────────
    op.create_table(
        "usage_overrides",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "user_id",
            sa.String(128),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
            index=True,
        ),
        sa.Column("package_name", sa.String(256), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("was_cancelled_early", sa.Boolean(), nullable=False, server_default="FALSE"),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("NOW()"),
        ),
    )


def downgrade() -> None:
    """Drop all tables in reverse dependency order."""
    op.drop_table("usage_overrides")
    op.drop_table("focus_sessions")
    op.drop_table("scheduled_apps")
    op.drop_table("schedules")
    op.drop_table("users")
    op.drop_table("app_config")
