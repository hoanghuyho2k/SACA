import 'dart:core';

import 'package:saca_app/features/questionnaire/models/triage_session.dart';
import 'package:saca_app/providers/language_provider.dart';

class UserResponseData {
  AppLanguage appLanguage;
  TriageSession triageSession;

  UserResponseData({
    required this.appLanguage,
    required this.triageSession,
  });

  String getInputMode() {
    switch (triageSession.inputMode) {
      case InputMode.voice:
        return 'voice';
      case InputMode.text:
        return 'text';
      case InputMode.picture:
        return 'picture';
    }
  }

  int getDurationDaysGroup() {
    if (triageSession.duration == "today") {
      return 1;
    } else if (triageSession.duration == "2-3 days") {
      return 2;
    } else if (triageSession.duration == "1 week") {
      return 3;
    } else {
      return 4;
    }
  }

  String inferMedicineType(String medicineName) {
    final text = medicineName.toLowerCase();

    if (text.isEmpty || text == 'no' || text == 'none') {
      return 'none';
    }

    if (text.contains('panadol') ||
        text.contains('paracetamol') ||
        text.contains('ibuprofen') ||
        text.contains('pain')) {
      return 'painkiller';
    }

    if (text.contains('fever')) {
      return 'fever_reducer';
    }

    if (text.contains('antibiotic') || text.contains('amoxicillin')) {
      return 'antibiotic';
    }

    if (text.contains('bush') || text.contains('traditional')) {
      return 'traditional_medicine';
    }

    return 'unknown';
  }

  Map<String, dynamic> toJson() {
    final selectedLocation = triageSession.selectedBodyParts.isNotEmpty
        ? triageSession.selectedBodyParts.first
        : '';

    return {
      'language': appLanguage == AppLanguage.english ? 'english' : 'kriol',
      'input_mode': getInputMode(),

      'symptom_text': triageSession.problemDescription,
      'location': selectedLocation,
      'selected_basic_symptoms': <String>[],

      'problem_text': triageSession.problemDescription,
      'duration_days_group': getDurationDaysGroup(),
      'pain_score': triageSession.painScore,

      'medicine_taken': (triageSession.hasTakenMedicine ?? false) ? 1 : 0,
      'medicine_type': (triageSession.hasTakenMedicine ?? false)
          ? inferMedicineType(triageSession.medicineName)
          : 'none',
      'medicine_text': triageSession.medicineName,

      'additional_pain_areas': (triageSession.hasOtherPain ?? false) ? 1 : 0,
      'additional_pain_location': selectedLocation,
      'additional_text': triageSession.additionalNotes,

      'model_type': 'hybrid',
    };
  }
}
