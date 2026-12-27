"""Feature extraction, safety rules and model-based severity prediction."""

import json
from pathlib import Path

import joblib
import pandas as pd

from backend.lexicon import (
    MEDICAL_CONCEPT_MAP,
    contains_any,
    detect_emergency_phrases,
    extract_symptoms,
    normalize_phrase,
    normalize_text,
    translate_kriol,
)

MODEL_DIR = Path(__file__).resolve().parent / "trained_models"

MODELS = {
    "lr": joblib.load(MODEL_DIR / "model_lr.joblib"),
    "rf": joblib.load(MODEL_DIR / "model_rf.joblib"),
    "svm": joblib.load(MODEL_DIR / "model_svm.joblib"),
}

with open(MODEL_DIR / "hybrid_config.json", "r", encoding="utf-8") as f:
    HYBRID_CONFIG = json.load(f)

RF_CONF_THRESHOLD_LOW = HYBRID_CONFIG.get("rf_conf_threshold_low", 0.55)
RF_CONF_THRESHOLD_HIGH = HYBRID_CONFIG.get("rf_conf_threshold_high", 0.80)

VALID_MODELS = ("lr", "rf", "svm", "hybrid")
SEVERITY_ORDER = {"mild": 0, "moderate": 1, "severe": 2}

BASIC_SYMPTOMS = [
    "fever", "cough", "fatigue", "breathing difficulty", "chest pain", "stomach pain",
    "vomiting", "diarrhoea", "headache", "dizziness", "weakness",
]

BODY_LOCATION_OPTIONS = [
    "head", "neck", "chest", "abdomen", "stomach", "upper back", "lower back",
    "left shoulder", "right shoulder", "left arm", "right arm", "left hip", "right hip",
    "left leg", "right leg", "left foot", "right foot", "hands", "feet",
]

RECOMMENDATIONS = {
    "mild": "Monitor symptoms, rest, and drink water. Seek help if symptoms get worse.",
    "moderate": "Visit a clinic or speak to a health worker soon.",
    "severe": "Seek urgent medical help immediately.",
    "unknown": "More information is needed.",
}

# Safety policy for phrases in emergency_phrases.json (conservative; needs clinical review).
# Red flags force "severe" regardless of the ML models; urgent labels are never "mild".
RED_FLAG_LABELS = {
    "breathing difficulty", "severe chest pain", "fainting", "heavy bleeding",
    "seizure", "critical condition",
}
URGENT_LABELS = {"chest pain", "fainting risk", "dehydration risk", "severe weakness"}

# English descriptions of breathing difficulty. Bare "breathe" is deliberately absent,
# so "I can breathe fine" is not flagged.
BREATHING_DIFFICULTY_PHRASES = [
    "hard to breathe", "cannot breathe", "can not breathe", "can't breathe", "cant breathe",
    "difficulty breathing", "trouble breathing", "struggling to breathe", "short of breath",
    "shortness of breath", "breathless", "breathlessness", "hurts to breathe", "briit",
]
CHEST_PAIN_PHRASES = ["chest pain", "chest hurts", "pain in chest", "pain in my chest", "chest tight"]
WEAKNESS_PHRASES = ["weak", "weakness", "wik"]
FEVER_PHRASES = ["hot", "bodi hot"]
COUGH_PHRASES = ["kof"]
VOMITING_PHRASES = ["vomit", "vomits", "vomited", "vomiting", "throwing up"]
DIARRHOEA_PHRASES = ["diarrhoea", "diarrhea", "ranbeli"]
CANNOT_DRINK_PHRASES = ["cannot drink", "cant drink", "can't drink", "no kyan drink", "no kan drink"]

_FALLBACK_WEIGHTS = {
    "fever": 5, "cough": 4, "breathing difficulty": 7, "chest pain": 8, "stomach pain": 6,
    "weakness": 4, "illness": 3, "general illness": 3, "fainting": 8, "dizziness": 5,
    "dehydration": 7, "vomiting": 5, "diarrhoea": 5,
}
_CONCEPT_WEIGHTS = {e["canonical_symptom"]: e.get("weight", 3) for e in MEDICAL_CONCEPT_MAP}


