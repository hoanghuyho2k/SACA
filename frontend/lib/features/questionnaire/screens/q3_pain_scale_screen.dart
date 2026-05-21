// FILE: lib/features/questionnaire/screens/q3_pain_scale_screen.dart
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

class Q3PainScaleScreen extends ConsumerStatefulWidget {
  const Q3PainScaleScreen({super.key});

  @override
  ConsumerState<Q3PainScaleScreen> createState() => _Q3PainScaleScreenState();
}

class _Q3PainScaleScreenState extends ConsumerState<Q3PainScaleScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isRecording = false;
  int _selectedScore = 0;

  final SpeechToText _speech = SpeechToText();
  bool _speechEnabled = false;

  int? _extractPainScoreFromSpeech(String text) {
    final lower = text.toLowerCase().trim();

    final wordMap = {
      'one': 1,
      'two': 2,
      'three': 3,
      'four': 4,
      'five': 5,
      'six': 6,
      'seven': 7,
      'eight': 8,
      'nine': 9,
      'ten': 10,
    };

    final digitMatches = RegExp(r'\b(10|[1-9])\b')
        .allMatches(lower)
        .map((m) => int.tryParse(m.group(0)!))
        .whereType<int>()
        .toList();

    if (digitMatches.isNotEmpty) {
      return digitMatches.last.clamp(1, 10);
    }

    for (final entry in wordMap.entries) {
      if (RegExp('\\b${entry.key}\\b').hasMatch(lower)) {
        return entry.value;
      }
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    if (session.painScore > 0) {
      _selectedScore = session.painScore;
      _controller.text = _selectedScore.toString();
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
    _controller.dispose();
    _speech.stop();
    super.dispose();
  }

  bool get _canProceed => _selectedScore > 0;

  void _onNext() {
    if (_selectedScore == 0) return;
    ref.read(triageSessionProvider.notifier).setPainScore(_selectedScore);
    context.go(RouteConstants.q4Medicine);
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
      'STT result: "${result.recognizedWords}" final=${result.finalResult}',
    );

    final recognizedText = result.recognizedWords.trim();
    final score = _extractPainScoreFromSpeech(recognizedText);

    setState(() {
      _controller.value = TextEditingValue(
        text: recognizedText,
        selection: TextSelection.collapsed(
          offset: recognizedText.length,
        ),
      );

      if (score != null) {
        _selectedScore = score;
        _controller.text = score.toString();
        _controller.selection = TextSelection.collapsed(
          offset: _controller.text.length,
        );
      }
    });

    if (score != null) {
      ref.read(triageSessionProvider.notifier).setPainScore(score);
    }
  }

  void _onPictureSelected(int score) {
    setState(() {
      _selectedScore = score;
      _controller.text = score.toString();
    });
  }

  String _severityLabelKey() {
    if (_selectedScore <= 3) return 'q3_mild';
    if (_selectedScore <= 6) return 'q3_moderate';
    return 'q3_severe';
  }

  String _severityAltKey() {
    if (_selectedScore <= 3) return 'q3_mild_alt';
    if (_selectedScore <= 6) return 'q3_moderate_alt';
    return 'q3_severe_alt';
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);
    final session = ref.watch(triageSessionProvider);
    final inputMode = session.inputMode;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const SacaAppBar(questionNumber: 3, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'q3_heading',
                kriolKey: 'q3_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),
              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),
              Expanded(
                child: _buildInputContent(inputMode, loc),
              ),
              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 3),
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
                  : 'Say a number between 1 and 10',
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
              textAlign: TextAlign.center,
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
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: AppTextStyles.display.copyWith(color: AppColors.primary),
              decoration: const InputDecoration(
                hintText: 'Enter 1-10',
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(16),
              ),
              onChanged: (value) {
                final intVal = int.tryParse(value.trim());
                if (intVal != null && intVal >= 1 && intVal <= 10) {
                  setState(() => _selectedScore = intVal);
                  ref.read(triageSessionProvider.notifier).setPainScore(intVal);
                } else {
                  setState(() => _selectedScore = 0);
                }
              },
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildPictureInput(AppLocalizations loc) {
    return Column(
      children: [
        Text(
          'Tap the number that best fits.',
          style: AppTextStyles.bodyBold,
        ),
        Text(
          'Tapim da namba',
          style: AppTextStyles.kriolLightBg,
        ),
        const SizedBox(height: 24),

        // Gradient Bar
        Container(
          height: 16,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: const LinearGradient(
              colors: [
                AppColors.painLow,
                AppColors.painMid,
                AppColors.painHigh,
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('None',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.painLow)),
                Text('No pain',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
            Column(
              children: [
                Text('A bit',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.painMid)),
                Text('Lil bit',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
            Column(
              children: [
                Text('Sore',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.secondary)),
                Text('Sore',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Worst',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.painHigh)),
                Text('Wes pain',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),

        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 10,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final int score = index + 1;
              final bool isSelected = _selectedScore == score;
              final Color boxColor = AppColors.painScaleColor(score);

              return GestureDetector(
                onTap: () => _onPictureSelected(score),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: isSelected ? 48 : 36,
                  height: isSelected ? 56 : 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: boxColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? Colors.white : boxColor,
                      width: isSelected ? 2.5 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: boxColor.withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    '$score',
                    style: AppTextStyles.bodyBold.copyWith(
                      fontSize: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: (80 * index).ms, duration: 300.ms);
            },
          ),
        ),

        const SizedBox(height: 32),

        if (_selectedScore > 0) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: Column(
              children: [
                BilingualText(
                  englishKey: _severityLabelKey(),
                  kriolKey: _severityAltKey(),
                  headingStyle: AppTextStyles.subheading.copyWith(
                    color: AppColors.painScaleColor(_selectedScore),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 44,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.painScaleColor(_selectedScore),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_selectedScore',
                    style: AppTextStyles.bodyBold.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          )
              .animate()
              .fadeIn(duration: 300.ms)
              .scale(begin: const Offset(0.9, 0.9)),
        ],
      ],
    );
  }
}
