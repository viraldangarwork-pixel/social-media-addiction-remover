# 🤖 Android Platform Setup Guide

## Step-by-Step Setup for FocusShield on Android

---

## 1. Android Build Configuration

### `android/app/build.gradle`
```groovy
android {
    compileSdkVersion 34

    defaultConfig {
        applicationId "com.focusshield.app"
        minSdkVersion 23          // Required: flutter_secure_storage + biometrics
        targetSdkVersion 34
        versionCode 1
        versionName "1.0.0"
        multiDexEnabled true
    }

    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}

dependencies {
    implementation 'com.google.android.gms:play-services-auth:21.2.0'
}
```

### `android/build.gradle` (project level)
```groovy
buildscript {
    dependencies {
        classpath 'com.android.tools.build:gradle:8.3.0'
        classpath 'com.google.gms:google-services:4.4.2'
        classpath "org.jetbrains.kotlin:kotlin-gradle-plugin:1.9.23"
    }
}
```

---

## 2. ProGuard Rules for Release Builds

`android/app/proguard-rules.pro`:
```proguard
# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# FocusShield services (must not be obfuscated — system needs to reference them)
-keep class com.focusshield.app.services.** { *; }
-keep class com.focusshield.app.receivers.** { *; }
-keep class com.focusshield.app.blocking.** { *; }

# Kotlin
-keep class kotlin.** { *; }
-keepclassmembers class kotlin.Metadata { *; }
```

---

## 3. Accessibility Service XML Config

`android/app/src/main/res/xml/accessibility_service_config.xml`:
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

**Important:** `canRetrieveWindowContent="false"` is critical for Play Store compliance.
This tells Google you are NOT reading screen content.

---

## 4. Keystore Setup for Release Signing

```bash
# Generate keystore (one-time setup)
keytool -genkey -v -keystore focusshield-release.jks \
        -alias focusshield \
        -keyalg RSA \
        -keysize 2048 \
        -validity 10000

# Get SHA-1 for Firebase (debug)
cd mobile/android
./gradlew signingReport

# Get SHA-1 for Firebase (release)
keytool -list -v -keystore focusshield-release.jks -alias focusshield
```

Store keystore properties in `android/key.properties` (DO NOT COMMIT):
```properties
storePassword=your_store_password
keyPassword=your_key_password
keyAlias=focusshield
storeFile=../focusshield-release.jks
```

---

## 5. UsageStats Permission Flow

The UsageStatsManager permission CANNOT be requested at install time.
Users must go to Settings manually.

**How to guide users:**

```dart
// Check if permission is granted
Future<bool> checkUsageStatsPermission() async {
  const channel = MethodChannel('com.focusshield.app/permissions');
  return await channel.invokeMethod('isUsageStatsPermissionGranted');
}

// Open the correct settings screen
Future<void> openUsageStatsSettings() async {
  const channel = MethodChannel('com.focusshield.app/permissions');
  await channel.invokeMethod('openUsageAccessSettings');
}
```

**Settings path users see:**
Settings → Apps → Special app access → Usage access → FocusShield → Enable

---

## 6. Accessibility Service Permission Flow

**Check if enabled:**
```kotlin
// Already implemented in MainActivity.kt
fun isAccessibilityServiceEnabled(): Boolean {
    val serviceName = "${packageName}/${packageName}.services.FocusAccessibilityService"
    val enabledServices = Settings.Secure.getString(
        contentResolver,
        Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
    ) ?: return false
    return enabledServices.split(":").any { it.equals(serviceName, ignoreCase = true) }
}
```

**Settings path:**
Settings → Accessibility → FocusShield App Blocker → Enable

---

## 7. Battery Optimization

For reliable background blocking, users should whitelist FocusShield:

```kotlin
// Request battery optimization exemption
val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
    data = Uri.parse("package:$packageName")
}
startActivity(intent)
```

**Manual path:**
Settings → Battery → Battery optimization → All apps → FocusShield → Don't optimize

---

## 8. Play Store Submission Checklist

### Accessibility Service Declaration
1. In Play Console → App content → Sensitive permissions
2. Select "Accessibility API" usage
3. Provide written explanation:

> **FocusShield uses the Accessibility API to detect when users open blocked apps
> and display a focus reminder screen. The service only detects app foreground changes
> (TYPE_WINDOW_STATE_CHANGED events). It does NOT read screen content,
> monitor keystrokes, collect personal data, or transmit any information.
> canRetrieveWindowContent is explicitly set to false.**

4. Record a **video demo** showing the accessibility service in use (required)

### Data Safety Form
- Data collected: Email (from Google Sign-In), encrypted locally
- Data shared: None (no third-party analytics)
- Data encrypted: Yes (EncryptedSharedPreferences + HTTPS)
- Data deletion: Yes (via Delete Account feature)

---

## 9. Build Release APK / AAB

```bash
cd mobile

# Build App Bundle (required for Play Store)
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://api.focusshield.app/api/v1

# Or build APK for direct distribution
flutter build apk --release --split-per-abi

# Output locations:
# AAB: build/app/outputs/bundle/release/app-release.aab
# APK: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

---

## 10. Android Version Support Matrix

| Android Version | API Level | Support | Notes |
|-----------------|-----------|---------|-------|
| 6.0 Marshmallow | 23 | ✅ Min | flutter_secure_storage minimum |
| 7.0 Nougat | 24 | ✅ | Full support |
| 8.0 Oreo | 26 | ✅ | NotificationChannel required |
| 9.0 Pie | 28 | ✅ | Background restrictions apply |
| 10 | 29 | ✅ | Scoped storage |
| 11 | 30 | ✅ | Package visibility rules |
| 12 | 31 | ✅ | Exact alarm restrictions |
| 13 | 33 | ✅ | POST_NOTIFICATIONS permission |
| 14 | 34 | ✅ Target | Foreground service types required |
