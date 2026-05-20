// FILE: lib/features/questionnaire/screens/body_map_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

class BodyMapScreen extends ConsumerStatefulWidget {
  const BodyMapScreen({super.key});

  @override
  ConsumerState<BodyMapScreen> createState() => _BodyMapScreenState();
}

class _BodyMapScreenState extends ConsumerState<BodyMapScreen> {
  bool _showFront = true;
  final TextEditingController _textController = TextEditingController();
  bool _isRecording = false;

  // ── SHARED LAYOUT CONSTANTS (used by zones and painter) ──────────────────
  static const double headTopFrac    = 0.030;
  static const double headHFrac      = 0.120;
  static const double headWFrac      = 0.210;
  static const double neckTopFrac    = 0.150;
  static const double neckBotFrac    = 0.192;
  static const double neckWHalfFrac  = 0.052;
  static const double shoulderYFrac  = 0.192;
  static const double chestYFrac     = 0.320;
  static const double waistYFrac     = 0.420;
  static const double hipYFrac       = 0.540;
  static const double kneeYFrac      = 0.740;
  static const double ankleYFrac     = 0.900;
  static const double footBotFrac    = 0.975;
  static const double armOuterX      = 0.100;
  static const double armInnerXL     = 0.265;
  static const double armInnerXR     = 0.735;
  static const double armBotYFrac    = 0.535;
  static const double handHFrac      = 0.090;

  static final List<_BodyZone> _frontZones = [
    // ── HEAD ──────────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'head',
      rectBuilder: (s) => Rect.fromCenter(
        center: Offset(s.width * 0.500, s.height * 0.090),
        width: s.width * 0.210,
        height: s.height * 0.120,
      ),
    ),

