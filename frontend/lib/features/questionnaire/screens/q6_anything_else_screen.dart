// FILE: lib/features/questionnaire/screens/q6_anything_else_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:go_router/go_router.dart';
import 'package:saca_app/features/questionnaire/models/user_response_data.dart';
import 'package:dio/dio.dart';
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

class Q6AnythingElseScreen extends ConsumerStatefulWidget {
  const Q6AnythingElseScreen({super.key});

  @override
  ConsumerState<Q6AnythingElseScreen> createState() =>
      _Q6AnythingElseScreenState();
}

class _Q6AnythingElseScreenState extends ConsumerState<Q6AnythingElseScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isRecording = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    _controller.text = session.additionalNotes;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSubmit() async {
    setState(() => _isLoading = true);

    ref
        .read(triageSessionProvider.notifier)
        .setAdditionalNotes(_controller.text.trim());
    String jsonString = jsonEncode(UserResponseData(
            appLanguage: ref.read(languageProvider),
            triageSession: ref.read(triageSessionProvider))
        .toJson());

    final dio = Dio();

    try {
      final response = await dio.post(
        'http://localhost:8000/final_assessment',
        data: jsonDecode(jsonString),
        options: Options(
          headers: {
            'Content-Type': 'application/json',
          },
        ),
      );

      print('Response: ${response.data}');
      // context.go(RouteConstants.results);
    } on DioException catch (e) {
      print('Error: ${e.response?.data ?? e.message}');
      setState(() => _isLoading = false);
    }
  }

  void _toggleRecording() {
    setState(() => _isRecording = !_isRecording);
    if (!_isRecording) {
      _controller.text = 'No, that is all.';
      ref
          .read(triageSessionProvider.notifier)
          .setAdditionalNotes(_controller.text);
    }
  }

  void _onPictureSelected(String note) {
    setState(() {
      _controller.text = note;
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
      appBar: const SacaAppBar(questionNumber: 6, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'q6_heading',
                kriolKey: 'q6_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),
              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),
              Expanded(
                child: _buildInputContent(inputMode, loc),
              ),
              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 6),
              const SizedBox(height: 16),
              _isLoading
                  ? const CircularProgressIndicator()
                  : SacaButton(
                      label: loc.t('btn_submit'),
                      onPressed: _onSubmit,
                      enabled: true, // Always optional
                      icon: Icons.send_rounded,
                      backgroundColor: AppColors.primary,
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
        GestureDetector(
          onTap: _toggleRecording,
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
              : 'Tap to speak any other notes (Optional)',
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
                hintText: loc.t('q6_hint'),
                alignLabelWithHint: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
              onChanged: (value) {
                ref
                    .read(triageSessionProvider.notifier)
                    .setAdditionalNotes(value.trim());
              },
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildPictureInput(AppLocalizations loc) {
    final notes = [
      {'label': 'Nothing else', 'icon': Icons.thumb_up_alt},
      {'label': 'Need water', 'icon': Icons.water_drop},
      {'label': 'Feel cold', 'icon': Icons.ac_unit},
      {'label': 'Feel hot', 'icon': Icons.local_fire_department},
    ];

    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
            ),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final item = notes[index];
              final label = item['label'] as String;
              final icon = item['icon'] as IconData;
              final isSelected = _controller.text == label;

              return GestureDetector(
                onTap: () => _onPictureSelected(label),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withOpacity(0.1)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 2 : 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 40,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        label,
                        style: AppTextStyles.bodyBold.copyWith(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
                  .animate()
                  .fadeIn(delay: (200 + index * 50).ms, duration: 300.ms);
            },
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          height: 100,
          child: TextField(
            controller: _controller,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: AppTextStyles.body,
            decoration: const InputDecoration(
              hintText: 'Or type here...',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16),
            ),
            onChanged: (value) => setState(() {}),
          ),
        ),
      ],
    );
  }
}
