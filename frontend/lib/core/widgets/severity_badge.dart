// FILE: lib/core/widgets/severity_badge.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Severity level used on the results screen.
enum SeverityLevel { mild, moderate, severe, unknown }

/// Full-width severity banner with rounded bottom corners.
class SeverityBadge extends StatelessWidget {
  const SeverityBadge({
    super.key,
    required this.level,
    required this.title,
    required this.subtitle,
  });

  final SeverityLevel level;
  final String title;
  final String subtitle;

  Color get _backgroundColor {
    switch (level) {
      case SeverityLevel.mild:
        return AppColors.mild;
      case SeverityLevel.moderate:
        return AppColors.moderate;
      case SeverityLevel.severe:
        return AppColors.severe;
      case SeverityLevel.unknown:
        return AppColors.unknown;
    }
  }

  IconData get _icon {
    switch (level) {
      case SeverityLevel.mild:
        return Icons.check_circle_outline;
      case SeverityLevel.moderate:
        return Icons.warning_amber_rounded;
      case SeverityLevel.severe:
        return Icons.emergency_outlined;
      case SeverityLevel.unknown:
        return Icons.help_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _backgroundColor,
            _backgroundColor.withOpacity(0.85),
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: _backgroundColor.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, color: Colors.white, size: 48)
                .animate()
                .scale(
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1.0, 1.0),
                  duration: 500.ms,
                  curve: Curves.elasticOut,
                ),
            const SizedBox(height: 12),
            Text(title, style: AppTextStyles.severityTitle),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: AppTextStyles.severitySubtitle,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.15, end: 0);
  }
}
