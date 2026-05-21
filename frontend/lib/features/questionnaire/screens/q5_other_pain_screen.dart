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

class Q5OtherPainScreen extends ConsumerStatefulWidget {
  const Q5OtherPainScreen({super.key});

  @override
  ConsumerState<Q5OtherPainScreen> createState() => _Q5OtherPainScreenState();
}

class _Q5OtherPainScreenState extends ConsumerState<Q5OtherPainScreen> {
  bool? _hasOtherPain;
  final TextEditingController _textController = TextEditingController();
  bool _isRecording = false;

  final SpeechToText _speech = SpeechToText();
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    _hasOtherPain = session.hasOtherPain;
    if (_hasOtherPain != null) {
      _textController.text = _hasOtherPain! ? 'Yes' : 'No';
    }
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
    _textController.dispose();
    _speech.stop();
    super.dispose();
  }

  bool get _canProceed {
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture) {
      return _textController.text.trim().isNotEmpty;
    }
    return _hasOtherPain != null;
  }

  void _onNext() {
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture) {
      final text = _textController.text.trim().toLowerCase();
      final hasOtherPain =
          text == 'yes' || text.contains('yes') || text.contains('yeah');
      ref.read(triageSessionProvider.notifier).setHasOtherPain(hasOtherPain);
      if (hasOtherPain) {
        context.go(RouteConstants.bodyMap);
      } else {
        context.go(RouteConstants.q6AnythingElse);
      }
    } else {
      ref.read(triageSessionProvider.notifier).setHasOtherPain(_hasOtherPain!);
      if (_hasOtherPain == true) {
        context.go(RouteConstants.bodyMap);
      } else {
        context.go(RouteConstants.q6AnythingElse);
      }
    }
  }

  Future<void> _toggleRecording() async {
    if (!_speechEnabled) return;

    if (_isRecording) {
      await _speech.stop();
      setState(() => _isRecording = false);
    } else {
      setState(() => _isRecording = true);
      await _speech.cancel();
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
      _textController.value = TextEditingValue(
        text: result.recognizedWords,
        selection: TextSelection.collapsed(
          offset: result.recognizedWords.length,
        ),
      );
    });
    if (result.finalResult) {
      ref.read(triageSessionProvider.notifier).setHasOtherPain(
          _textController.text.trim().toLowerCase().contains('yes'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);
    final session = ref.watch(triageSessionProvider);
    final inputMode = session.inputMode;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const SacaAppBar(questionNumber: 5, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'q5_heading',
                kriolKey: 'q5_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),
              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),
              Expanded(
                child: _buildInputContent(inputMode, loc),
              ),
              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 5),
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
              ? (_textController.text.isEmpty ? '...' : _textController.text)
              : !_speechEnabled
                  ? 'Speech recognition not available on this device'
                  : 'Tap to answer if you have pain anywhere else',
          style: AppTextStyles.body.copyWith(
            color: _isRecording ? AppColors.severe : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        if (_textController.text.isNotEmpty && !_isRecording) ...[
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
              _textController.text,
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
              controller: _textController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: 'Type your answer here (Yes or No)',
                alignLabelWithHint: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildPictureInput(AppLocalizations loc) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: _OptionCard(
            label: loc.t('q5_yes'),
            icon: Icons.check_circle_outline,
            isSelected: _hasOtherPain == true,
            delay: 200,
            onTap: () => setState(() => _hasOtherPain = true),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _OptionCard(
            label: loc.t('q5_no'),
            icon: Icons.cancel_outlined,
            isSelected: _hasOtherPain == false,
            delay: 300,
            onTap: () => setState(() => _hasOtherPain = false),
          ),
        ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.delay,
    required this.onTap,
  });

  final String label;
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
        padding: const EdgeInsets.symmetric(vertical: 28),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusCard),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 36,
              color: isSelected ? AppColors.textOnPrimary : AppColors.primary,
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: AppTextStyles.heading.copyWith(
                color: isSelected
                    ? AppColors.textOnPrimary
                    : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 350.ms).scale(
          begin: const Offset(0.93, 0.93),
          end: const Offset(1.0, 1.0),
          delay: delay.ms,
          duration: 350.ms,
        );
  }
}
