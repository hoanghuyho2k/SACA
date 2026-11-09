// FILE: lib/features/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/bilingual_text.dart';
import '../../core/widgets/dot_art_painter.dart';
import '../../core/widgets/saca_app_bar.dart';
import '../../core/widgets/saca_button.dart';
import '../../features/questionnaire/models/triage_session.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/triage_session_provider.dart';

/// Home screen showing three input mode cards: Voice, Text, Picture.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: SacaAppBar(
        showBack: false,
        subtitle: loc.t('community_name'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              const DotArtStrip(height: 36, rowCount: 2, seed: 505),
              const SizedBox(height: 28),

              // ── Heading ───────────────────────────────────────
              const BilingualText(
                englishKey: 'home_heading',
                kriolKey: 'home_heading_alt',
              ).animate().fadeIn(duration: 500.ms),

              const SizedBox(height: 32),

              // ── Language change button ───────────────────────
              SacaButton(
                label: loc.t('choose_language'),
                icon: Icons.language,
                onPressed: () {
                  context.go(RouteConstants.languageSelection);
                },
                backgroundColor: const Color(0xFF1F1F1F),
                foregroundColor: Colors.white,
                minHeight: 56,
              ),
              const SizedBox(height: 32),

              // ── Input method section label ────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'SELECT INPUT METHOD',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ).animate().fadeIn(delay: 100.ms),
              ),
              const SizedBox(height: 16),

              // ── Input mode cards ──────────────────────────────
              _buildCardGrid(context, ref, loc),

              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0F3),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFCAD6DC)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: Color(0xFF405663)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Prototype demonstration',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF243943),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Use fictional details only. This prototype is not medical advice or emergency care.',
                              style: TextStyle(
                                height: 1.4,
                                color: Color(0xFF344B56),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardGrid(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations loc,
  ) {
    final cards = [
      _InputCard(
        icon: Icons.mic_rounded,
        labelKey: 'input_voice',
        subLabelKey: 'input_voice_alt',
        delay: 200,
        backgroundColor: AppColors.voiceModeCard,
        onTap: () {
          ref.read(triageSessionProvider.notifier).reset();
          ref
              .read(triageSessionProvider.notifier)
              .setInputMode(InputMode.voice);
          context.go(RouteConstants.q1Problem);
        },
      ),
      _InputCard(
        icon: Icons.keyboard_rounded,
        labelKey: 'input_text',
        subLabelKey: 'input_text_alt',
        delay: 350,
        backgroundColor: AppColors.textModeCard,
        onTap: () {
          ref.read(triageSessionProvider.notifier).reset();
          ref
              .read(triageSessionProvider.notifier)
              .setInputMode(InputMode.text);
          context.go(RouteConstants.q1Problem);
        },
      ),
      _InputCard(
        icon: Icons.camera_alt_rounded,
        labelKey: 'input_picture',
        subLabelKey: 'input_picture_alt',
        delay: 500,
        backgroundColor: AppColors.pictureModeCard,
        onTap: () {
          ref.read(triageSessionProvider.notifier).reset();
          ref
              .read(triageSessionProvider.notifier)
              .setInputMode(InputMode.picture);
          context.go(RouteConstants.q1Problem);
        },
      ),
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var card in cards) ...[
            card,
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _InputCard extends ConsumerWidget {
  const _InputCard({
    required this.icon,
    required this.labelKey,
    required this.subLabelKey,
    required this.delay,
    required this.onTap,
    required this.backgroundColor,
  });

  final IconData icon;
  final String labelKey;
  final String subLabelKey;
  final int delay;
  final VoidCallback onTap;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: 24,
          horizontal: 20,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: Colors.white, size: 34),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    loc.t(labelKey),
                    style: AppTextStyles.bodyBold.copyWith(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    loc.t(subLabelKey),
                    style: AppTextStyles.body.copyWith(
                      color: Colors.white.withOpacity(0.95),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white70,
              size: 24,
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(delay: delay.ms, duration: 400.ms)
        .scale(
          begin: const Offset(0.97, 0.97),
          end: const Offset(1.0, 1.0),
          delay: delay.ms,
          duration: 400.ms,
          curve: Curves.easeOutBack,
        );
  }
}
