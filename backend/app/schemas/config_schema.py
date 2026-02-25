"""Pydantic schemas for the /config endpoint."""

from datetime import datetime
from pydantic import BaseModel, Field


class AppConfigResponse(BaseModel):
    """
    Response schema for GET /api/v1/config

    Returned to mobile app on boot. Mobile app uses these flags to
    conditionally load feature modules.

    V1 defaults: all flags are False.
    SaaS activation: set enable_saas_mode=True in the app_config table.
    """

    enable_saas_mode: bool = Field(
        default=False,
        description="When true, SaaS organization features are available",
        examples=[False],
    )

    enable_payments: bool = Field(
        default=False,
        description="When true, in-app subscription purchasing is available",
        examples=[False],
    )

    enable_advanced_analytics: bool = Field(
        default=False,
        description="When true, advanced usage analytics are available",
        examples=[False],
    )

    enable_remote_policy: bool = Field(
        default=False,
        description="When true, admins can push blocking policies to devices",
        examples=[False],
    )

    updated_at: datetime = Field(
        description="Timestamp of the last config update",
    )

    class Config:
        json_schema_extra = {
            "example": {
                "enable_saas_mode": False,
                "enable_payments": False,
                "enable_advanced_analytics": False,
                "enable_remote_policy": False,
                "updated_at": "2024-01-15T10:30:00Z",
            }
        }
