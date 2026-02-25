import 'package:flutter/material.dart';

/// FocusShield text style helpers.
/// All return context-aware styles using the current theme.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle displayLarge(BuildContext context) =>
      Theme.of(context).textTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.5,
      ) ??
      const TextStyle(fontSize: 57, fontWeight: FontWeight.w800);

  static TextStyle headlineLarge(BuildContext context) =>
      Theme.of(context).textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: -0.5,
      ) ??
      const TextStyle(fontSize: 32, fontWeight: FontWeight.bold);

  static TextStyle titleLarge(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ) ??
      const TextStyle(fontSize: 22, fontWeight: FontWeight.w600);

  static TextStyle bodyLarge(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge?.copyWith(
        height: 1.6,
      ) ??
      const TextStyle(fontSize: 16, height: 1.6);

  static TextStyle bodySmall(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall?.copyWith(
        height: 1.4,
      ) ??
      const TextStyle(fontSize: 12, height: 1.4);

  static TextStyle caption(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall?.copyWith(
        letterSpacing: 0.5,
      ) ??
      const TextStyle(fontSize: 11, letterSpacing: 0.5);
}
