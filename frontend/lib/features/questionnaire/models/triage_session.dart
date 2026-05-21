// FILE: lib/features/questionnaire/models/triage_session.dart

import '../../results/models/triage_api_result.dart';

/// The input mode chosen on the home screen.
enum InputMode { voice, text, picture }

/// Immutable data class holding all answers collected during the
/// triage questionnaire flow.
class TriageSession {
  const TriageSession({
    this.inputMode = InputMode.text,
    this.problemDescription = '',
    this.duration = '',
    this.painScore = 0,
    this.hasTakenMedicine,
    this.medicineName = '',
    this.hasOtherPain,
    this.selectedBodyParts = const [],
    this.additionalNotes = '',
    this.apiResult,
  });

  final InputMode inputMode;
  final String problemDescription;
  final String duration;
  final int painScore;
  final bool? hasTakenMedicine;
  final String medicineName;
  final bool? hasOtherPain;
  final List<String> selectedBodyParts;
  final String additionalNotes;
  final TriageApiResult? apiResult;

  /// Returns a copy with the given fields replaced.
  TriageSession copyWith({
    InputMode? inputMode,
    String? problemDescription,
    String? duration,
    int? painScore,
    bool? hasTakenMedicine,
    String? medicineName,
    bool? hasOtherPain,
    List<String>? selectedBodyParts,
    String? additionalNotes,
    TriageApiResult? apiResult,
  }) {
    return TriageSession(
      inputMode: inputMode ?? this.inputMode,
      problemDescription: problemDescription ?? this.problemDescription,
      duration: duration ?? this.duration,
      painScore: painScore ?? this.painScore,
      hasTakenMedicine: hasTakenMedicine ?? this.hasTakenMedicine,
      medicineName: medicineName ?? this.medicineName,
      hasOtherPain: hasOtherPain ?? this.hasOtherPain,
      selectedBodyParts: selectedBodyParts ?? this.selectedBodyParts,
      additionalNotes: additionalNotes ?? this.additionalNotes,
      apiResult: apiResult ?? this.apiResult,
    );
  }

  /// Derive severity from pain score: 1-3 mild, 4-6 moderate, 7-10 severe.
  String get severityLevel {
    if (painScore <= 3) return 'mild';
    if (painScore <= 6) return 'moderate';
    return 'severe';
  }
}
