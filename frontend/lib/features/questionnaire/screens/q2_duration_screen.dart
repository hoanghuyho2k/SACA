// FILE: lib/features/questionnaire/screens/q2_duration_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/route_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/bilingual_text.dart';
import '../../../core/widgets/progress_indicator_dots.dart';
import '../../../core/widgets/read_aloud_tag.dart';
import '../../../core/widgets/saca_app_bar.dart';
import '../../../core/widgets/saca_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/triage_session_provider.dart';
import '../models/triage_session.dart';

class Q2DurationScreen extends ConsumerStatefulWidget {
  const Q2DurationScreen({super.key});

  @override
  ConsumerState<Q2DurationScreen> createState() => _Q2DurationScreenState();
}

class _Q2DurationScreenState extends ConsumerState<Q2DurationScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isRecording = false;

  final SpeechToText _speech = SpeechToText();
  bool _speechEnabled = false;

  static const List<_DurationOption> _options = [
    _DurationOption(
        key: 'q2_today',
        altKey: 'q2_today_alt',
        value: 'today',
        icon: Icons.schedule),
    _DurationOption(
        key: 'q2_2_3_days',
        altKey: 'q2_2_3_days_alt',
        value: '2-3 days',
        icon: Icons.looks_two),
    _DurationOption(
        key: 'q2_1_week',
        altKey: 'q2_1_week_alt',
        value: '1 week',
        icon: Icons.filter_7),
    _DurationOption(
        key: 'q2_more_week',
        altKey: 'q2_more_week_alt',
        value: '>1 week',
        icon: Icons.date_range),
  ];

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    _controller.text = session.duration;
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      debugPrint('STT: Microphone permission denied ($status)');
      return;
    }

    final enabled = await _speech.initialize(
      debugLogging: true,
      onError: (error) {
        debugPrint('STT error: ${error.errorMsg} permanent=${error.permanent}');
        if (mounted) setState(() => _isRecording = false);
      },
      onStatus: (status) {
        debugPrint('STT status: $status');
        if (status == SpeechToText.doneStatus && mounted) {
          setState(() => _isRecording = false);
        }
      },
    );

    debugPrint(
        'STT enabled: $enabled, hasPermission: ${await _speech.hasPermission}');
    if (mounted) setState(() => _speechEnabled = enabled);
  }

  @override
  void dispose() {
    _controller.dispose();
    _speech.stop();
    super.dispose();
  }

  bool get _canProceed => _controller.text.trim().isNotEmpty;

  void _onNext() {
    ref
        .read(triageSessionProvider.notifier)
        .setDuration(_controller.text.trim());
    context.go(RouteConstants.q3PainScale);
  }

  Future<void> _toggleRecording() async {
    if (!_speechEnabled) return;

    if (_isRecording) {
      await _speech.stop();
      setState(() => _isRecording = false);
    } else {
      setState(() => _isRecording = true);
      await _speech.listen(
        onResult: _onSpeechResult,
        localeId: 'en_US',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 8),
        partialResults: true,
        cancelOnError: false,
        listenOptions: SpeechListenOptions(
          autoPunctuation: false,
          enableHapticFeedback: false,
        ),
      );
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    debugPrint(
        'STT result: "${result.recognizedWords}" final=${result.finalResult}');
    setState(() {
      _controller.value = TextEditingValue(
        text: result.recognizedWords,
        selection: TextSelection.collapsed(
          offset: result.recognizedWords.length,
        ),
      );
    });
    if (result.finalResult) {
      ref
          .read(triageSessionProvider.notifier)
          .setDuration(_controller.text.trim());
    }
  }

  void _onPictureSelected(String duration) {
    setState(() {
      _controller.text = duration;
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);
    final session = ref.watch(triageSessionProvider);
    final inputMode = session.inputMode;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const SacaAppBar(questionNumber: 2, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'q2_heading',
                kriolKey: 'q2_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),
              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),
              Expanded(
                child: _buildInputContent(inputMode, loc),
              ),
              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 2),
              const SizedBox(height: 16),
              SacaButton(
                label: loc.t('btn_next'),
                onPressed: _onNext,
                enabled: _canProceed,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputContent(InputMode mode, AppLocalizations loc) {
    switch (mode) {
      case InputMode.voice:
        return _buildVoiceInput(loc);
      case InputMode.text:
        return _buildTextInput(loc);
      case InputMode.picture:
        return _buildPictureInput(loc);
    }
  }

  Widget _buildVoiceInput(AppLocalizations loc) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Opacity(
          opacity: _speechEnabled ? 1.0 : 0.4,
          child: GestureDetector(
            onTap: _speechEnabled ? _toggleRecording : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: _isRecording ? 120 : 100,
              height: _isRecording ? 120 : 100,
              decoration: BoxDecoration(
                color: _isRecording
                    ? AppColors.severe.withOpacity(0.15)
                    : AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isRecording ? AppColors.severe : AppColors.primary,
                  width: 3,
                ),
                boxShadow: _isRecording
                    ? [
                        BoxShadow(
                          color: AppColors.severe.withOpacity(0.3),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                size: 48,
                color: _isRecording ? AppColors.severe : AppColors.primary,
              ),
            ),
          ),
        )
            .animate(
                onPlay: _isRecording ? (c) => c.repeat(reverse: true) : null)
            .scale(
              begin: const Offset(1.0, 1.0),
              end: const Offset(1.08, 1.08),
              duration: 800.ms,
            ),
        const SizedBox(height: 20),
        Text(
          _isRecording
              ? (_controller.text.isEmpty ? '...' : _controller.text)
              : !_speechEnabled
                  ? 'Speech recognition not available on this device'
                  : 'Tap to answer how long it has been going on',
          style: AppTextStyles.body.copyWith(
            color: _isRecording ? AppColors.severe : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        if (_controller.text.isNotEmpty && !_isRecording) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              _controller.text,
              style: AppTextStyles.body,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTextInput(AppLocalizations loc) {
    return Column(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: AppTextStyles.body,
              decoration: const InputDecoration(
                hintText: 'Type your answer here...',
                alignLabelWithHint: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(16),
              ),
              onChanged: (value) {
                setState(() {});
                ref
                    .read(triageSessionProvider.notifier)
                    .setDuration(value.trim());
              },
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildPictureInput(AppLocalizations loc) {
    return ListView.separated(
      itemCount: _options.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final opt = _options[index];
        final bool isSelected = _controller.text == opt.value;

        return _DurationCard(
          label: loc.t(opt.key),
          subLabel: loc.t(opt.altKey),
          icon: opt.icon,
          isSelected: isSelected,
          delay: 200 + index * 100,
          onTap: () => _onPictureSelected(opt.value),
        );
      },
    );
  }
}

class _DurationOption {
  const _DurationOption({
    required this.key,
    required this.altKey,
    required this.value,
    required this.icon,
  });

  final String key;
  final String altKey;
  final String value;
  final IconData icon;
}

class _DurationCard extends StatelessWidget {
  const _DurationCard({
    required this.label,
    required this.subLabel,
    required this.icon,
    required this.isSelected,
    required this.delay,
    required this.onTap,
  });

  final String label;
  final String subLabel;
  final IconData icon;
  final bool isSelected;
  final int delay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2.5 : 1.5,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.background,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodyBold.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subLabel,
                    style: AppTextStyles.kriolLightBg,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primary,
              size: 28,
            )
          ],
        ),
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 350.ms).slideX(
          begin: 0.05,
          end: 0,
          delay: delay.ms,
          duration: 350.ms,
        );
  }
}
