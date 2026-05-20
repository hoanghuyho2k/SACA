// FILE: lib/features/language/language_selection_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/language_provider.dart';

/// Language selection screen — two large full-width buttons
/// for English and Kriol.
class LanguageSelectionScreen extends ConsumerWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.screenPaddingH,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                Text(
                  'SACA',
                  style: AppTextStyles.display.copyWith(
                    fontSize: 60,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 6,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(duration: 500.ms).scale(),

                const SizedBox(height: 12),
                Container(
                  width: 64,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

                const SizedBox(height: 16),
                Text(
                  'Smart Adaptive Clinical Assistant',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    letterSpacing: 0.8,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 250.ms, duration: 500.ms),

                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.borderHighlight),
                  ),
                  child: Text(
                    'Jilkminggan · Northern Territory',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ).animate().fadeIn(delay: 300.ms, duration: 500.ms),

                const Spacer(flex: 1),

                Text(
                  'Choose your language',
                  style: AppTextStyles.heading.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 28,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 400.ms, duration: 500.ms),

                const SizedBox(height: 8),

                Text(
                  'Pikimap yu langgus bifo wi staD',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 500.ms, duration: 500.ms),

                const SizedBox(height: 32),

                _LanguageButton(
                  label: 'English',
                  delay: 600,
                  isPrimary: false,
                  onTap: () {
                    ref.read(languageProvider.notifier).state =
                        AppLanguage.english;
                    context.go(RouteConstants.home);
                  },
                ),

                const SizedBox(height: 16),

                _LanguageButton(
                  label: 'Kriol',
                  delay: 750,
                  isPrimary: true,
                  onTap: () {
                    ref.read(languageProvider.notifier).state =
                        AppLanguage.kriol;
                    context.go(RouteConstants.home);
                  },
                ),

                const Spacer(flex: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.label,
    required this.delay,
    required this.onTap,
    required this.isPrimary,
  });

  final String label;
  final int delay;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 84,
      child: isPrimary
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                elevation: 0,
                shadowColor: AppColors.primary.withOpacity(0.25),
              ),
              child: Text(
                label,
                style: AppTextStyles.heading.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary, width: 2.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: Text(
                label,
                style: AppTextStyles.heading.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
    ).animate().fadeIn(delay: delay.ms, duration: 400.ms).slideY(
          begin: 0.1,
          end: 0,
          delay: delay.ms,
          duration: 400.ms,
        );
  }
}