def infer_location(symptoms, text: str) -> str:
    joined = " ".join(symptoms).lower() + " " + text.lower()
    if any(w in joined for w in ("chest", "breathing", "cough")):
        return "chest"
    if any(w in joined for w in ("stomach", "belly", "abdominal")):
        return "stomach"
    if "head" in joined:
        return "head"
    if "throat" in joined:
        return "throat"
    if any(w in joined for w in ("fever", "fatigue", "weak", "body")):
        return "whole body"
    return "other"


def estimate_weight_score(symptoms) -> int:
    total = sum(_CONCEPT_WEIGHTS.get(s, _FALLBACK_WEIGHTS.get(s, 3)) for s in symptoms)
    return total if total > 0 else 3


def generate_followup_questions(location: str) -> list[dict]:
    return [
        {"feature": "problem_text", "question": "What is the problem?", "type": "text"},
        {
            "feature": "duration_days_group", "question": "How long has this been going on?",
            "type": "single_choice",
            "options": [
                {"label": "Today", "value": 1}, {"label": "1-2 days", "value": 2},
                {"label": "3-7 days", "value": 3}, {"label": "More than 1 week", "value": 4},
            ],
        },
        {"feature": "pain_score", "question": "How bad is the pain?", "type": "slider", "min": 1, "max": 10},
        {"feature": "medicine_taken", "question": "Have you taken medicine?", "type": "yes_no"},
        {
            "feature": "medicine_type", "question": "What type of medicine?", "type": "single_choice",
            "show_if": {"feature": "medicine_taken", "equals": 1},
            "options": [
                {"label": "Painkiller", "value": "painkiller"},
                {"label": "Fever medicine", "value": "fever_reducer"},
                {"label": "Antibiotic", "value": "antibiotic"},
                {"label": "Traditional medicine", "value": "traditional_medicine"},
                {"label": "Other", "value": "unknown"},
            ],
        },
        {"feature": "additional_pain_areas", "question": "Do you have pain elsewhere?", "type": "yes_no"},
        {"feature": "additional_pain_location", "question": "Where?", "type": "text"},
        {"feature": "additional_text", "question": "Anything else?", "type": "text"},
    ]


def emergency_rule_check(features: dict) -> str | None:
    """Rules on structured answers that always indicate an emergency."""
    if features.get("breathing_difficulty") == 1 and features.get("intensity") == 3 and features.get("pain_score", 0) >= 8:
        return "severe"
    if features.get("chest_pain") == 1 and features.get("intensity") == 3 and features.get("pain_score", 0) >= 8:
        return "severe"
    if (features.get("eat_drink_status") == 2 and features.get("vomiting_level", 0) >= 1
            and features.get("diarrhoea_level", 0) >= 1):
        return "severe"
    return None


def _probabilities(model, input_df: pd.DataFrame) -> dict[str, float]:
    probs = model.predict_proba(input_df)[0]
    return {label: float(p) for label, p in zip(model.classes_, probs)}


def _hybrid_ml(input_df: pd.DataFrame, features: dict):
    rf_probs = _probabilities(MODELS["rf"], input_df)
    rf_pred = max(rf_probs, key=rf_probs.get)
    rf_conf = rf_probs[rf_pred]
    svm_probs = _probabilities(MODELS["svm"], input_df)
    svm_pred = max(svm_probs, key=svm_probs.get)
    svm_conf = svm_probs[svm_pred]

    if rf_conf >= RF_CONF_THRESHOLD_HIGH:
        return rf_pred, "hybrid_random_forest_high_conf", rf_conf, rf_probs
    if rf_conf < RF_CONF_THRESHOLD_LOW:
        return svm_pred, "hybrid_svm_fallback_low_conf", svm_conf, svm_probs
    if svm_pred == rf_pred:
        combined = {label: (rf_probs.get(label, 0.0) + svm_probs.get(label, 0.0)) / 2
                    for label in SEVERITY_ORDER}
        return rf_pred, "hybrid_rf_svm_agree", max(combined.values()), combined
    if features.get("emergency_signal", 0) >= 1:
        return "severe", "hybrid_disagreement_safety_override", max(rf_conf, svm_conf), {
            "mild": 0.0, "moderate": 0.25, "severe": 0.75}
    if features.get("moderate_signal", 0) >= 3:
        return "moderate", "hybrid_disagreement_moderate_bias", max(rf_conf, svm_conf), {
            "mild": 0.10, "moderate": 0.75, "severe": 0.15}
    if rf_conf >= svm_conf:
        return rf_pred, "hybrid_disagreement_rf", rf_conf, rf_probs
    return svm_pred, "hybrid_disagreement_svm", svm_conf, svm_probs


