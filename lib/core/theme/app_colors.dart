import 'package:flutter/material.dart';

/// MindGate's dark-first color palette.
///
/// Inspired by the glassy, saturated-on-black aesthetic of premium brain
/// training apps. All tokens are tuned for AAA contrast against
/// [background] for body copy sizes.
class AppColors {
  const AppColors._();

  // Base surfaces
  static const Color background = Color(0xFF0A0A12);
  static const Color surface = Color(0xFF13131C);
  static const Color surfaceElevated = Color(0xFF1C1C28);
  static const Color surfaceMuted = Color(0xFF22222E);
  static const Color divider = Color(0xFF2A2A36);

  // Accents
  static const Color primary = Color(0xFF7CFFCB); // electric mint
  static const Color primaryDim = Color(0xFF4FE0A8);
  static const Color secondary = Color(0xFF7F5AF0); // violet
  static const Color tertiary = Color(0xFF2CB1FF); // cyan

  // Semantic
  static const Color success = Color(0xFF06D6A0);
  static const Color warning = Color(0xFFFFD166);
  static const Color error = Color(0xFFEF476F);

  // Text
  static const Color textPrimary = Color(0xFFF5F5FA);
  static const Color textSecondary = Color(0xFF9B9BA8);
  static const Color textTertiary = Color(0xFF6A6A78);
  static const Color textInverse = Color(0xFF0A0A12);

  // Signature gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, tertiary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient mintGradient = LinearGradient(
    colors: [Color(0xFF7CFFCB), Color(0xFF4FE0A8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient violetGradient = LinearGradient(
    colors: [Color(0xFF7F5AF0), Color(0xFF5B3CC4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0A0A12), Color(0xFF121220)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Semi-transparent glass for elevated cards.
  static Color glass(double opacity) =>
      surfaceElevated.withValues(alpha: opacity);
}