    // ── NECK ──────────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'neck',
      rectBuilder: (s) => Rect.fromCenter(
        center: Offset(s.width * 0.500, s.height * 0.170),
        width: s.width * 0.100,
        height: s.height * 0.044,
      ),
    ),

    // ── CHEST ─────────────────────────────────────────────────────────────────
    // Spans shoulder line to chest line; tapered slightly wider at top.
    _BodyZone(
      key: 'chest',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.310,
        s.height * 0.195,
        s.width * 0.380,
        s.height * 0.120,
      ),
    ),

    // ── STOMACH ───────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'stomach',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.330,
        s.height * 0.318,
        s.width * 0.340,
        s.height * 0.100,
      ),
    ),

    // ── ABDOMEN ───────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'abdomen',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.355,
        s.height * 0.422,
        s.width * 0.290,
        s.height * 0.112,
      ),
    ),

    // ── LEFT ARM ──────────────────────────────────────────────────────────────
    // Runs from shoulder line to just above hand zone.
    _BodyZone(
      key: 'left arm',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.100,
        s.height * 0.200,
        s.width * 0.165,
        s.height * 0.330,
      ),
    ),

    // ── RIGHT ARM ─────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right arm',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.735,
        s.height * 0.200,
        s.width * 0.165,
        s.height * 0.330,
      ),
    ),

    // ── LEFT HAND ─────────────────────────────────────────────────────────────
    // Dual-rect trick: same key 'hands' on both sides.
    // Tapping either side toggles the same selection state.
    _BodyZone(
      key: 'hands',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.100,
        s.height * 0.535,
        s.width * 0.165,
        s.height * 0.090,
      ),
    ),

    // ── RIGHT HAND ────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'hands', // same key — intentional; both toggle the same body part
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.735,
        s.height * 0.535,
        s.width * 0.165,
        s.height * 0.090,
      ),
    ),

    // ── LEFT LEG ──────────────────────────────────────────────────────────────
    // Starts at hip, ends just above foot zone.
    _BodyZone(
      key: 'left leg',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.265,
        s.height * 0.545,
        s.width * 0.195,
        s.height * 0.340,
      ),
    ),

    // ── RIGHT LEG ─────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right leg',
      rectBuilder: (s) => Rect.fromLTWH(
        s.width * 0.540,
        s.height * 0.545,
        s.width * 0.195,
        s.height * 0.340,
      ),
    ),

    // ── LEFT FOOT ─────────────────────────────────────────────────────────────
    // Dual-rect trick: same key 'feet' on both sides.
    _BodyZone(
      key: 'feet',
      rectBuilder: (s) => Rect.fromCenter(
        center: Offset(s.width * 0.360, s.height * 0.938),
        width: s.width * 0.190,
        height: s.height * 0.072,
      ),
    ),

    // ── RIGHT FOOT ────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'feet', // same key — intentional
      rectBuilder: (s) => Rect.fromCenter(
        center: Offset(s.width * 0.640, s.height * 0.938),
        width: s.width * 0.190,
        height: s.height * 0.072,
      ),
    ),
  ];

  static final List<_BodyZone> _backZones = [
    // ── HEAD ──────────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'head',
      rectBuilder: (s) => Rect.fromCenter(
        center: Offset(s.width * 0.500, s.height * (headTopFrac + headHFrac / 2)),
        width: s.width * headWFrac,
        height: s.height * headHFrac,
      ),
    ),

    // ── NECK ──────────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'neck',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * (0.500 - neckWHalfFrac),
        s.height * neckTopFrac,
        s.width * (0.500 + neckWHalfFrac),
        s.height * neckBotFrac,
      ),
    ),

    // ── LEFT SHOULDER ─────────────────────────────────────────────────────────
    _BodyZone(
      key: 'left shoulder',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.220,
        s.height * shoulderYFrac,
        s.width * 0.420,
        s.height * (shoulderYFrac + 0.080),
      ),
    ),

    // ── RIGHT SHOULDER ────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right shoulder',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.580,
        s.height * shoulderYFrac,
        s.width * 0.780,
        s.height * (shoulderYFrac + 0.080),
      ),
    ),

    // ── UPPER BACK ────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'upper back',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.320,
        s.height * (shoulderYFrac + 0.080),
        s.width * 0.680,
        s.height * chestYFrac,
      ),
    ),

    // ── LOWER BACK ────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'lower back',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.340,
        s.height * chestYFrac,
        s.width * 0.660,
        s.height * hipYFrac,
      ),
    ),

    // ── LEFT ARM ──────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'left arm',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * armOuterX,
        s.height * shoulderYFrac,
        s.width * armInnerXL,
        s.height * armBotYFrac,
      ),
    ),

    // ── RIGHT ARM ─────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right arm',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * armInnerXR,
        s.height * shoulderYFrac,
        s.width * (1.0 - armOuterX),
        s.height * armBotYFrac,
      ),
    ),

    // ── LEFT HAND ─────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'left hand',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * armOuterX,
        s.height * armBotYFrac,
        s.width * armInnerXL,
        s.height * (armBotYFrac + handHFrac),
      ),
    ),

    // ── RIGHT HAND ────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right hand',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * armInnerXR,
        s.height * armBotYFrac,
        s.width * (1.0 - armOuterX),
        s.height * (armBotYFrac + handHFrac),
      ),
    ),

    // ── LEFT LEG ──────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'left leg',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.265,
        s.height * hipYFrac,
        s.width * 0.465,
        s.height * ankleYFrac,
      ),
    ),

    // ── RIGHT LEG ─────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right leg',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.535,
        s.height * hipYFrac,
        s.width * 0.735,
        s.height * ankleYFrac,
      ),
    ),

    // ── LEFT FOOT ─────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'left foot',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.265,
        s.height * ankleYFrac,
        s.width * 0.360,
        s.height * footBotFrac,
      ),
    ),

    // ── RIGHT FOOT ────────────────────────────────────────────────────────────
    _BodyZone(
      key: 'right foot',
      rectBuilder: (s) => Rect.fromLTRB(
        s.width * 0.640,
        s.height * ankleYFrac,
        s.width * 0.735,
        s.height * footBotFrac,
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture && session.selectedBodyParts.isNotEmpty) {
      _textController.text = session.selectedBodyParts.join(', ');
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  bool get _canProceed {
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture) {
      return _textController.text.trim().isNotEmpty;
    }
    return session.selectedBodyParts.isNotEmpty;
  }

  void _onNext() {
    final session = ref.read(triageSessionProvider);
    if (session.inputMode != InputMode.picture) {
      // For text/voice, store the entered text in the body parts list
      final text = _textController.text.trim();
      ref.read(triageSessionProvider.notifier).toggleBodyPart(text);
    }
    context.go(RouteConstants.q6AnythingElse);
  }

  void _toggleRecording() {
    setState(() => _isRecording = !_isRecording);
    if (!_isRecording) {
      _textController.text = 'My left shoulder';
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
      appBar: const SacaAppBar(questionNumber: 7, totalQuestions: 7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.screenPaddingH,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const BilingualText(
                englishKey: 'body_map_heading',
                kriolKey: 'body_map_heading_alt',
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 16),
              
              const ReadAloudTag().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 12),

              Expanded(
                child: _buildInputContent(inputMode, loc, session.selectedBodyParts),
              ),

              const SizedBox(height: 16),
              const ProgressIndicatorDots(currentStep: 7),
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

  Widget _buildInputContent(InputMode mode, AppLocalizations loc, List<String> selectedParts) {
    switch (mode) {
      case InputMode.voice:
        return _buildVoiceInput(loc);
      case InputMode.text:
        return _buildTextInput(loc);
      case InputMode.picture:
        return _buildPictureInput(loc, selectedParts);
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
                  ? AppColors.severe.withAlpha(38)
                  : AppColors.primary.withAlpha(26),
              shape: BoxShape.circle,
              border: Border.all(
                color: _isRecording ? AppColors.severe : AppColors.primary,
                width: 3,
              ),
              boxShadow: _isRecording
                  ? [
                      BoxShadow(
                        color: AppColors.severe.withAlpha(77),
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
        ).animate(onPlay: _isRecording ? (c) => c.repeat(reverse: true) : null).scale(
              begin: const Offset(1.0, 1.0),
              end: const Offset(1.08, 1.08),
              duration: 800.ms,
            ),
        const SizedBox(height: 20),
        Text(
          _isRecording
              ? (_textController.text.isEmpty ? '...' : _textController.text)
              : 'Tap to speak where it hurts',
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
              decoration: const InputDecoration(
                hintText: 'Type your answer here (e.g. Left arm)',
                alignLabelWithHint: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(16),
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildPictureInput(AppLocalizations loc, List<String> selectedParts) {
    final zones = _showFront ? _frontZones : _backZones;

    return Column(
      children: [
        _FrontBackToggle(
          showFront: _showFront,
          frontLabel: loc.t('body_front'),
          backLabel: loc.t('body_back'),
          onToggle: (val) => setState(() => _showFront = val),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const double imageAspectRatio = 733 / 842;
              final double maxWidth = constraints.maxWidth;
              final double maxHeight = constraints.maxHeight;
              final double fittedWidth = maxWidth;
              final double fittedHeight = fittedWidth / imageAspectRatio;
              final bool fitsByWidth = fittedHeight <= maxHeight;
              final double width = fitsByWidth ? fittedWidth : maxHeight * imageAspectRatio;
              final double height = fitsByWidth ? fittedHeight : maxHeight;

              return Center(
                child: SizedBox(
                  width: width,
                  height: height,
                  child: Stack(
                    children: [
                      CustomPaint(
                        size: Size(width, height),
                        painter: _BodyOutlinePainter(isFront: _showFront),
                      ),
                      ...zones.map((zone) {
                        final rect = zone.rectBuilder(Size(width, height));
                        final isActive = selectedParts.contains(zone.key);

                        return _InteractiveZone(
                          rect: rect,
                          isActive: isActive,
                          onTap: () => ref
                              .read(triageSessionProvider.notifier)
                              .toggleBodyPart(zone.key),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (selectedParts.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: selectedParts.map((key) {
                return Chip(
                  label: Text(
                    key[0].toUpperCase() + key.substring(1),
                    style: AppTextStyles.caption.copyWith(color: AppColors.textOnPrimary),
                  ),
                  backgroundColor: AppColors.primary,
                  deleteIcon: const Icon(Icons.close, size: 16, color: Colors.white70),
                  onDeleted: () => ref.read(triageSessionProvider.notifier).toggleBodyPart(key),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusChip),
                  ),
                  side: BorderSide.none,
                );
              }).toList(),
            ),
          ).animate().fadeIn(duration: 300.ms),
      ],
    );
  }
}

// ── Data class for body zones ───────────────────────────────────────────────
class _BodyZone {
  const _BodyZone({
    required this.key,
    required this.rectBuilder,
  });

  final String key;
  final Rect Function(Size size) rectBuilder;
}

// ── Front/Back toggle widget ────────────────────────────────────────────────
class _FrontBackToggle extends StatelessWidget {
  const _FrontBackToggle({
    required this.showFront,
    required this.frontLabel,
    required this.backLabel,
    required this.onToggle,
  });

  final bool showFront;
  final String frontLabel;
  final String backLabel;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToggleSegment(
            label: frontLabel,
            isActive: showFront,
            onTap: () => onToggle(true),
          ),
          _ToggleSegment(
            label: backLabel,
            isActive: !showFront,
            onTap: () => onToggle(false),
          ),
        ],
      ),
    );
  }
}

class _ToggleSegment extends StatelessWidget {
  const _ToggleSegment({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodyBold.copyWith(
            color: isActive ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ── Interactive Zone Widget ────────────────────────────────────────────────
class _InteractiveZone extends StatefulWidget {
  const _InteractiveZone({
    required this.rect,
    required this.isActive,
    required this.onTap,
  });

  final Rect rect;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_InteractiveZone> createState() => _InteractiveZoneState();
}

class _InteractiveZoneState extends State<_InteractiveZone>
    with SingleTickerProviderStateMixin {
  bool _isHovering = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    if (widget.isActive) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _InteractiveZone oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isActive && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isActive) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: widget.rect.left,
      top: widget.rect.top,
      width: widget.rect.width,
      height: widget.rect.height,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) {
              final pulse = 1 + (_pulseController.value * 0.08);

              return Transform.scale(
                scale: widget.isActive ? pulse : 1.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: widget.isActive
                        ? AppColors.primary.withAlpha((0.35 * 255).round())
                        : _isHovering
                            ? AppColors.primary.withAlpha((0.15 * 255).round())
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: widget.isActive
                          ? AppColors.primary
                          : _isHovering
                              ? AppColors.primary.withAlpha((0.5 * 255).round())
                              : Colors.transparent,
                      width: 1.5,
                    ),
                    boxShadow: widget.isActive
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withAlpha((0.5 * 255).round()),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Body outline CustomPainter ──────────────────────────────────────────────
class _BodyOutlinePainter extends CustomPainter {
  _BodyOutlinePainter({required this.isFront});

  final bool isFront;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w * 0.500;

    // Use static constants from _BodyMapScreenState (shared with zones)
    final double shoulderY  = h * _BodyMapScreenState.shoulderYFrac;
    final double chestY     = h * _BodyMapScreenState.chestYFrac;
    final double waistY     = h * _BodyMapScreenState.waistYFrac;
    final double hipY       = h * _BodyMapScreenState.hipYFrac;
    final double kneeY      = h * _BodyMapScreenState.kneeYFrac;
    final double ankleY     = h * _BodyMapScreenState.ankleYFrac;
    final double footBotY   = h * _BodyMapScreenState.footBotFrac;
    final double armBotY    = h * _BodyMapScreenState.armBotYFrac;
    final double handBotY   = armBotY + h * _BodyMapScreenState.handHFrac;

    // Additional layout constants not needed for zones
    const double shoulderHW = 0.280; // half-width at shoulder
    const double waistHW    = 0.195;
    const double hipHW      = 0.175;
    const double ankleHW    = 0.065;
    const double footHW     = 0.095;
    const double neckBotY   = 0.192; // as fraction of height

    // ── PAINTS ────────────────────────────────────────────────────────────
    final fillPaint = Paint()
      ..color = AppColors.pictureModeCard.withAlpha(28) // ~11% opacity — very subtle fill
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = AppColors.pictureModeCard
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final detailPaint = Paint()
      ..color = AppColors.border.withAlpha(160)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // ── HEAD ──────────────────────────────────────────────────────────────
    final Rect headRect = Rect.fromCenter(
      center: Offset(cx, h * (_BodyMapScreenState.headTopFrac + _BodyMapScreenState.headHFrac / 2)),
      width: w * _BodyMapScreenState.headWFrac,
      height: h * _BodyMapScreenState.headHFrac,
    );
    canvas.drawOval(headRect, fillPaint);
    canvas.drawOval(headRect, outlinePaint);

    // Ear stubs (small circles either side)
    final double earY = h * (_BodyMapScreenState.headTopFrac + _BodyMapScreenState.headHFrac * 0.50);
    canvas.drawCircle(Offset(cx - w * (_BodyMapScreenState.headWFrac / 2 + 0.010), earY), w * 0.018, fillPaint);
    canvas.drawCircle(Offset(cx - w * (_BodyMapScreenState.headWFrac / 2 + 0.010), earY), w * 0.018, outlinePaint);
    canvas.drawCircle(Offset(cx + w * (_BodyMapScreenState.headWFrac / 2 + 0.010), earY), w * 0.018, fillPaint);
    canvas.drawCircle(Offset(cx + w * (_BodyMapScreenState.headWFrac / 2 + 0.010), earY), w * 0.018, outlinePaint);

    // ── NECK ──────────────────────────────────────────────────────────────
    final Path neckPath = Path()
      ..moveTo(cx - w * _BodyMapScreenState.neckWHalfFrac, h * _BodyMapScreenState.neckTopFrac)
      ..lineTo(cx - w * (_BodyMapScreenState.neckWHalfFrac + 0.010), h * _BodyMapScreenState.neckBotFrac)
      ..lineTo(cx + w * (_BodyMapScreenState.neckWHalfFrac + 0.010), h * _BodyMapScreenState.neckBotFrac)
      ..lineTo(cx + w * _BodyMapScreenState.neckWHalfFrac, h * _BodyMapScreenState.neckTopFrac)
      ..close();
    canvas.drawPath(neckPath, fillPaint);
    canvas.drawPath(neckPath, outlinePaint);

    // ── TORSO + LEGS (single smooth closed path) ───────────────────────────
    // Built with cubic Béziers so the shoulder→waist taper and leg split look
    // organic rather than angular.
    final double legGapHW = 0.012 * w; // gap at crotch between legs
    final double leftLegOuter  = cx - w * hipHW;
    final double rightLegOuter = cx + w * hipHW;

    final Path bodyPath = Path();

    // Start at left shoulder
    bodyPath.moveTo(cx - w * shoulderHW, shoulderY);

    // Left side: shoulder → waist (slight inward curve)
    bodyPath.cubicTo(
      cx - w * shoulderHW,       shoulderY + (waistY - shoulderY) * 0.35,
      cx - w * waistHW,          waistY - (waistY - shoulderY) * 0.15,
      cx - w * waistHW,          waistY,
    );

    // Left side: waist → left hip
    bodyPath.cubicTo(
      cx - w * waistHW,          waistY + (hipY - waistY) * 0.40,
      leftLegOuter,              hipY - (hipY - waistY) * 0.20,
      leftLegOuter,              hipY,
    );

    // Left leg outer edge: hip → ankle (tapers inward)
    bodyPath.cubicTo(
      leftLegOuter,              hipY  + (ankleY - hipY) * 0.30,
      cx - w * (ankleHW + 0.04), kneeY,
      cx - w * ankleHW,          ankleY,
    );

    // Left foot
    bodyPath.cubicTo(
      cx - w * (ankleHW - 0.01), ankleY + (footBotY - ankleY) * 0.40,
      cx - w * (footHW - 0.02),  footBotY - (footBotY - ankleY) * 0.20,
      cx - w * footHW,           footBotY,
    );

    // Foot bottom to crotch gap
    bodyPath.lineTo(cx - legGapHW, footBotY);
    bodyPath.lineTo(cx - legGapHW, hipY + (footBotY - hipY) * 0.05);

    // Right side (mirror) — crotch to right foot
    bodyPath.lineTo(cx + legGapHW, hipY + (footBotY - hipY) * 0.05);
    bodyPath.lineTo(cx + w * footHW, footBotY);

    // Right foot → ankle
    bodyPath.cubicTo(
      cx + w * (footHW - 0.02),  footBotY - (footBotY - ankleY) * 0.20,
      cx + w * (ankleHW - 0.01), ankleY + (footBotY - ankleY) * 0.40,
      cx + w * ankleHW,          ankleY,
    );

    // Right leg outer: ankle → hip
    bodyPath.cubicTo(
      cx + w * (ankleHW + 0.04), kneeY,
      rightLegOuter,             hipY  + (ankleY - hipY) * 0.30,
      rightLegOuter,             hipY,
    );

    // Right hip → waist
    bodyPath.cubicTo(
      rightLegOuter,             hipY - (hipY - waistY) * 0.20,
      cx + w * waistHW,          waistY + (hipY - waistY) * 0.40,
      cx + w * waistHW,          waistY,
    );

    // Right waist → shoulder
    bodyPath.cubicTo(
      cx + w * waistHW,          waistY - (waistY - shoulderY) * 0.15,
      cx + w * shoulderHW,       shoulderY + (waistY - shoulderY) * 0.35,
      cx + w * shoulderHW,       shoulderY,
    );

    bodyPath.close();
    canvas.drawPath(bodyPath, fillPaint);
    canvas.drawPath(bodyPath, outlinePaint);

    // ── ARMS (tapered trapezoid with rounded ends) ─────────────────────────
    // Left arm
    final RRect leftArm = RRect.fromLTRBR(
      w * _BodyMapScreenState.armOuterX,
      shoulderY,
      w * _BodyMapScreenState.armInnerXL,
      armBotY,
      Radius.circular(w * 0.040),
    );
    canvas.drawRRect(leftArm, fillPaint);
    canvas.drawRRect(leftArm, outlinePaint);

    // Right arm
    final RRect rightArm = RRect.fromLTRBR(
      w * _BodyMapScreenState.armInnerXR,
      shoulderY,
      w * (1.0 - _BodyMapScreenState.armOuterX),
      armBotY,
      Radius.circular(w * 0.040),
    );
    canvas.drawRRect(rightArm, fillPaint);
    canvas.drawRRect(rightArm, outlinePaint);

    // ── HANDS ─────────────────────────────────────────────────────────────
    final double handLeft1 = w * _BodyMapScreenState.armOuterX;
    final double handTop   = armBotY;
    final double handW     = w * (_BodyMapScreenState.armInnerXL - _BodyMapScreenState.armOuterX);

    final RRect leftHand = RRect.fromLTRBAndCorners(
      handLeft1, handTop, handLeft1 + handW, handBotY,
      topLeft: Radius.circular(w * 0.025),
      topRight: Radius.circular(w * 0.025),
      bottomLeft: Radius.circular(w * 0.055),
      bottomRight: Radius.circular(w * 0.055),
    );
    final RRect rightHand = RRect.fromLTRBAndCorners(
      w * _BodyMapScreenState.armInnerXR, handTop, w * (1.0 - _BodyMapScreenState.armOuterX), handBotY,
      topLeft: Radius.circular(w * 0.025),
      topRight: Radius.circular(w * 0.025),
      bottomLeft: Radius.circular(w * 0.055),
      bottomRight: Radius.circular(w * 0.055),
    );

    canvas.drawRRect(leftHand, fillPaint);
    canvas.drawRRect(leftHand, outlinePaint);
    canvas.drawRRect(rightHand, fillPaint);
    canvas.drawRRect(rightHand, outlinePaint);

    // Finger groove arcs on hands (subtle — just a top-center arc)
    void _drawFingerGroove(Rect handBounds) {
      final double midX = handBounds.left + handBounds.width / 2;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(midX, handBounds.top + 2), width: handBounds.width * 0.60, height: 10),
        0, 3.14159, false, detailPaint,
      );
    }
    _drawFingerGroove(leftHand.outerRect);
    _drawFingerGroove(rightHand.outerRect);

    // ── SHOULDER CAPS ─────────────────────────────────────────────────────
    // Small rounded cap circle where the arm meets the shoulder, making it
    // clear there's a joint here.
    canvas.drawCircle(Offset(cx - w * shoulderHW, shoulderY + h * 0.018), w * 0.028, fillPaint);
    canvas.drawCircle(Offset(cx - w * shoulderHW, shoulderY + h * 0.018), w * 0.028, outlinePaint);
    canvas.drawCircle(Offset(cx + w * shoulderHW, shoulderY + h * 0.018), w * 0.028, fillPaint);
    canvas.drawCircle(Offset(cx + w * shoulderHW, shoulderY + h * 0.018), w * 0.028, outlinePaint);

    // ── ANATOMICAL SEGMENTATION LINES ─────────────────────────────────────
    // These are intentionally subtle — they guide the eye without cluttering.
    void _hLine(double y, double halfW) =>
        canvas.drawLine(Offset(cx - halfW, y), Offset(cx + halfW, y), detailPaint);

    _hLine(chestY,  w * 0.230); // chest / stomach divide
    _hLine(waistY,  w * 0.185); // stomach / abdomen divide
    _hLine(hipY,    w * 0.155); // abdomen / leg divide
    _hLine(kneeY,   w * 0.110); // upper / lower leg divide

    // ── FRONT-SPECIFIC DETAILS ────────────────────────────────────────────
    if (isFront) {
      // Sternum line (subtle, dashed-style — drawn as short segments)
      final double sternumTop = shoulderY + h * 0.010;
      final double sternumBot = hipY - h * 0.015;
      const double dashLen = 8.0;
      const double gapLen  = 5.0;
      double y = sternumTop;
      while (y < sternumBot) {
        canvas.drawLine(Offset(cx, y), Offset(cx, (y + dashLen).clamp(0, sternumBot)), detailPaint);
        y += dashLen + gapLen;
      }

      // Collar bones (clavicle arcs)
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx - w * 0.14, shoulderY + h * 0.005), width: w * 0.22, height: h * 0.05),
        -0.60, 1.00, false, detailPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx + w * 0.14, shoulderY + h * 0.005), width: w * 0.22, height: h * 0.05),
        -2.54, 1.00, false, detailPaint,
      );

      // Navel dot
      canvas.drawCircle(Offset(cx, waistY + h * 0.030), 3.0, detailPaint);
    }

    // ── BACK-SPECIFIC DETAILS ─────────────────────────────────────────────
    if (!isFront) {
      // Spine (solid subtle line)
      canvas.drawLine(
        Offset(cx, shoulderY + h * 0.010),
        Offset(cx, hipY - h * 0.010),
        detailPaint,
      );

      // Shoulder blade arcs (scapula)
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx - w * 0.14, shoulderY + h * 0.07), width: w * 0.18, height: h * 0.12),
        0.40, 2.00, false, detailPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx + w * 0.14, shoulderY + h * 0.07), width: w * 0.18, height: h * 0.12),
        0.76, 2.00, false, detailPaint,
      );

      // Gluteal line (horizontal arc at base of lower back)
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, hipY - h * 0.015), width: w * 0.28, height: h * 0.06),
        0, 3.14159, false, detailPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BodyOutlinePainter oldDelegate) =>
      oldDelegate.isFront != isFront;
}
