// FILE: lib/core/theme/app_text_styles.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Central typography definitions for SACA.
class AppTextStyles {
  AppTextStyles._();

  // ── Base Font Family ─────────────────────────────────────────
  static String get _fontFamily => GoogleFonts.inter().fontFamily!;

  // ── Display — 36sp bold ──────────────────────────────────────
  static TextStyle get display => GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: AppColors.textOnPrimary,
        height: 1.22,
      );

  // ── Heading — 24sp bold ──────────────────────────────────────
  static TextStyle get heading => GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  // ── Subheading — 20sp bold ───────────────────────────────────
  static TextStyle get subheading => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  // ── Body — 15sp regular ──────────────────────────────────────
  static TextStyle get body => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  // ── Body Bold — 15sp bold ────────────────────────────────────
  static TextStyle get bodyBold => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  // ── Kriol label — 13sp regular ──────────────────────────────
  static TextStyle get kriolLightBg => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textKriolLightBg,
        height: 1.2,
      );
      
  static TextStyle get kriolDarkBg => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textKriolDarkBg,
        height: 1.2,
      );

  // ── Button Text — 17sp bold ──────────────────────────────────
  static TextStyle get button => GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.textOnPrimary,
        height: 1.23,
      );

  // ── Caption — 12sp ───────────────────────────────────────────
  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.25,
      );

  // ── Large Number (pain scale display) ────────────────────────
  static TextStyle get largeNumber => GoogleFonts.inter(
        fontSize: 48,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  // ── Severity Banner Title ────────────────────────────────────
  static TextStyle get severityTitle => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        height: 1.2,
      );

  // ── Severity Banner Subtitle ─────────────────────────────────
  static TextStyle get severitySubtitle => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: Colors.white.withOpacity(0.95),
        height: 1.4,
      );
}
