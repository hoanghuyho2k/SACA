// FILE: lib/core/widgets/progress_indicator_dots.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import '../constants/app_constants.dart';

/// Pill-style progress indicator showing the current step out of total.
class ProgressIndicatorDots extends StatelessWidget {
  const ProgressIndicatorDots({
    super.key,
    required this.currentStep,
    this.totalSteps = AppConstants.totalQuestions,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(totalSteps, (index) {
          final bool isActive = index < currentStep;
          final bool isCurrent = index == currentStep - 1;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isCurrent ? 32 : 12,
            height: 12,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : AppColors.border.withOpacity(0.4),
              borderRadius: BorderRadius.circular(6),
              boxShadow: isCurrent
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
          );
        }),
      ),
    ).animate().fadeIn(duration: 400.ms);
  }
}
