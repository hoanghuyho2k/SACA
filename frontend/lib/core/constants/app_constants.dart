// FILE: lib/core/constants/app_constants.dart

/// Application-wide constant values.
class AppConstants {
  AppConstants._();

  // ── App Identity ─────────────────────────────────────────────
  static const String appName = 'SACA';
  static const String appTagline = 'Smart Adaptive Clinical Assistant';
  static const String communityName = 'Jilkminggan Community';

  // ── Timing ───────────────────────────────────────────────────
  static const Duration splashDuration = Duration(milliseconds: 2500);
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 400);
  static const Duration animationSlow = Duration(milliseconds: 800);

  // ── Layout ───────────────────────────────────────────────────
  static const double screenPaddingH = 20.0;
  static const double cardPadding = 20.0;
  static const double buttonMinHeight = 66.0; // Updated per Figma (e.g., Next button)
  static const double languageButtonMinHeight = 96.0; // Updated per Figma
  static const double borderRadiusCard = 18.0;
  static const double borderRadiusButton = 20.0;
  static const double borderRadiusChip = 8.0;

  // ── Questionnaire ────────────────────────────────────────────
  static const int totalQuestions = 7;
  static const int painScaleMin = 1;
  static const int painScaleMax = 10;

  // ── Mock Data ────────────────────────────────────────────────
  static const String mockClinicPhone = '(08) 8975 4255';
  static const String emergencyNumber = '000';
}
