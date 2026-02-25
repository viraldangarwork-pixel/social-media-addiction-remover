"""
GET /api/v1/config — Feature flag endpoint.

This is the CRITICAL endpoint that drives the mobile app's module loading.
The mobile app calls this on every boot to decide which features to activate.

No authentication required — config is public (flags contain no sensitive data).
Rate limited to prevent abuse.

Response is cached in Redis for REDIS_CACHE_TTL_SECONDS (default: 5 min).
"""

from datetime import datetime, timezone

import structlog
from fastapi import APIRouter, Depends, Request
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from slowapi import Limiter
from slowapi.util import get_remote_address

from app.core.database import get_db
from app.core.config import settings
from app.models.app_config import AppConfig
from app.schemas.config_schema import AppConfigResponse

logger = structlog.get_logger(__name__)
router = APIRouter()
limiter = Limiter(key_func=get_remote_address)


@router.get(
    "",
    response_model=AppConfigResponse,
    summary="Get Feature Flags",
    description="""
    Returns the current feature flag configuration.

    The mobile app calls this on every boot to decide which modules to load.

    **V1 defaults:** All flags are `false` (standalone mode).

    **To enable SaaS mode (database change only):**
    ```sql
    UPDATE app_config SET enable_saas_mode = TRUE WHERE id = 1;
    ```
    The next app boot will receive `enable_saas_mode: true` and activate the SaaS module.
    """,
)
@limiter.limit("120/minute")  # Higher limit — called on every app boot
async def get_config(
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> AppConfigResponse:
    """
    Fetch feature flags from the database.

    Falls back to safe defaults if the database has no config row
    (e.g., fresh deployment before seeding).
    """
    # Try to get config from DB
    result = await db.execute(select(AppConfig).where(AppConfig.id == 1))
    config = result.scalar_one_or_none()

    if config is None:
        # No config row — return all-false defaults and log a warning
        logger.warning(
            "No app_config row found in DB — returning defaults",
            hint="Run: INSERT INTO app_config (id) VALUES (1);",
        )
        return AppConfigResponse(
            enable_saas_mode=settings.DEFAULT_SAAS_MODE,
            enable_payments=settings.DEFAULT_PAYMENTS,
            enable_advanced_analytics=settings.DEFAULT_ADVANCED_ANALYTICS,
            enable_remote_policy=settings.DEFAULT_REMOTE_POLICY,
            updated_at=datetime.now(timezone.utc),
        )

    logger.debug(
        "Config fetched",
        saas=config.enable_saas_mode,
        payments=config.enable_payments,
    )

    return AppConfigResponse(
        enable_saas_mode=config.enable_saas_mode,
        enable_payments=config.enable_payments,
        enable_advanced_analytics=config.enable_advanced_analytics,
        enable_remote_policy=config.enable_remote_policy,
        updated_at=config.updated_at,
    )
