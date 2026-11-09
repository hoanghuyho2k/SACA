// FILE: lib/features/results/results_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/saca_button.dart';
import '../../core/widgets/severity_badge.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/triage_session_provider.dart';


/// Results screen — severity banner, collected answers, advice, and actions.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);
    final session = ref.watch(triageSessionProvider);

    final apiResult = session.apiResult;
    final severityCode = apiResult?.severityCode ?? session.severityLevel;
    final severityLabel = severityCode;
    final recommendation = apiResult?.recommendation;
    final symptomText = apiResult?.symptomText ?? session.problemDescription;
    
    final rankedSymptoms = [...?apiResult?.possibleSymptoms]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    
    // Map severity to badge props
    final SeverityLevel level;
    final String title;
    final String subtitle;
    final String advice;

    switch (severityCode) {
      case 'mild':
        level = SeverityLevel.mild;
        title = loc.t('result_mild_title');
        subtitle = loc.t('result_mild_subtitle');
        advice = loc.t('advice_mild');
        break;
      case 'moderate':
        level = SeverityLevel.moderate;
        title = loc.t('result_moderate_title');
        subtitle = loc.t('result_moderate_subtitle');
        advice = loc.t('advice_moderate');
        break;
      case 'severe':
        level = SeverityLevel.severe;
        title = loc.t('result_severe_title');
        subtitle = loc.t('result_severe_subtitle');
        advice = loc.t('advice_severe');
        break;
      default:
        level = SeverityLevel.unknown;
        title = loc.t('result_unknown_title');
        subtitle = loc.t('result_unknown_subtitle');
        advice = loc.t('advice_unknown');
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Severity banner ───────────────────────────────────
          SeverityBadge(level: level, title: title, subtitle: subtitle),

          if (apiResult != null &&
              rankedSymptoms.isNotEmpty) ...[

            const SizedBox(height: 24),

            _SectionTitle(
              label: 'Ranked Symptoms',
            ),

            const SizedBox(height: 12),

            _AnswerCard(
              children: rankedSymptoms
                  .take(3)
                  .map((item) {
                return _AnswerRow(
                  label: item.symptom,

                  value:
                      '${(item.confidence * 100).round()}%',
                );
              }).toList(),
            ),
          ],

          // ── Scrollable content ────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.screenPaddingH,
                16,
                AppConstants.screenPaddingH,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Transform.translate(
                    offset: const Offset(0, -20),
                    child: _PredictedSymptomCard(
                       title: session.problemDescription.isNotEmpty
                          ? session.problemDescription
                      : loc.t('field_problem'),
                      // title: session.possibleSymptom.isNotEmpty
                      //     ? session.possibleSymptom
                      //     : loc.t('field_problem'),
                      subtitle:
                          'Based on your input, this is the most likely issue.',
                    ),
                  ),
                  const SizedBox(height: 20),
                  _SeverityOverviewCard(
                    selected: level,
                    painScore: session.painScore,
                    duration:
                        session.duration.isNotEmpty ? session.duration : '—',
                    medicine: session.hasTakenMedicine == true
                        ? (session.medicineName.isNotEmpty
                            ? '${loc.t('field_yes')} — ${session.medicineName}'
                            : loc.t('field_yes'))
                        : loc.t('field_no'),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle(label: loc.t('result_what_do'))
                      .animate()
                      .fadeIn(delay: 300.ms, duration: 400.ms),
                  const SizedBox(height: 12),
                  _AnswerCard(
                    children: [
                      _AnswerRow(
                        label: 'Recommendation',
                        value: recommendation ?? advice,
                      ),
                    ],
                  )
                      .animate()
                      .fadeIn(delay: 450.ms, duration: 400.ms)
                      .slideY(begin: 0.05, end: 0),
                  const SizedBox(height: 24),
                  _SectionTitle(label: loc.t('result_what_heard'))
                      .animate()
                      .fadeIn(delay: 600.ms, duration: 400.ms),
                  const SizedBox(height: 12),
                  _AnswerCard(
                    children: [
                      _AnswerRow(
                        label: loc.t('field_problem'),
                        value: session.problemDescription.isNotEmpty
                            ? session.problemDescription
                            : '—',
                      ),
                      _AnswerRow(
                        label: loc.t('field_duration'),
                        value: session.duration.isNotEmpty
                            ? session.duration
                            : '—',
                      ),
                      _AnswerRow(
                        label: loc.t('field_pain'),
                        value: session.painScore > 0
                            ? '${session.painScore} / 10'
                            : '—',
                        valueColor: session.painScore > 0
                            ? AppColors.severityColor(session.painScore)
                            : null,
                      ),
                      _AnswerRow(
                        label: loc.t('field_medicine'),
                        value: session.hasTakenMedicine == true
                            ? (session.medicineName.isNotEmpty
                                ? '${loc.t('field_yes')} — ${session.medicineName}'
                                : loc.t('field_yes'))
                            : loc.t('field_no'),
                      ),
                      if (session.hasOtherPain == true &&
                          session.selectedBodyParts.isNotEmpty)
                        _AnswerRow(
                          label: loc.t('field_other_pain'),
                          value: session.selectedBodyParts
                              .map((k) => loc.t(k))
                              .join(', '),
                        ),
                      if (session.additionalNotes.isNotEmpty)
                        _AnswerRow(
                          label: loc.t('field_notes'),
                          value: session.additionalNotes,
                        ),
                    ],
                  )
                      .animate()
                      .fadeIn(delay: 750.ms, duration: 400.ms)
                      .slideY(begin: 0.05, end: 0),
                  const SizedBox(height: 32),
                  SacaButton(
                    label: loc.t('result_start_again'),
                    onPressed: () {
                      ref.read(triageSessionProvider.notifier).reset();
                      context.go(RouteConstants.home);
                    },
                    icon: Icons.refresh_rounded,
                    backgroundColor: AppColors.secondary,
                  ),
                  const SizedBox(height: 16),
                  SacaButton(
                    label: loc.t('result_call_help'),
                    onPressed: () => _showEmergencyDialog(context, loc),
                    isDestructive: true,
                    icon: Icons.phone_rounded,
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEmergencyDialog(BuildContext context, AppLocalizations loc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusCard),
        ),
        backgroundColor: AppColors.surface,
        title: Row(
          children: [
            const Icon(Icons.emergency, color: AppColors.severe, size: 28),
            const SizedBox(width: 10),
            Text(
              loc.t('result_call_help'),
              style: AppTextStyles.heading.copyWith(color: AppColors.severe),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _EmergencyRow(
              label: loc.t('result_emergency'),
              number: AppConstants.emergencyNumber,
            ),
            const SizedBox(height: 16),
            _EmergencyRow(
              label: loc.t('result_clinic'),
              number: AppConstants.mockClinicPhone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'OK',
              style: AppTextStyles.bodyBold.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ──────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(label, style: AppTextStyles.heading),
      ],
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.border.withOpacity(0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                color: AppColors.border.withOpacity(0.4),
                height: 20,
              ),
          ],
        ],
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(
                color: valueColor ?? AppColors.textPrimary,
                fontWeight:
                    valueColor != null ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PredictedSymptomCard extends StatelessWidget {
  const _PredictedSymptomCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.border.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.sick,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.subheading),
                const SizedBox(height: 6),
                Text(subtitle,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    )),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _SeverityOverviewCard extends StatelessWidget {
  const _SeverityOverviewCard({
    required this.selected,
    required this.painScore,
    required this.duration,
    required this.medicine,
  });

  final SeverityLevel selected;
  final int painScore;
  final String duration;
  final String medicine;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.cardPadding,
        vertical: 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.border.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SeverityTabs(selected: selected),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatusMetric(
                  icon: Icons.show_chart,
                  label: 'Pain Level',
                  value: painScore > 0 ? '$painScore / 10' : '—',
                  valueColor: painScore > 0
                      ? AppColors.severityColor(painScore)
                      : AppColors.textPrimary,
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _StatusMetric(
                  icon: Icons.timer,
                  label: 'Duration',
                  value: duration,
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _StatusMetric(
                  icon: Icons.medical_services,
                  label: 'Medicine',
                  value: medicine,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SeverityTabs extends StatelessWidget {
  const _SeverityTabs({required this.selected});
  final SeverityLevel selected;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      'Mild',
      'Moderate',
      'Severe',
      'Critical',
    ];

    return Row(
      children: tabs
          .map(
            (label) => Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _isSelected(label)
                      ? AppColors.mild.withOpacity(0.12)
                      : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    label,
                    style: AppTextStyles.body.copyWith(
                      color: _isSelected(label)
                          ? AppColors.mild
                          : AppColors.textSecondary,
                      fontWeight: _isSelected(label)
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  bool _isSelected(String label) {
    switch (selected) {
      case SeverityLevel.mild:
        return label == 'Mild';
      case SeverityLevel.moderate:
        return label == 'Moderate';
      case SeverityLevel.severe:
        return label == 'Severe';
      case SeverityLevel.unknown:
        return false;
    }
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 64,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: AppColors.border.withOpacity(0.6),
    );
  }
}

class _StatusMetric extends StatelessWidget {
  const _StatusMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(height: 14),
        Text(label,
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AdviceList extends StatelessWidget {
  const _AdviceList({required this.items});
  final List<_AdviceItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items
          .map((item) => Column(
                children: [
                  _AdviceListItem(item: item),
                  const SizedBox(height: 12),
                ],
              ))
          .toList(),
    );
  }
}

class _AdviceItem {
  const _AdviceItem({
    required this.icon,
    required this.label,
    required this.description,
  });

  final IconData icon;
  final String label;
  final String description;
}

class _AdviceListItem extends StatelessWidget {
  const _AdviceListItem({required this.item});
  final _AdviceItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.border.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.label,
                    style: AppTextStyles.subheading.copyWith(fontSize: 16)),
                const SizedBox(height: 6),
                Text(item.description,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    )),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _EmergencyRow extends StatelessWidget {
  const _EmergencyRow({required this.label, required this.number});
  final String label;
  final String number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.severe.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.severe.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.phone, color: AppColors.severe, size: 22),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              Text(
                number,
                style: AppTextStyles.heading.copyWith(
                  color: AppColors.severe,
                  fontSize: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
