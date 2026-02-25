# 🗄️ FocusShield Database Schema

## PostgreSQL Schema — Complete Reference

---

## Tables Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                    FocusShield Database Schema                       │
│                                                                     │
│  ┌───────────┐         ┌─────────────┐        ┌──────────────────┐ │
│  │ app_config │         │    users    │        │  focus_sessions  │ │
│  │ (1 row)   │         │             │        │                  │ │
│  └───────────┘         └──────┬──────┘        └──────────────────┘ │
│                               │                         ▲           │
│                    ┌──────────┴──────────┐              │           │
│                    │                     │              │           │
│              ┌─────▼──────┐    ┌─────────┴──────┐      │           │
│              │  schedules  │    │ usage_overrides│      │           │
│              └─────┬──────┘    └────────────────┘      │           │
│                    │                                    │           │
│             ┌──────▼──────┐                            │           │
│             │ scheduled_  │                            │           │
│             │    apps     │                            │           │
│             └─────────────┘                            │           │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Table: `app_config`

Singleton table (exactly 1 row). Drives the feature flag system.

```sql
CREATE TABLE app_config (
    id                       INTEGER      PRIMARY KEY DEFAULT 1,
    enable_saas_mode         BOOLEAN      NOT NULL DEFAULT FALSE,
    enable_payments          BOOLEAN      NOT NULL DEFAULT FALSE,
    enable_advanced_analytics BOOLEAN     NOT NULL DEFAULT FALSE,
    enable_remote_policy     BOOLEAN      NOT NULL DEFAULT FALSE,
    updated_at               TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Seed with V1 defaults
INSERT INTO app_config (id) VALUES (1) ON CONFLICT DO NOTHING;
```

### Activating SaaS Mode
```sql
-- Single command to activate SaaS mode (no app release needed)
UPDATE app_config
SET enable_saas_mode = TRUE,
    updated_at = NOW()
WHERE id = 1;
```

---

## Table: `users`

```sql
CREATE TABLE users (
    id                  VARCHAR(128)  PRIMARY KEY,  -- Firebase UID
    email               VARCHAR(320)  NOT NULL UNIQUE,
    display_name        VARCHAR(128)  NULL,
    photo_url           TEXT          NULL,
    biometric_enabled   BOOLEAN       NOT NULL DEFAULT FALSE,
    pin_enabled         BOOLEAN       NOT NULL DEFAULT FALSE,
    is_active           BOOLEAN       NOT NULL DEFAULT TRUE,
    gdpr_consent_given  BOOLEAN       NOT NULL DEFAULT FALSE,
    gdpr_consent_at     TIMESTAMPTZ   NULL,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    last_login_at       TIMESTAMPTZ   NULL
);

CREATE INDEX ix_users_email ON users(email);
```

---

## Table: `schedules`

```sql
CREATE TABLE schedules (
    id            VARCHAR(36)    PRIMARY KEY,  -- UUID
    user_id       VARCHAR(128)   NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name          VARCHAR(128)   NOT NULL,
    start_hour    INTEGER        NOT NULL CHECK (start_hour BETWEEN 0 AND 23),
    start_minute  INTEGER        NOT NULL DEFAULT 0 CHECK (start_minute BETWEEN 0 AND 59),
    end_hour      INTEGER        NOT NULL CHECK (end_hour BETWEEN 0 AND 23),
    end_minute    INTEGER        NOT NULL DEFAULT 0 CHECK (end_minute BETWEEN 0 AND 59),
    active_days   INTEGER[]      NOT NULL DEFAULT '{}',  -- 0=Mon, 1=Tue, ..., 6=Sun
    is_enabled    BOOLEAN        NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

CREATE INDEX ix_schedules_user_id ON schedules(user_id);
```

### Example Data
```sql
INSERT INTO schedules (id, user_id, name, start_hour, end_hour, active_days, is_enabled)
VALUES (
    gen_random_uuid()::text,
    'firebase_uid_here',
    'Work Hours',
    9,    -- 9 AM
    18,   -- 6 PM
    ARRAY[0,1,2,3,4],  -- Mon–Fri
    TRUE
);
```

---

