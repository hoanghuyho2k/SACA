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

class Q1ProblemScreen extends ConsumerStatefulWidget {
  const Q1ProblemScreen({super.key});

  @override
  ConsumerState<Q1ProblemScreen> createState() => _Q1ProblemScreenState();
}

class _Q1ProblemScreenState extends ConsumerState<Q1ProblemScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isRecording = false;

  final SpeechToText _speech = SpeechToText();
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    _controller.text = session.problemDescription;
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    // Request microphone permission at runtime — manifest alone isn't enough on Android 6+
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      debugPrint('STT: Microphone permission denied ($status)');
      return;
    }

    final enabled = await _speech.initialize(
      debugLogging: true,
      onError: (error) {
        debugPrint('STT error: $error');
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
        .setProblemDescription(_controller.text.trim());
    context.go(RouteConstants.q2Duration);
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
          onDevice: true,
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
          .setProblemDescription(_controller.text.trim());
    }
  }

  void _onPictureSelected(String problem) {
    setState(() {
      _controller.text = problem;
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
      appBar: const SacaAppBar(questionNumber: 1, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'q1_heading',
                kriolKey: 'q1_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),

              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),

              // ── Input area ────────────────────────────────────
              Expanded(
                child: _buildInputContent(inputMode, loc),
              ),

              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 1),
              const SizedBox(height: 16),

              // ── Next button ───────────────────────────────────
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
                  : loc.t('q1_voice_prompt'),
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
              decoration: InputDecoration(
                hintText: loc.t('q1_hint'),
                alignLabelWithHint: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
              onChanged: (value) {
                setState(() {});
                ref
                    .read(triageSessionProvider.notifier)
                    .setProblemDescription(value.trim());
              },
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildPictureInput(AppLocalizations loc) {
    final problems = [
      {'en': 'Fever', 'kr': 'Hat bodi', 'image': 'assets/images/fever.png'},
      {'en': 'Cough', 'kr': 'Kof', 'image': 'assets/images/cough.png'},
      {'en': 'Pain', 'kr': 'Pein', 'image': 'assets/images/pain.png'},
      {'en': 'Nausea', 'kr': 'Sik beli', 'image': 'assets/images/nausea.png'},
      {'en': 'Dizzy', 'kr': 'Ed swimim', 'image': 'assets/images/dizzy.png'},
      {'en': 'Bleeding', 'kr': 'Blad', 'image': 'assets/images/bleeding.png'},
      {'en': 'Fatigue', 'kr': 'Hat bodi', 'image': 'assets/images/fatigue.png'},
      {
        'en': 'Breathless',
        'kr': 'Kof',
        'image': 'assets/images/breathless.png'
      },
      {'en': 'Headache', 'kr': 'Pein', 'image': 'assets/images/headache.png'},
      {
        'en': 'Vomiting',
        'kr': 'Sik beli',
        'image': 'assets/images/vomiting.png'
      },
      {'en': 'Rash', 'kr': 'Ed swimim', 'image': 'assets/images/rash.png'},
      {'en': 'Swelling', 'kr': 'Blad', 'image': 'assets/images/swelling.png'},
      {
        'en': 'Diarrhea',
        'kr': 'Ed swimim',
        'image': 'assets/images/diarrhea.png'
      },
    ];

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 171 / 104,
      ),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: problems.length,
      itemBuilder: (context, index) {
        final item = problems[index];
        final labelEn = item['en'] as String;
        final labelKr = item['kr'] as String;
        final imagePath = item['image'] as String;
        final isSelected = _controller.text == labelEn;

        return GestureDetector(
          onTap: () => _onPictureSelected(labelEn),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withOpacity(0.1)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: 1.5,
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Text content on the left
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        labelEn,
                        style: AppTextStyles.bodyBold.copyWith(
                          fontSize: 14,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        labelKr,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Image on the right
                Positioned(
                  right: 0,
                  bottom: 0,
                  top: 0,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(16),
                    ),
                    child: Image.asset(
                      imagePath,
                      width: 90,
                      fit: BoxFit.contain,
                      alignment: Alignment.centerRight,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(delay: (50 + (index % 6) * 50).ms, duration: 300.ms);
      },
    );
  }
}