def predict(model_type: str, input_df: pd.DataFrame, features: dict, emergency_labels: set[str]):
    """Return (severity, decision_type, confidence, probabilities).

    lr/rf/svm return raw model output for comparison. "hybrid" is the production
    path: safety rules first, then the RF/SVM ensemble, then a safety floor.
    """
    if model_type in ("lr", "rf", "svm"):
        model = MODELS[model_type]
        probs = _probabilities(model, input_df)
        # model.predict can differ from argmax(predict_proba) for SVMs (Platt scaling).
        return model.predict(input_df)[0], model_type, max(probs.values()), probs

    if model_type != "hybrid":
        raise ValueError(f"Unsupported model_type: {model_type}")

    if emergency_labels & RED_FLAG_LABELS:
        return "severe", "hybrid_emergency_phrase", 1.0, {"mild": 0.0, "moderate": 0.0, "severe": 1.0}
    if emergency_rule_check(features):
        return "severe", "hybrid_rule_based_emergency", 1.0, {"mild": 0.0, "moderate": 0.0, "severe": 1.0}

    severity, decision, confidence, probs = _hybrid_ml(input_df, features)
    if emergency_labels & URGENT_LABELS and SEVERITY_ORDER.get(severity, 0) < SEVERITY_ORDER["moderate"]:
        return "moderate", decision + "_urgent_phrase_floor", confidence, probs
    return severity, decision, confidence, probs


def build_features(data) -> tuple[dict, list[str], str, list[dict]]:
    """Turn questionnaire answers into model features.

    Returns (features, detected_symptoms, combined_text, emergency_phrase_hits).
    Kriol answers are translated first so Kriol and English inputs are treated alike.
    """
    medicine_type = data.medicine_type if data.medicine_taken else "none"
    combined_text = normalize_text(" ".join([
        data.symptom_text, data.problem_text, data.additional_text,
        data.additional_pain_location, data.medicine_text, " ".join(data.selected_basic_symptoms),
    ]))
    kriol = translate_kriol(combined_text)
    text = kriol["analysis_text"]

    all_symptoms = sorted(set(
        extract_symptoms(text) + kriol["phrase_symptoms"]
        + [normalize_phrase(s) for s in data.selected_basic_symptoms]
    ))
    emergency_hits = detect_emergency_phrases(text)

    location = normalize_phrase(data.location) or infer_location(all_symptoms, text)
    pain_score = max(1, min(10, data.pain_score))
    duration_days_group = max(1, min(4, data.duration_days_group))
    intensity = 3 if pain_score >= 7 else 2 if pain_score >= 4 else 1

    features = {
        "location": location,
        "intensity": intensity,
        "duration_days_group": duration_days_group,
        "worsening": 1,
        "breathing_difficulty": int("breathing difficulty" in all_symptoms or contains_any(text, BREATHING_DIFFICULTY_PHRASES)),
        "chest_pain": int("chest pain" in all_symptoms or contains_any(text, CHEST_PAIN_PHRASES)),
        "severe_weakness": int("weakness" in all_symptoms or contains_any(text, WEAKNESS_PHRASES)),
        "fever_flag": 2 if ("fever" in all_symptoms or contains_any(text, FEVER_PHRASES)) else 0,
        "cough_flag": int("cough" in all_symptoms or contains_any(text, COUGH_PHRASES)),
        "vomiting_level": int("vomiting" in all_symptoms or contains_any(text, VOMITING_PHRASES)),
        "diarrhoea_level": int("diarrhoea" in all_symptoms or contains_any(text, DIARRHOEA_PHRASES)),
        "eat_drink_status": 2 if contains_any(text, CANNOT_DRINK_PHRASES) else 0,
        "age_group": "adult",
        "gender": "unknown",
        "bp_level": "normal",
        "cholesterol_level": "normal",
        "weight_score": estimate_weight_score(all_symptoms),
        "pain_score": pain_score,
        "medicine_taken": data.medicine_taken,
        "medicine_type": medicine_type,
        "additional_pain_areas": data.additional_pain_areas,
    }
    features["moderate_signal"] = (
        int(features["intensity"] == 2) + int(features["duration_days_group"] >= 2)
        + int(features["fever_flag"] >= 1) + int(4 <= features["pain_score"] <= 7)
        + int(features["medicine_taken"] == 1) + int(features["additional_pain_areas"] == 1)
    )
    features["emergency_signal"] = (
        int(features["breathing_difficulty"] == 1)
        + int(features["chest_pain"] == 1 and features["intensity"] >= 2)
        + int(features["pain_score"] >= 8)
        + int(features["additional_pain_areas"] >= 1 and features["pain_score"] >= 7)
    )
    features["gastro_signal"] = (
        int(features["location"] in ("stomach", "abdomen")) + int(features["vomiting_level"] >= 1)
        + int(features["diarrhoea_level"] >= 1) + int(features["eat_drink_status"] >= 1)
    )
    features["respiratory_signal"] = (
        int(features["location"] == "chest") + int(features["cough_flag"] == 1)
        + int(features["breathing_difficulty"] == 1)
    )
    return features, all_symptoms, combined_text, emergency_hits


