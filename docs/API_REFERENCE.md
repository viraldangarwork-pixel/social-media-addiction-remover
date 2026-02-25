# 📡 FocusShield API Reference

Base URL: `https://api.focusshield.app/api/v1`
Local Dev: `http://localhost:8000/api/v1`

All responses are JSON. All timestamps are ISO 8601 UTC.

---

## Authentication

All protected endpoints require a Bearer token in the Authorization header:
```
Authorization: Bearer <access_token>
```

---

## Public Endpoints (No Auth Required)

### `GET /config`

Returns feature flags. Called by mobile app on every boot.

**Response `200 OK`:**
```json
{
  "enable_saas_mode": false,
  "enable_payments": false,
  "enable_advanced_analytics": false,
  "enable_remote_policy": false,
  "updated_at": "2024-01-15T10:30:00Z"
}
```

---

### `POST /auth/firebase`

Exchange a Firebase ID token for JWT access + refresh tokens.

**Request Body:**
```json
{ "id_token": "firebase_id_token_from_google_sign_in" }
```

**Response `200 OK`:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIs...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIs...",
  "token_type": "bearer",
  "expires_in": 900
}
```

**Errors:**
- `401` — Invalid or expired Firebase token

---

### `POST /auth/refresh`

Exchange a refresh token for new token pair.

**Request Body:**
```json
{ "refresh_token": "eyJhbGciOiJIUzI1NiIs..." }
```

**Response `200 OK`:** Same as `/auth/firebase`

---

### `POST /auth/logout`

**Response `204 No Content`**

---

## Protected Endpoints (JWT Required)

### Users

#### `GET /users/me`

**Response `200 OK`:**
```json
{
  "id": "firebase_uid",
  "email": "user@example.com",
  "display_name": "John Doe",
  "photo_url": "https://...",
  "biometric_enabled": false,
  "pin_enabled": true,
  "created_at": "2024-01-01T00:00:00Z"
}
```

#### `PATCH /users/me`

**Request Body (all fields optional):**
```json
{
  "biometric_enabled": true,
  "pin_enabled": true,
  "display_name": "John"
}
```

#### `DELETE /users/me`
Permanently delete account and all data (GDPR erasure).
**Response `204 No Content`**

---

### Schedules

#### `GET /schedules`

**Response `200 OK`:**
```json
[
  {
    "id": "uuid-here",
    "name": "Work Hours",
    "start_hour": 9,
    "start_minute": 0,
    "end_hour": 18,
    "end_minute": 0,
    "active_days": [0, 1, 2, 3, 4],
    "blocked_packages": [
      { "package_name": "com.instagram.android", "app_name": "Instagram" },
      { "package_name": "com.twitter.android", "app_name": "Twitter" }
    ],
    "is_enabled": true,
    "created_at": "2024-01-01T00:00:00Z",
    "updated_at": "2024-01-01T00:00:00Z"
  }
]
```

#### `POST /schedules`

**Request Body:**
```json
{
  "name": "Work Hours",
  "start_hour": 9,
  "start_minute": 0,
  "end_hour": 18,
  "end_minute": 0,
  "active_days": [0, 1, 2, 3, 4],
  "blocked_packages": [
    { "package_name": "com.instagram.android", "app_name": "Instagram" }
  ],
  "is_enabled": true
}
```

**`active_days` convention:** `0=Monday, 1=Tuesday, ..., 6=Sunday`

**Response `201 Created`:** Schedule object

#### `DELETE /schedules/{id}`
**Response `204 No Content`**

#### `PATCH /schedules/{id}/toggle`
Toggle enabled/disabled state.
**Response `200 OK`:** Updated schedule object

---

### Focus Sessions

#### `POST /sessions`

Record a completed focus session from the mobile app.

**Request Body:**
```json
{
  "schedule_id": "uuid-or-null",
  "started_at": "2024-01-15T09:00:00Z",
  "ended_at": "2024-01-15T12:00:00Z",
  "blocked_minutes": 180,
  "apps_blocked_count": 5,
  "overrides_used": 1
}
```

**Response `201 Created`:** Session object

#### `GET /sessions/stats`

Dashboard statistics.

**Response `200 OK`:**
```json
{
  "today_blocked_minutes": 154,
  "today_apps_blocked_count": 8,
  "today_overrides_used": 1,
  "current_streak_days": 7,
  "total_blocked_hours": 42.5
}
```

---

## Error Response Format

All errors follow this format:
```json
{
  "detail": "Human-readable error message"
}
```

| Status | Meaning |
|--------|---------|
| `400` | Bad request — invalid input |
| `401` | Unauthorized — missing or invalid token |
| `403` | Forbidden — account deactivated |
| `404` | Not found |
| `422` | Validation error — request body invalid |
| `429` | Rate limit exceeded |
| `500` | Internal server error |

---

## Rate Limits

| Endpoint | Limit |
|---------|-------|
| `GET /config` | 120/minute |
| `POST /auth/*` | 10/minute |
| All other endpoints | 60/minute |

Rate limit exceeded response:
```json
{ "error": "Rate limit exceeded", "retry_after": 30 }
```

---

## SDK / Client Usage (Flutter)

```dart
// Configured ApiClient handles all auth, retry, and token refresh:
final response = await apiClient.get('/config');
final flags = FeatureFlags.fromJson(response.data);

// Authenticated endpoint:
final schedules = await apiClient.get('/schedules');

// Post new schedule:
await apiClient.post('/schedules', data: {
  'name': 'Work Hours',
  'start_hour': 9,
  'end_hour': 18,
  'active_days': [0, 1, 2, 3, 4],
  'blocked_packages': [],
});
```
