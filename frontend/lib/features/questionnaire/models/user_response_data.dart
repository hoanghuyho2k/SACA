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

  Map<String, dynamic> toJson() {
    return {
      'language': appLanguage == AppLanguage.english ? 'english' : 'kriol',
      'input_mode': getInputMode(),
      'symptom_text': triageSession.problemDescription,
      'location': triageSession.selectedBodyParts.firstOrNull ?? '',
      'selected_basic_symptoms':
          triageSession.problemDescription.split(' ').toList(),
      'problem_text': triageSession.problemDescription,
      'duration_days_group': getDurationDaysGroup(),
      'pain_score': triageSession.painScore,
      'medicine_taken': (triageSession.hasTakenMedicine ?? false) ? 1 : 0,
      'medicine_type': "none",
      'medicine_text': triageSession.medicineName,
      'additional_pain_areas': (triageSession.hasOtherPain ?? false) ? 1 : 0,
      "additional_pain_location": "",
      'additional_text': triageSession.additionalNotes,
      'model_type': "hybrid",
    };
  }
}
