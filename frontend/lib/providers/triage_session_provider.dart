// FILE: lib/providers/triage_session_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/questionnaire/models/triage_session.dart';

import '../features/results/models/triage_api_result.dart';

/// Notifier that manages the mutable triage session state throughout
/// the questionnaire flow.
class TriageSessionNotifier extends StateNotifier<TriageSession> {
  TriageSessionNotifier() : super(const TriageSession());

  void setInputMode(InputMode mode) {
    state = state.copyWith(inputMode: mode);
  }

  void setProblemDescription(String value) {
    state = state.copyWith(problemDescription: value);
  }

  void setDuration(String value) {
    state = state.copyWith(duration: value);
  }

  void setPainScore(int value) {
    state = state.copyWith(painScore: value);
  }

  void setHasTakenMedicine(bool value) {
    state = state.copyWith(hasTakenMedicine: value);
  }

  void setMedicineName(String value) {
    state = state.copyWith(medicineName: value);
  }

  void setHasOtherPain(bool value) {
    state = state.copyWith(hasOtherPain: value);
  }

  void toggleBodyPart(String part) {
    final current = List<String>.from(state.selectedBodyParts);
    if (current.contains(part)) {
      current.remove(part);
    } else {
      current.add(part);
    }
    state = state.copyWith(selectedBodyParts: current);
  }

  void setAdditionalNotes(String value) {
    state = state.copyWith(additionalNotes: value);
  }

  /// Resets the session to defaults for a new questionnaire run.
  void reset() {
    state = const TriageSession();
  }

  void setApiResult(TriageApiResult result) {
    state = state.copyWith(apiResult: result);
  }
  
}

/// Global provider for the triage session.
final triageSessionProvider =
    StateNotifierProvider<TriageSessionNotifier, TriageSession>(
  (ref) => TriageSessionNotifier(),
);