## Table: `scheduled_apps`

```sql
CREATE TABLE scheduled_apps (
    id            VARCHAR(36)   PRIMARY KEY,  -- UUID
    schedule_id   VARCHAR(36)   NOT NULL REFERENCES schedules(id) ON DELETE CASCADE,
    package_name  VARCHAR(256)  NOT NULL,     -- e.g., com.instagram.android
    app_name      VARCHAR(128)  NOT NULL DEFAULT ''
);

CREATE INDEX ix_scheduled_apps_schedule_id ON scheduled_apps(schedule_id);
```

---

## Table: `focus_sessions`

```sql
CREATE TABLE focus_sessions (
    id                  VARCHAR(36)   PRIMARY KEY,
    user_id             VARCHAR(128)  NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    schedule_id         VARCHAR(36)   NULL REFERENCES schedules(id) ON DELETE SET NULL,
    started_at          TIMESTAMPTZ   NOT NULL,
    ended_at            TIMESTAMPTZ   NULL,
    blocked_minutes     INTEGER       NOT NULL DEFAULT 0,
    apps_blocked_count  INTEGER       NOT NULL DEFAULT 0,
    overrides_used      INTEGER       NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX ix_focus_sessions_user_id ON focus_sessions(user_id);
CREATE INDEX ix_focus_sessions_started_at ON focus_sessions(started_at);
```

---

## Table: `usage_overrides`

```sql
CREATE TABLE usage_overrides (
    id                   VARCHAR(36)   PRIMARY KEY,
    user_id              VARCHAR(128)  NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    package_name         VARCHAR(256)  NOT NULL,
    started_at           TIMESTAMPTZ   NOT NULL,
    expires_at           TIMESTAMPTZ   NOT NULL,
    was_cancelled_early  BOOLEAN       NOT NULL DEFAULT FALSE,
    created_at           TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX ix_usage_overrides_user_id ON usage_overrides(user_id);
```

---

## Useful Queries

### Today's focus stats for a user
```sql
SELECT
    COALESCE(SUM(blocked_minutes), 0) AS today_minutes,
    COALESCE(SUM(apps_blocked_count), 0) AS today_apps,
    COALESCE(SUM(overrides_used), 0) AS today_overrides
FROM focus_sessions
WHERE user_id = 'USER_ID'
  AND DATE(started_at AT TIME ZONE 'UTC') = CURRENT_DATE;
```

### Weekly focus hours chart
```sql
SELECT
    DATE(started_at AT TIME ZONE 'UTC') AS day,
    ROUND(SUM(blocked_minutes)::NUMERIC / 60, 2) AS hours_blocked
FROM focus_sessions
WHERE user_id = 'USER_ID'
  AND started_at >= NOW() - INTERVAL '7 days'
GROUP BY DATE(started_at AT TIME ZONE 'UTC')
ORDER BY day;
```

### Current streak calculation
```sql
WITH daily_focus AS (
    SELECT
        DATE(started_at AT TIME ZONE 'UTC') AS day,
        SUM(blocked_minutes) AS total_minutes
    FROM focus_sessions
    WHERE user_id = 'USER_ID'
    GROUP BY DATE(started_at AT TIME ZONE 'UTC')
    HAVING SUM(blocked_minutes) >= 60  -- Minimum for streak
),
numbered AS (
    SELECT day, ROW_NUMBER() OVER (ORDER BY day DESC) AS rn
    FROM daily_focus
),
streak AS (
    SELECT COUNT(*) AS streak_days
    FROM numbered
    WHERE day = CURRENT_DATE - INTERVAL '1 day' * (rn - 1)
)
SELECT streak_days FROM streak;
```

### Check feature flags
```sql
SELECT
    enable_saas_mode,
    enable_payments,
    enable_advanced_analytics,
    enable_remote_policy,
    updated_at
FROM app_config
WHERE id = 1;
```

---

## Migrations

```bash
# Run all pending migrations
cd backend
alembic upgrade head

# Create new migration
alembic revision --autogenerate -m "your_description"

# Rollback one step
alembic downgrade -1

# Check current migration status
alembic current

# Show migration history
alembic history --verbose
```
