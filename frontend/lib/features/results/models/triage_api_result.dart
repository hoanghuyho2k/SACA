class TriageApiResult {
  const TriageApiResult({
    required this.severityCode,
    required this.symptomText,
    required this.recommendation,
    required this.possibleSymptoms,
    required this.modelConfidence,
    required this.decisionType,
  });

  final String severityCode;
  final String symptomText;
  final String recommendation;
  final List<PossibleSymptom> possibleSymptoms;
  final double modelConfidence;
  final String decisionType;

  factory TriageApiResult.fromJson(Map<String, dynamic> json) {
    final symptoms = (json['possible_symptoms'] as List<dynamic>? ?? [])
        .map((item) => PossibleSymptom.fromJson(item as Map<String, dynamic>))
        .toList();

    return TriageApiResult(
      severityCode: json['severity_code']?.toString() ??
        json['severity']?.toString() ??
        'unknown',
      symptomText: json['symptom_text']?.toString() ?? '',
      recommendation: json['recommendation']?.toString() ?? '',
      possibleSymptoms: symptoms,
      modelConfidence: (json['model_confidence'] as num?)?.toDouble() ?? 0.0,
      decisionType: json['decision_type']?.toString() ?? '',
    );
  }
}

class PossibleSymptom {
  const PossibleSymptom({
    required this.symptom,
    required this.confidence,
  });

  final String symptom;
  final double confidence;

  factory PossibleSymptom.fromJson(Map<String, dynamic> json) {
    return PossibleSymptom(
      symptom: json['symptom']?.toString() ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
    );
  }
}