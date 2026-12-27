import pandas as pd

from backend.schemas import FinalAssessmentInput
from backend.triage import build_features, emergency_rule_check, predict


def features_for(**overrides):
    body = dict(language="english", input_mode="text", duration_days_group=2, pain_score=5)
    body.update(overrides)
    features, _, _, hits = build_features(FinalAssessmentInput(**body))
    return features, {h["emergency_label"] for h in hits}


def run(model_type="hybrid", **overrides):
    features, labels = features_for(**overrides)
    return predict(model_type, pd.DataFrame([features]), features, labels)


def test_red_flag_phrase_forces_severe_even_with_low_pain():
    severity, decision, confidence, _ = run(language="kriol", problem_text="mi no kyan briit", pain_score=2)
    assert (severity, decision, confidence) == ("severe", "hybrid_emergency_phrase", 1.0)


def test_urgent_phrase_is_never_mild():
    severity, decision, _, _ = run(problem_text="I have chest pain", pain_score=1, duration_days_group=1)
    assert severity in ("moderate", "severe")


def test_structured_emergency_rule():
    assert emergency_rule_check({"chest_pain": 1, "intensity": 3, "pain_score": 9}) == "severe"
    assert emergency_rule_check({"chest_pain": 1, "intensity": 2, "pain_score": 5}) is None


def test_comparison_models_return_raw_model_output_without_safety_rules():
    severity, decision, _, probs = run(model_type="rf", language="kriol", problem_text="mi no kyan briit", pain_score=2)
    assert decision == "rf"
    assert set(probs) == {"mild", "moderate", "severe"}


def test_negated_breathing_is_not_flagged():
    features, _ = features_for(problem_text="I can breathe fine, just a sore knee")
    assert features["breathing_difficulty"] == 0


def test_breathing_difficulty_phrases_are_flagged():
    for text in ("I am short of breath", "it is hard to breathe", "I can't breathe"):
        features, _ = features_for(problem_text=text)
        assert features["breathing_difficulty"] == 1, text


def test_hot_inside_other_words_is_not_fever():
    features, _ = features_for(problem_text="hurt my ankle at a photo shoot")
    assert features["fever_flag"] == 0


def test_australian_spelling_of_diarrhoea_is_detected():
    features, _ = features_for(problem_text="diarrhoea since yesterday")
    assert features["diarrhoea_level"] == 1


def test_kriol_answers_are_translated_before_feature_extraction():
    features, _ = features_for(language="kriol", problem_text="mi beli pein")
    assert features["location"] == "stomach"


def test_unanswered_scores_are_clamped_to_lowest_category():
    features, _ = features_for(pain_score=0, duration_days_group=0)
    assert features["pain_score"] == 1 and features["duration_days_group"] == 1
