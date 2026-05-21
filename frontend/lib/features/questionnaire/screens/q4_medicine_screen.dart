// FILE: lib/features/questionnaire/screens/q4_medicine_screen.dart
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

class Q4MedicineScreen extends ConsumerStatefulWidget {
  const Q4MedicineScreen({super.key});

  @override
  ConsumerState<Q4MedicineScreen> createState() => _Q4MedicineScreenState();
}

class _Q4MedicineScreenState extends ConsumerState<Q4MedicineScreen> {
  bool? _hasTaken;
  final TextEditingController _medicineController = TextEditingController();
  bool _isRecording = false;

  final SpeechToText _speech = SpeechToText();
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    _hasTaken = session.hasTakenMedicine;
    _medicineController.text = session.medicineName;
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
    _medicineController.dispose();
    _speech.stop();
    super.dispose();
  }

  bool get _canProceed {
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture) {
      return _medicineController.text.trim().isNotEmpty;
    }
    return _hasTaken != null;
  }

  void _onNext() {
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture) {
      final text = _medicineController.text.trim().toLowerCase();
      final hasTaken = text != 'no' && text != 'none' && text.isNotEmpty;
      ref.read(triageSessionProvider.notifier).setHasTakenMedicine(hasTaken);
      ref
          .read(triageSessionProvider.notifier)
          .setMedicineName(hasTaken ? text : '');
    } else {
      ref.read(triageSessionProvider.notifier).setHasTakenMedicine(_hasTaken!);
      if (_hasTaken == true) {
        ref
            .read(triageSessionProvider.notifier)
            .setMedicineName(_medicineController.text.trim());
      } else {
        ref.read(triageSessionProvider.notifier).setMedicineName('');
      }
    }
    context.go(RouteConstants.q5OtherPain);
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
      _medicineController.value = TextEditingValue(
        text: result.recognizedWords,
        selection: TextSelection.collapsed(
          offset: result.recognizedWords.length,
        ),
      );
    });
    if (result.finalResult) {
      ref
          .read(triageSessionProvider.notifier)
          .setMedicineName(_medicineController.text.trim());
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
      appBar: const SacaAppBar(questionNumber: 4, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'q4_heading',
                kriolKey: 'q4_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),
              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),
              Expanded(
                child: _buildInputContent(inputMode, loc),
              ),
              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 4),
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
              ? (_medicineController.text.isEmpty
                  ? '...'
                  : _medicineController.text)
              : !_speechEnabled
                  ? 'Speech recognition not available on this device'
                  : 'Tap to answer if you have taken medicine',
          style: AppTextStyles.body.copyWith(
            color: _isRecording ? AppColors.severe : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        if (_medicineController.text.isNotEmpty && !_isRecording) ...[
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
              _medicineController.text,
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
              controller: _medicineController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: 'Type your answer here (e.g. Yes, Panadol or No)',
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
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _YesNoCard(
                label: loc.t('q4_yes'),
                isSelected: _hasTaken == true,
                delay: 200,
                onTap: () => setState(() => _hasTaken = true),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _YesNoCard(
                label: loc.t('q4_no'),
                isSelected: _hasTaken == false,
                delay: 300,
                onTap: () => setState(() {
                  _hasTaken = false;
                  _medicineController.clear();
                }),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          child: _hasTaken == true
              ? Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BilingualText(
                        englishKey: 'q4_which',
                        kriolKey: 'q4_which_alt',
                        headingStyle: AppTextStyles.subheading,
                        textAlign: TextAlign.left,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: AppColors.border, width: 1.5),
                        ),
                        child: TextField(
                          controller: _medicineController,
                          style: AppTextStyles.body,
                          decoration: InputDecoration(
                            hintText: loc.t('q4_hint'),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.1, end: 0)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _YesNoCard extends StatelessWidget {
  const _YesNoCard({
    required this.label,
    required this.isSelected,
    required this.delay,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final int delay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: AppConstants.languageButtonMinHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusButton),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: AppTextStyles.heading.copyWith(
            color: isSelected ? AppColors.textOnPrimary : AppColors.textPrimary,
          ),
        ),
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 350.ms).scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1.0, 1.0),
          delay: delay.ms,
          duration: 350.ms,
        );
  }
}
