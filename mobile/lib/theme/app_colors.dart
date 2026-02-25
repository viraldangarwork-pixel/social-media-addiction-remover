import 'package:flutter/material.dart';

/// FocusShield design system colors.
/// Uses Material You (M3) color roles for proper light/dark adaptation.
class AppColors {
  AppColors._();

  // ─── Brand Colors ─────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF6C63FF);       // Deep violet
  static const Color secondary = Color(0xFF03DAC6);     // Teal accent
  static const Color tertiary = Color(0xFFFF6584);      // Soft red-pink

  // ─── Semantic Colors ──────────────────────────────────────────────────────
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF2196F3);

  // ─── Neutral ──────────────────────────────────────────────────────────────
  static const Color surfaceLight = Color(0xFFF8F9FE);
  static const Color surfaceDark = Color(0xFF1A1A2E);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF252542);

  // ─── Gradient Presets ─────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF3F3D56)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient focusGradient = LinearGradient(
    colors: [Color(0xFF11998E), Color(0xFF38EF7D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blockingGradient = LinearGradient(
    colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
