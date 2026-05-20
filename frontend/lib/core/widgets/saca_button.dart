// FILE: lib/core/widgets/saca_button.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../constants/app_constants.dart';

/// Reusable primary action button used across all screens.
class SacaButton extends StatelessWidget {
  const SacaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.isDestructive = false,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.minHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool isDestructive;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final Color bgColor = backgroundColor ??
        (isDestructive ? AppColors.severe : AppColors.primary);
    final Color fgColor = foregroundColor ?? AppColors.textOnPrimary;
    final double height = minHeight ?? AppConstants.buttonMinHeight;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: enabled ? bgColor : AppColors.disabledButton,
          foregroundColor: fgColor,
          disabledBackgroundColor: AppColors.disabledButton,
          disabledForegroundColor: AppColors.textSecondary,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppConstants.borderRadiusButton),
          ),
          elevation: enabled ? 2 : 0,
          shadowColor: bgColor.withOpacity(0.3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppTextStyles.button.copyWith(color: fgColor)),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 22, color: fgColor),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }
}