def rank_possible_symptoms(detected_symptoms, features: dict, severity_probs: dict) -> list[dict]:
    """Top three likely symptoms with heuristic confidence and provenance."""
    scores: dict[str, dict] = {}

    def add(symptom: str, score: float, source: str):
        symptom = symptom.strip().lower()
        if not symptom:
            return
        entry = scores.setdefault(symptom, {"symptom": symptom, "confidence": 0.0, "sources": set()})
        entry["confidence"] = max(entry["confidence"], min(score, 0.99))
        entry["sources"].add(source)

    moderate_prob = severity_probs.get("moderate", 0.0)
    severe_prob = severity_probs.get("severe", 0.0)

    for symptom in detected_symptoms:
        add(symptom, 0.75 + max(moderate_prob, severe_prob) * 0.10, "nlp_detected")
    if features.get("cough_flag") == 1:
        add("cough", 0.82, "nlp_feature")
    if features.get("fever_flag", 0) > 0:
        add("fever", 0.82, "nlp_feature")
    if features.get("cough_flag") == 1 and features.get("fever_flag", 0) > 0:
        add("respiratory infection", 0.72 + moderate_prob * 0.15, "symptom_pattern")
    if features.get("breathing_difficulty") == 1:
        add("breathing difficulty", 0.90 + severe_prob * 0.05, "emergency_symptom")
    if features.get("chest_pain") == 1:
        add("chest pain", 0.90 + severe_prob * 0.05, "emergency_symptom")
    if features.get("location") in ("stomach", "abdomen"):
        add("stomach pain", 0.78, "location_symptom")
    if features.get("vomiting_level", 0) >= 1:
        add("vomiting", 0.84, "nlp_feature")
    if features.get("diarrhoea_level", 0) >= 1:
        add("diarrhoea", 0.84, "nlp_feature")
    if features.get("vomiting_level", 0) >= 1 or features.get("diarrhoea_level", 0) >= 1:
        add("gastrointestinal illness", 0.70 + moderate_prob * 0.15, "symptom_pattern")
    if features.get("eat_drink_status", 0) >= 1 and (
            features.get("vomiting_level", 0) >= 1 or features.get("diarrhoea_level", 0) >= 1):
        add("dehydration risk", 0.72 + severe_prob * 0.15, "risk_symptom")
    if features.get("severe_weakness") == 1:
        add("weakness", 0.80, "nlp_feature")
    if features.get("location") == "head":
        add("headache", 0.72, "location_symptom")

    ranked = [{**e, "confidence": round(e["confidence"], 2), "sources": sorted(e["sources"])}
              for e in scores.values()]

    fallbacks = {
        "chest": [("respiratory infection", 0.65), ("cough", 0.62), ("chest pain", 0.60)],
        "stomach": [("stomach pain", 0.65), ("gastrointestinal illness", 0.62), ("vomiting", 0.60), ("diarrhoea", 0.60)],
        "abdomen": [("stomach pain", 0.65), ("gastrointestinal illness", 0.62), ("vomiting", 0.60), ("diarrhoea", 0.60)],
        "head": [("headache", 0.65), ("weakness", 0.60)],
    }.get(features.get("location", ""), [("weakness", 0.55)])
    existing = {item["symptom"] for item in ranked}
    for name, confidence in fallbacks:
        if len(ranked) >= 3:
            break
        if name not in existing:
            ranked.append({"symptom": name, "confidence": confidence, "sources": ["backend_fallback"]})
            existing.add(name)

    ranked.sort(key=lambda item: item["confidence"], reverse=True)
    return ranked[:3]
