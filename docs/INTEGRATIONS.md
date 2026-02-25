# 🔌 FocusShield — Third-Party Integration Guide

> Complete step-by-step setup for every external service used in FocusShield.

---

## Table of Contents

1. [Firebase Setup (Auth + FCM)](#1-firebase-setup)
2. [Google OAuth 2.0](#2-google-oauth-20)
3. [Biometric Authentication](#3-biometric-authentication)
4. [Android Accessibility Service](#4-android-accessibility-service)
5. [iOS Screen Time / FamilyControls](#5-ios-screen-time--familycontrols)
6. [PostgreSQL + Alembic](#6-postgresql--alembic)
7. [Redis Setup](#7-redis-setup)
8. [JWT Security](#8-jwt-security)
9. [Flutter Secure Storage](#9-flutter-secure-storage)
10. [Environment Variables Reference](#10-environment-variables-reference)

---

## 1. Firebase Setup

### Step 1.1 — Create Firebase Project

1. Go to [https://console.firebase.google.com](https://console.firebase.google.com)
2. Click **"Add project"**
3. Name it: `focusshield-prod` (or `focusshield-dev` for development)
4. Disable Google Analytics (privacy-first approach)
5. Click **"Create project"**

### Step 1.2 — Enable Authentication

1. In Firebase console → **Authentication** → **Sign-in method**
2. Enable **Google** provider
3. Add your app's SHA-1 and SHA-256 fingerprints (Android only)
4. Enable **Anonymous** (optional, for guest sessions)

### Step 1.3 — Add Android App to Firebase

```bash
# Get your SHA-1 fingerprint
cd mobile/android
./gradlew signingReport

# Copy the SHA-1 value from the output
```

1. Firebase Console → Project Settings → **Add app** → Android
2. Package name: `com.focusshield.app`
3. App nickname: `FocusShield Android`
4. SHA-1: paste from above command
5. Download `google-services.json`
6. Place at: `mobile/android/app/google-services.json`

### Step 1.4 — Add iOS App to Firebase

1. Firebase Console → Project Settings → **Add app** → iOS
2. Bundle ID: `com.focusshield.app`
3. App nickname: `FocusShield iOS`
4. Download `GoogleService-Info.plist`
5. Place at: `mobile/ios/Runner/GoogleService-Info.plist`
6. In Xcode: drag & drop the plist into the Runner target (check "Copy if needed")

### Step 1.5 — Flutter Firebase Setup

```bash
# Install Firebase CLI
npm install -g firebase-tools
firebase login

# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure (run from mobile/ directory)
cd mobile
flutterfire configure \
  --project=focusshield-prod \
  --platforms=android,ios
```

This generates `lib/firebase_options.dart` automatically.

### Step 1.6 — Flutter Dependencies

```yaml
# pubspec.yaml
dependencies:
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  google_sign_in: ^6.2.1
```

### Step 1.7 — Android gradle setup

```groovy
// android/build.gradle (project level)
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.2'
    }
}

// android/app/build.gradle (app level)
apply plugin: 'com.google.gms.google-services'
```

### Step 1.8 — iOS Info.plist entries

```xml
<!-- ios/Runner/Info.plist -->
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- Reversed client ID from GoogleService-Info.plist -->
            <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
        </array>
    </dict>
</array>
<key>GIDClientID</key>
<string>YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com</string>
```

---

## 2. Google OAuth 2.0

### Step 2.1 — Google Cloud Console Setup

1. Go to [https://console.cloud.google.com](https://console.cloud.google.com)
2. Select your Firebase project (same project)
3. Navigate to **APIs & Services** → **Credentials**
4. You'll see OAuth 2.0 Client IDs auto-created by Firebase

### Step 2.2 — Android OAuth Client

Firebase automatically creates the Android OAuth client.
Verify it exists: Credentials → OAuth 2.0 Client IDs → Android

### Step 2.3 — iOS OAuth Client

1. In Google Cloud Console → Credentials → **Create Credentials** → OAuth 2.0 Client ID
2. Application type: **iOS**
3. Bundle ID: `com.focusshield.app`
4. Download the plist (or copy the client ID)

### Step 2.4 — Web Client ID (for Firebase Auth backend verification)

1. In Google Cloud Console → Credentials
2. Find the **Web client** (auto-created) or create one
3. Type: Web application
4. Copy the **Client ID** and **Client Secret**
5. Add to backend `.env`:

```env
GOOGLE_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
GOOGLE_CLIENT_SECRET=your-client-secret
```

### Step 2.5 — Flutter Code

```dart
// The GoogleSignIn is configured via firebase_options.dart
// No additional config needed if using Firebase Auth
final GoogleSignIn _googleSignIn = GoogleSignIn(
  scopes: ['email', 'profile'],
  // serverClientId only needed for backend token verification
  serverClientId: 'YOUR_WEB_CLIENT_ID',
);
```

---

## 3. Biometric Authentication

### Step 3.1 — Flutter Package

```yaml
dependencies:
  local_auth: ^2.3.0
```

### Step 3.2 — Android Setup

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.USE_BIOMETRIC" />
<!-- For Android < 6.0 (deprecated but safe to include) -->
<uses-permission android:name="android.permission.USE_FINGERPRINT" />
```

```kotlin
// android/app/src/main/kotlin/.../MainActivity.kt
import io.flutter.embedding.android.FlutterFragmentActivity

// Change FlutterActivity to FlutterFragmentActivity
class MainActivity : FlutterFragmentActivity()
```

### Step 3.3 — iOS Setup

```xml
<!-- ios/Runner/Info.plist -->
<key>NSFaceIDUsageDescription</key>
<string>FocusShield uses Face ID to protect your focus settings and prevent unauthorized changes.</string>
```

### Step 3.4 — Usage in Flutter

```dart
import 'package:local_auth/local_auth.dart';

final LocalAuthentication _localAuth = LocalAuthentication();

Future<bool> authenticateWithBiometrics() async {
  final bool canAuthenticate = await _localAuth.canCheckBiometrics;
  if (!canAuthenticate) return false;

  return await _localAuth.authenticate(
    localizedReason: 'Authenticate to access FocusShield settings',
    options: const AuthenticationOptions(
      biometricOnly: false, // Allow PIN fallback
      stickyAuth: true,
    ),
  );
}
```

---

## 4. Android Accessibility Service

### Step 4.1 — AndroidManifest.xml Declaration

```xml
<!-- android/app/src/main/AndroidManifest.xml -->

<!-- Permissions -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS"
    tools:ignore="ProtectedPermissions" />
<uses-permission android:name="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"
    tools:ignore="ProtectedPermissions" />
<uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />
<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
<uses-permission android:name="android.permission.BIND_ACCESSIBILITY_SERVICE"
    tools:ignore="ProtectedPermissions" />

<application ...>

    <!-- Main Activity -->
    <activity android:name=".MainActivity" ... />

    <!-- Blocking Overlay Activity (shown when blocked app detected) -->
    <activity
        android:name=".blocking.BlockingOverlayActivity"
        android:theme="@style/BlockingTheme"
        android:exported="false"
        android:launchMode="singleTask"
        android:excludeFromRecents="true" />

    <!-- Accessibility Service -->
    <service
        android:name=".services.FocusAccessibilityService"
        android:exported="false"
        android:label="@string/accessibility_service_label"
        android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE">
        <intent-filter>
            <action android:name="android.accessibilityservice.AccessibilityService" />
        </intent-filter>
        <meta-data
            android:name="android.accessibilityservice"
            android:resource="@xml/accessibility_service_config" />
    </service>

    <!-- Notification Listener Service -->
    <service
        android:name=".services.FocusNotificationListenerService"
        android:exported="false"
        android:label="FocusShield Notification Filter"
        android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE">
        <intent-filter>
            <action android:name="android.service.notification.NotificationListenerService" />
        </intent-filter>
    </service>

    <!-- Foreground Service -->
    <service
        android:name=".services.FocusMonitorService"
        android:exported="false"
        android:foregroundServiceType="dataSync" />

    <!-- Boot Receiver -->
    <receiver
        android:name=".receivers.BootReceiver"
        android:exported="true">
        <intent-filter android:priority="999">
            <action android:name="android.intent.action.BOOT_COMPLETED" />
            <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        </intent-filter>
    </receiver>

</application>
```

### Step 4.2 — Accessibility Service Config

Create file: `android/app/src/main/res/xml/accessibility_service_config.xml`

```xml
<?xml version="1.0" encoding="utf-8"?>
<accessibility-service
    xmlns:android="http://schemas.android.com/apk/res/android"
    android:description="@string/accessibility_service_description"
    android:accessibilityEventTypes="typeWindowStateChanged|typeWindowContentChanged"
    android:accessibilityFeedbackType="feedbackGeneric"
    android:accessibilityFlags="flagDefault"
    android:canRetrieveWindowContent="false"
    android:notificationTimeout="100"
    android:packageNames=""
    android:settingsActivity=".MainActivity" />
```

### Step 4.3 — String Resources

`android/app/src/main/res/values/strings.xml`:

```xml
<resources>
    <string name="app_name">FocusShield</string>
    <string name="accessibility_service_label">FocusShield App Blocker</string>
    <string name="accessibility_service_description">
        FocusShield uses the Accessibility Service to detect when a blocked app
        is opened and display a focus reminder screen. It does NOT read screen
        content, collect data, or monitor your activity beyond detecting app launches.
    </string>
</resources>
```

### Step 4.4 — Request Permissions Flow (Flutter side)

```dart
// Usage stats permission (cannot be requested programmatically — must open Settings)
Future<void> requestUsageStatsPermission() async {
  const platform = MethodChannel('com.focusshield.app/permissions');
  await platform.invokeMethod('openUsageAccessSettings');
}

// Check if accessibility service is enabled
Future<bool> isAccessibilityEnabled() async {
  const platform = MethodChannel('com.focusshield.app/permissions');
  return await platform.invokeMethod('isAccessibilityEnabled');
}
```

### Step 4.5 — Play Store Compliance Note

When submitting to Google Play:
1. In store listing description, **clearly state** Accessibility Service is used only for app blocking
2. Submit **Declaration Form** for Accessibility Service use
3. **Do NOT** use the service for keystroke logging, screen reading, or data collection
4. Include privacy policy URL in store listing

---

## 5. iOS Screen Time / FamilyControls

### Step 5.1 — Request FamilyControls Entitlement from Apple

1. Go to [https://developer.apple.com/contact/request/family-controls-distribution](https://developer.apple.com/contact/request/family-controls-distribution)
2. Fill the form explaining your app's purpose
3. Wait for Apple approval (typically 1-5 business days)
4. Once approved, the entitlement appears in your App ID

### Step 5.2 — Enable Entitlements in Xcode

1. Open `mobile/ios/Runner.xcworkspace` in Xcode
2. Select **Runner** target → **Signing & Capabilities**
3. Click **+ Capability**
4. Add **Family Controls**
5. This creates `Runner.entitlements` with:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" ...>
<plist version="1.0">
<dict>
    <key>com.apple.developer.family-controls</key>
    <true/>
</dict>
</plist>
```

### Step 5.3 — Add iOS Frameworks

In Xcode → Runner target → **Frameworks, Libraries, and Embedded Content**:
- `FamilyControls.framework`
- `DeviceActivity.framework`
- `ManagedSettings.framework`
- `ManagedSettingsUI.framework`

Or add to `ios/Podfile`:

```ruby
platform :ios, '16.0'

target 'Runner' do
  use_frameworks!

  # Flutter pods
  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))

  # Screen Time frameworks are system frameworks, no pod needed
  # Just link via Xcode Build Settings
end
```

### Step 5.4 — Info.plist Entries

```xml
<!-- ios/Runner/Info.plist -->
<key>NSFaceIDUsageDescription</key>
<string>FocusShield uses Face ID to protect your settings.</string>

<!-- No special key needed for Screen Time — it's handled by entitlement -->
<!-- But add usage description for privacy report -->
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
```

### Step 5.5 — Minimum iOS Version

```ruby
# ios/Podfile
platform :ios, '16.0'
```

```xml
<!-- ios/Runner/Info.plist -->
<key>MinimumOSVersion</key>
<string>16.0</string>
```

### Step 5.6 — iOS Limitations (Critical Understanding)

| Feature | Reality |
|---------|---------|
| Block app from launching | ✅ Yes — ManagedSettings shields the app icon |
| Custom block UI inside blocked app | ❌ No — Apple shows a default system sheet |
| Customize the shield appearance | ⚠️ Limited — Can set title + body text only |
| Monitor app usage time | ✅ Yes — DeviceActivityReport |
| Suppress specific notifications | ❌ Not possible without MDM profile |
| Background monitoring | ✅ Yes — DeviceActivityMonitor runs as extension |

The shield that appears on iOS is an **Apple system UI sheet** — you cannot replace it with a fully custom Flutter screen. You can customize the text shown on it.

---

## 6. PostgreSQL + Alembic

### Step 6.1 — Install PostgreSQL

```bash
# macOS
brew install postgresql@15
brew services start postgresql@15

# Ubuntu/Debian
sudo apt install postgresql-15
sudo systemctl start postgresql

# Docker (recommended for dev)
docker run -d \
  --name focusshield-postgres \
  -e POSTGRES_DB=focusshield \
  -e POSTGRES_USER=focusshield \
  -e POSTGRES_PASSWORD=your_secure_password \
  -p 5432:5432 \
  postgres:15-alpine
```

### Step 6.2 — Create Database

```bash
psql -U postgres
CREATE DATABASE focusshield;
CREATE USER focusshield WITH ENCRYPTED PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE focusshield TO focusshield;
\q
```

### Step 6.3 — Backend Dependencies

```bash
cd backend
pip install sqlalchemy==2.0.30 alembic==1.13.1 asyncpg==0.29.0 psycopg2-binary==2.9.9
```

### Step 6.4 — Alembic Setup

```bash
cd backend
alembic init migrations

# Edit alembic.ini
# sqlalchemy.url = postgresql://focusshield:password@localhost/focusshield

# Edit migrations/env.py to import your models
```

### Step 6.5 — Run Migrations

```bash
cd backend
alembic revision --autogenerate -m "initial schema"
alembic upgrade head
```

---

## 7. Redis Setup

Redis is optional in V1 (used for rate limiting and caching config).

```bash
# Docker
docker run -d \
  --name focusshield-redis \
  -p 6379:6379 \
  redis:7-alpine --requirepass your_redis_password

# macOS
brew install redis
brew services start redis
```

```env
# .env
REDIS_URL=redis://:your_redis_password@localhost:6379/0
```

---

## 8. JWT Security

### Step 8.1 — Generate Secret Key

```bash
# Generate a secure 256-bit secret
python3 -c "import secrets; print(secrets.token_hex(32))"
```

### Step 8.2 — Backend Dependencies

```bash
pip install python-jose[cryptography]==3.3.0 passlib[bcrypt]==1.7.4
```

### Step 8.3 — Token Configuration

```env
# .env
JWT_SECRET_KEY=your_256_bit_hex_secret
JWT_ALGORITHM=HS256
JWT_ACCESS_TOKEN_EXPIRE_MINUTES=15
JWT_REFRESH_TOKEN_EXPIRE_DAYS=7
```

---

## 9. Flutter Secure Storage

### Step 9.1 — Package

```yaml
dependencies:
  flutter_secure_storage: ^9.2.2
```

### Step 9.2 — Android Setup

```groovy
// android/app/build.gradle
android {
    defaultConfig {
        minSdkVersion 23  // Required for flutter_secure_storage
    }
}
```

### Step 9.3 — iOS Setup

In Xcode → Runner → **Signing & Capabilities** → **+ Capability** → **Keychain Sharing**
(Required for secure storage on iOS)

### Step 9.4 — Usage

```dart
const storage = FlutterSecureStorage(
  aOptions: AndroidOptions(
    encryptedSharedPreferences: true,  // Uses EncryptedSharedPreferences
  ),
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);

// Store token
await storage.write(key: 'access_token', value: token);

// Read token
final token = await storage.read(key: 'access_token');

// Delete
await storage.delete(key: 'access_token');
```

---

## 10. Environment Variables Reference

```env
# backend/.env

# ─── Application ─────────────────────────────────────
APP_NAME=FocusShield
APP_ENV=development           # development | staging | production
APP_VERSION=1.0.0
DEBUG=true                    # Set to false in production

# ─── Database ────────────────────────────────────────
DATABASE_URL=postgresql+asyncpg://focusshield:password@localhost:5432/focusshield
DATABASE_POOL_SIZE=10
DATABASE_MAX_OVERFLOW=20

# ─── Redis (optional) ────────────────────────────────
REDIS_URL=redis://:password@localhost:6379/0
REDIS_CACHE_TTL_SECONDS=300

# ─── JWT Security ────────────────────────────────────
JWT_SECRET_KEY=your_256_bit_hex_secret_here
JWT_ALGORITHM=HS256
JWT_ACCESS_TOKEN_EXPIRE_MINUTES=15
JWT_REFRESH_TOKEN_EXPIRE_DAYS=7

# ─── Google OAuth ────────────────────────────────────
GOOGLE_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
GOOGLE_CLIENT_SECRET=your-google-client-secret

# ─── Firebase Admin (for token verification) ─────────
FIREBASE_PROJECT_ID=focusshield-prod
FIREBASE_PRIVATE_KEY_ID=your-key-id
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-xxx@focusshield-prod.iam.gserviceaccount.com

# ─── CORS ────────────────────────────────────────────
ALLOWED_ORIGINS=http://localhost:3000,https://focusshield.app

# ─── Rate Limiting ───────────────────────────────────
RATE_LIMIT_PER_MINUTE=60

# ─── Feature Flags (default for V1) ─────────────────
DEFAULT_SAAS_MODE=false
DEFAULT_PAYMENTS=false
```

```env
# mobile/.env (via flutter_dotenv or compile-time --dart-define)
API_BASE_URL=https://api.focusshield.app/api/v1
FIREBASE_ANDROID_API_KEY=your-android-api-key
FIREBASE_IOS_API_KEY=your-ios-api-key
FIREBASE_PROJECT_ID=focusshield-prod
```
