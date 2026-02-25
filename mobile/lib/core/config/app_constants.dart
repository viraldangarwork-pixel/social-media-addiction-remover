/// Global constants for the FocusShield application.
/// These are compile-time constants — not remote-configurable.
class AppConstants {
  AppConstants._();

  // ─── App Info ─────────────────────────────────────────────────────────────
  static const String appName = 'FocusShield';
  static const String appVersion = '1.0.0';
  static const String supportEmail = 'support@focusshield.app';

  // ─── Storage Keys ─────────────────────────────────────────────────────────
  static const String keyAccessToken = 'access_token';
  static const String keyRefreshToken = 'refresh_token';
  static const String keyUserId = 'user_id';
  static const String keyUserPin = 'user_pin_hash';
  static const String keyOnboardingDone = 'onboarding_complete';
  static const String keyThemeMode = 'theme_mode';
  static const String keyBiometricEnabled = 'biometric_enabled';
  static const String keyPinEnabled = 'pin_enabled';

  // ─── Durations ────────────────────────────────────────────────────────────
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration animationShort = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 400);
  static const Duration animationLong = Duration(milliseconds: 600);
  static const Duration splashDuration = Duration(seconds: 2);

  // ─── Blocking ─────────────────────────────────────────────────────────────
  /// Maximum number of emergency overrides per day.
  static const int maxDailyOverrides = 3;

  /// Duration of each emergency override session.
  static const Duration overrideDuration = Duration(minutes: 5);

  /// Polling interval for the Android blocking service.
  static const Duration blockingPollInterval = Duration(milliseconds: 500);

  // ─── UI ───────────────────────────────────────────────────────────────────
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 16.0;
  static const double borderRadiusLarge = 24.0;
  static const double cardElevation = 0.0; // Glassmorphism — no elevation
  static const double glassBlur = 20.0;
  static const double glassOpacity = 0.15;

  // ─── Notifications ────────────────────────────────────────────────────────
  static const int notificationChannelBlockId = 100;
  static const String notificationChannelBlockName = 'Focus Mode Active';
  static const int notificationForegroundId = 200;

  // ─── Onboarding ───────────────────────────────────────────────────────────
  static const int onboardingPageCount = 4;

  // ─── Streaks ──────────────────────────────────────────────────────────────
  /// Minimum daily blocked time (minutes) to count as a "focus day" for streaks.
  static const int minFocusMinutesForStreak = 60;
}
