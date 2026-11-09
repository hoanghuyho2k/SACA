// FILE: lib/core/theme/app_colors.dart
import 'package:flutter/material.dart';

/// Central color palette for the SACA application.
/// Values matched to Figma CSS exports.
class AppColors {
  AppColors._();

  // ── Brand Colors ──────────────────────────────────────────────
  static const Color primary = Color(0xFFBE4F28);
  static const Color secondary = Color(0xFFD48B2B);

  // ── Background & Surface ─────────────────────────────────────
  static const Color background = Color(0xFFF8F2E6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFF9F0);

  // ── Severity / Status ────────────────────────────────────────
  static const Color severe = Color(0xFFC2281E);
  static const Color moderate = Color(0xFFD3AA1D); // or F9A825
  static const Color mild = Color(0xFF2C7D4E);
  static const Color unknown = Color(0xFF52616B);

  // ── Specific Card Colors ─────────────────────────────────────
  static const Color voiceModeCard = Color(0xFF2D7D52);
  static const Color textModeCard = Color(0xFFBE4F28); // same as primary
  static const Color pictureModeCard = Color(0xFF3163A1);
  static const Color yesGreen = Color(0xFF2D7D52);
  static const Color noRed = Color(0xFFBE4F28);

  // ── Text ─────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF22170E);
  static const Color textSecondary = Color(0xFF624428);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textLightDisabled = Color(0xFFCCC1B4);
  static const Color textKriolDarkBg = Color(0xFFFFE0B8);
  static const Color textKriolLightBg = Color(0xFF624428);

  // ── Border ───────────────────────────────────────────────────
  static const Color border = Color(0xFFCCC1B4);
  static const Color borderHighlight = Color(0xFFD48B2B);

  // ── Read Aloud Tag ───────────────────────────────────────────
  static const Color readAloudBg = Color(0xFFEAE1D4);
  static const Color readAloudBorder = Color(0xFFD48B2B);

  // ── Pain Scale Gradient Stops ────────────────────────────────
  static const Color painLow = Color(0xFF2C7D4E);
  static const Color painMid = Color(0xFFE8B017);
  static const Color painHigh = Color(0xFFC2281E);

  // ── Dot Art Colors ───────────────────────────────────────────
  static const Color dotArtColor1 = Color(0xFFBE4F28); // primary
  static const Color dotArtColor2 = Color(0xFFD48B2B); // secondary
  static const Color dotArtColor3 = Color(0xFF2C7D4E); // mild
  static const Color dotArtColor4 = Color(0xFF3163A1); // pictureModeCard

  // ── Misc ─────────────────────────────────────────────────────
  static const Color shimmer = Color(0xFFEDE0D4);
  static const Color disabledButton = Color(0xFFCCC1B4);
  static const Color chipUnselected = Color(0xFFF5E6D3);

  /// Returns the severity color for a given pain score (1–10).
  static Color severityColor(int painScore) {
    if (painScore <= 3) return mild;
    if (painScore <= 6) return moderate;
    return severe;
  }

  /// Returns a color along the pain gradient for a given score (1–10).
  static Color painScaleColor(int score) {
    final double t = (score - 1) / 9.0;
    if (t <= 0.5) {
      return Color.lerp(painLow, painMid, t * 2)!;
    }
    return Color.lerp(painMid, painHigh, (t - 0.5) * 2)!;
  }
}
