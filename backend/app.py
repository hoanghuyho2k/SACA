from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import json
import re
import joblib
import pandas as pd
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data" / "processed"
MODEL_DIR = Path(__file__).resolve().parent / "trained_models"

LR_MODEL = joblib.load(MODEL_DIR / "model_lr.joblib")
RF_MODEL = joblib.load(MODEL_DIR / "model_rf.joblib")
SVM_MODEL = joblib.load(MODEL_DIR / "model_svm.joblib")

HYBRID_CONFIG_PATH = MODEL_DIR / "hybrid_config.json"
with open(HYBRID_CONFIG_PATH, "r", encoding="utf-8") as f:
    HYBRID_CONFIG = json.load(f)

RF_CONF_THRESHOLD_LOW = HYBRID_CONFIG.get("rf_conf_threshold_low", 0.55)
RF_CONF_THRESHOLD_HIGH = HYBRID_CONFIG.get("rf_conf_threshold_high", 0.80)

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# BASIC SYMPTOMS (GLOBAL CONSTANT)
BASIC_SYMPTOMS = [
    "fever",
    "cough",
    "fatigue",
    "breathing difficulty",
    "chest pain",
    "stomach pain",
    "vomiting",
    "diarrhoea",
    "headache",
    "dizziness",
    "weakness"
]

BODY_LOCATION_OPTIONS = [
    "head",
    "neck",
    "chest",
    "abdomen",
    "stomach",
    "upper back",
    "lower back",
    "left shoulder",
    "right shoulder",
    "left arm",
    "right arm",
    "left hip",
    "right hip",
    "left leg",
    "right leg",
    "left foot",
    "right foot",
    "hands",
    "feet"
]

with open(DATA_DIR / "kriol_dictionary.json", "r", encoding="utf-8") as f:
    KRIOL_DICT = json.load(f)

with open(DATA_DIR / "kriol_phrases.json", "r", encoding="utf-8") as f:
    KRIOL_PHRASES = json.load(f)

with open(DATA_DIR / "symptom_map.json", "r", encoding="utf-8") as f:
    SYMPTOM_MAP = json.load(f)

with open(DATA_DIR / "medical_concept_map.json", "r", encoding="utf-8") as f:
    MEDICAL_CONCEPT_MAP = json.load(f)

with open(DATA_DIR / "duration_worsening_map.json", "r", encoding="utf-8") as f:
    DURATION_WORSENING_MAP = json.load(f)

with open(DATA_DIR / "emergency_phrases.json", "r", encoding="utf-8") as f:
    EMERGENCY_PHRASES = json.load(f)

RECOMMENDATIONS = {
    "mild": "Monitor symptoms, rest, and drink water. Seek help if symptoms get worse.",
    "moderate": "Visit a clinic or speak to a health worker soon.",
    "severe": "Seek urgent medical help immediately.",
    "unknown": "More information is needed."
}

VALID_MODELS = {"lr", "rf", "svm", "hybrid"}

class StartAssessmentInput(BaseModel):
    language: str = "english"
    input_mode: str
    text: str = ""
    location: str = ""
    selected_basic_symptoms: list[str] = []

class FinalAssessmentInput(BaseModel):
    language: str = "english"
    input_mode: str = "text"

    symptom_text: str = ""
    location: str = ""
    selected_basic_symptoms: list[str] = []

    problem_text: str = ""
    duration_days_group: int
    pain_score: int

    medicine_taken: int = 0
    medicine_type: str = "none"
    medicine_text: str = ""

    additional_pain_areas: int = 0
    additional_pain_location: str = ""
    additional_text: str = ""

    intensity: int = 1
    worsening: int = 1
    breathing_difficulty: int = 0
    chest_pain: int = 0
    severe_weakness: int = 0
    fever_flag: int = 0
    cough_flag: int = 0
    vomiting_level: int = 0
    diarrhoea_level: int = 0
    eat_drink_status: int = 0

    age_group: str = "adult"
    gender: str = "unknown"
    bp_level: str = "normal"
    cholesterol_level: str = "normal"

    weight_score: int = 3
    model_type: str = "hybrid"

def normalize_text(text: str) -> str:
    text = text.lower().strip()
    text = re.sub(r"[^a-z0-9\s']", " ", text)
    text = re.sub(r"\s+", " ", text)
    return text

def normalize_phrase(text: str) -> str:
    return normalize_text(text).replace("_", " ")

def match_phrases(text: str):
    matches = []
    for entry in KRIOL_PHRASES:
        phrase = normalize_phrase(entry["kriol_phrase"])
        if phrase in text:
            matches.append(entry)
    return matches

def apply_phrase_translations(text: str, phrase_matches):
    translated_text = text

    sorted_matches = sorted(
        phrase_matches,
        key=lambda x: len(x.get("kriol_phrase", "")),
        reverse=True
    )

    for entry in sorted_matches:
        kriol_phrase = normalize_phrase(entry["kriol_phrase"])
        english_phrase = normalize_phrase(entry.get("english", kriol_phrase))

        if kriol_phrase in translated_text:
            translated_text = translated_text.replace(kriol_phrase, english_phrase)

    return translated_text

def translate_words(text: str):
    tokens = text.split()
    translated = []
    matched = []

    for token in tokens:
        found = None
        for entry in KRIOL_DICT:
            variants = [entry["kriol"]] + entry.get("variants", [])
            normalized_variants = [normalize_phrase(v) for v in variants]
            if token in normalized_variants:
                found = entry
                break

        if found:
            translated.append(found["english"][0])
            matched.append({
                "token": token,
                "english": found["english"],
                "type": found["type"]
            })
        else:
            translated.append(token)

    return " ".join(translated), matched

def extract_symptoms_from_medical_concepts(text: str):
    found = []
    for entry in MEDICAL_CONCEPT_MAP:
        aliases = [normalize_phrase(a) for a in entry.get("aliases", [])]
        for alias in aliases:
            if alias and alias in text:
                found.append(entry["canonical_symptom"])
                break
    return sorted(list(set(found)))

def extract_symptoms_from_legacy_map(text: str):
    found = []
    for entry in SYMPTOM_MAP:
        aliases = [normalize_phrase(a) for a in entry.get("aliases", [])]
        for alias in aliases:
            if alias and alias in text:
                found.append(entry["canonical_symptom"])
                break
    return sorted(list(set(found)))

def extract_symptoms(text: str):
    return sorted(list(set(
        extract_symptoms_from_medical_concepts(text) +
        extract_symptoms_from_legacy_map(text)
    )))

def extract_duration_worsening_features(text: str):
    extracted = {}
    for entry in DURATION_WORSENING_MAP:
        pattern = normalize_phrase(entry["pattern"])
        if pattern in text:
            extracted[entry["feature"]] = entry["value"]
    return extracted

def detect_emergency_phrases(text: str):
    detected = []
    for entry in EMERGENCY_PHRASES:
        phrase = normalize_phrase(entry["phrase"])
        if phrase in text:
            detected.append(entry)
    return detected

def infer_location(symptoms, translated_text):
    joined = " ".join(symptoms).lower() + " " + translated_text.lower()
    if "chest" in joined or "breathing" in joined or "cough" in joined:
        return "chest"
    if "stomach" in joined or "belly" in joined or "abdominal" in joined:
        return "stomach"
    if "head" in joined:
        return "head"
    if "throat" in joined:
        return "throat"
    if "fever" in joined or "fatigue" in joined or "weak" in joined or "body" in joined:
        return "whole body"
    return "other"

def estimate_weight_score(symptoms):
    score_map = {
        entry["canonical_symptom"]: entry.get("weight", 3)
        for entry in MEDICAL_CONCEPT_MAP
    }
    fallback_scores = {
        "fever": 5,
        "cough": 4,
        "breathing difficulty": 7,
        "chest pain": 8,
        "stomach pain": 6,
        "weakness": 4,
        "illness": 3,
        "general illness": 3,
        "fainting": 8,
        "dizziness": 5,
        "dehydration": 7,
        "vomiting": 5,
        "diarrhoea": 5
    }

    total = 0
    for sym in symptoms:
        total += score_map.get(sym, fallback_scores.get(sym, 3))
    return total if total > 0 else 3

def encode_medicine_type(medicine_type: str) -> int:
    medicine_map = {
        "none": 0,
        "painkiller": 1,
        "fever_reducer": 2,
        "antibiotic": 3,
        "traditional_medicine": 4,
        "unknown": 5
    }
    return medicine_map.get(medicine_type, 5)

def generate_followup_questions(location: str):
    return [
        {"feature": "problem_text", "question": "What is the problem?", "type": "text"},
        {
            "feature": "duration_days_group",
            "question": "How long has this been going on?",
            "type": "single_choice",
            "options": [
                {"label": "Today", "value": 1},
                {"label": "1-2 days", "value": 2},
                {"label": "3-7 days", "value": 3},
                {"label": "More than 1 week", "value": 4}
            ]
        },
        {
            "feature": "pain_score",
            "question": "How bad is the pain?",
            "type": "slider",
            "min": 1,
            "max": 10
        },
        {"feature": "medicine_taken", "question": "Have you taken medicine?", "type": "yes_no"},
        {
            "feature": "medicine_type",
            "question": "What type of medicine?",
            "type": "single_choice",
            "show_if": {"feature": "medicine_taken", "equals": 1},
            "options": [
                {"label": "Painkiller", "value": "painkiller"},
                {"label": "Fever medicine", "value": "fever_reducer"},
                {"label": "Antibiotic", "value": "antibiotic"},
                {"label": "Traditional medicine", "value": "traditional_medicine"},
                {"label": "Other", "value": "unknown"}
            ]
        },
        {"feature": "additional_pain_areas", "question": "Do you have pain elsewhere?", "type": "yes_no"},
        {"feature": "additional_pain_location", "question": "Where?", "type": "text"},
        {"feature": "additional_text", "question": "Anything else?", "type": "text"}
    ]

def emergency_rule_check(features: dict):
    if features.get("breathing_difficulty", 0) == 1:
        return "severe"

    if features.get("chest_pain", 0) == 1 and features.get("intensity", 0) == 3:
        return "severe"

    if features.get("severe_weakness", 0) == 1 and features.get("worsening", 0) == 3:
        return "severe"

    if features.get("pain_score", 0) >= 8 and features.get("worsening", 0) >= 2:
        return "severe"

    if features.get("additional_pain_areas", 0) >= 2 and features.get("pain_score", 0) >= 7:
        return "severe"

    return None

def probability_dict(model, input_df: pd.DataFrame):
    probs = model.predict_proba(input_df)[0]
    classes = model.classes_
    return {classes[i]: float(probs[i]) for i in range(len(classes))}

def predict_with_model(model_type: str, input_df: pd.DataFrame, features: dict):
    if model_type == "lr":
        pred = LR_MODEL.predict(input_df)[0]
        probs = probability_dict(LR_MODEL, input_df)
        conf = max(probs.values())
        return pred, "lr", conf, probs

    if model_type == "rf":
        pred = RF_MODEL.predict(input_df)[0]
        probs = probability_dict(RF_MODEL, input_df)
        conf = max(probs.values())
        return pred, "rf", conf, probs

    if model_type == "svm":
        pred = SVM_MODEL.predict(input_df)[0]
        probs = probability_dict(SVM_MODEL, input_df)
        conf = max(probs.values())
        return pred, "svm", conf, probs

    if model_type == "hybrid":
        emergency_result = emergency_rule_check(features)
        if emergency_result:
            return emergency_result, "hybrid_rule_based_emergency", 1.0, {
                "mild": 0.0,
                "moderate": 0.0,
                "severe": 1.0
            }

        rf_probs = probability_dict(RF_MODEL, input_df)
        rf_pred = max(rf_probs, key=rf_probs.get)
        rf_conf = rf_probs[rf_pred]

        svm_probs = probability_dict(SVM_MODEL, input_df)
        svm_pred = max(svm_probs, key=svm_probs.get)
        svm_conf = svm_probs[svm_pred]

        if rf_conf >= RF_CONF_THRESHOLD_HIGH:
            return rf_pred, "hybrid_random_forest_high_conf", rf_conf, rf_probs

        if rf_conf < RF_CONF_THRESHOLD_LOW:
            return svm_pred, "hybrid_svm_fallback_low_conf", svm_conf, svm_probs

        if svm_pred == rf_pred:
            combined_probs = {
                label: (rf_probs.get(label, 0.0) + svm_probs.get(label, 0.0)) / 2
                for label in ["mild", "moderate", "severe"]
            }
            return rf_pred, "hybrid_rf_svm_agree", max(combined_probs.values()), combined_probs

        if features.get("emergency_signal", 0) >= 1:
            return "severe", "hybrid_disagreement_safety_override", max(rf_conf, svm_conf), {
                "mild": 0.0,
                "moderate": 0.25,
                "severe": 0.75
            }

        if features.get("moderate_signal", 0) >= 3:
            return "moderate", "hybrid_disagreement_moderate_bias", max(rf_conf, svm_conf), {
                "mild": 0.10,
                "moderate": 0.75,
                "severe": 0.15
            }

        if rf_conf >= svm_conf:
            return rf_pred, "hybrid_disagreement_rf", rf_conf, rf_probs

        return svm_pred, "hybrid_disagreement_svm", svm_conf, svm_probs

    raise ValueError(f"Unsupported model_type: {model_type}")

def build_features_from_frontend_input(input_data: FinalAssessmentInput):
    medicine_type = input_data.medicine_type if input_data.medicine_taken else "none"

    combined_text = normalize_text(
        input_data.symptom_text + " " +
        input_data.problem_text + " " +
        input_data.additional_text + " " +
        input_data.additional_pain_location + " " +
        input_data.medicine_text + " " +
        " ".join(input_data.selected_basic_symptoms)
    )

    extracted_symptoms = extract_symptoms(combined_text)
    all_symptoms = sorted(list(set(
        extracted_symptoms +
        [normalize_phrase(s) for s in input_data.selected_basic_symptoms]
    )))

    location = normalize_phrase(input_data.location)
    if not location:
        location = infer_location(all_symptoms, combined_text)

    pain_score = max(1, min(10, input_data.pain_score))
    duration_days_group = max(1, min(4, input_data.duration_days_group))
    intensity = 3 if pain_score >= 7 else 2 if pain_score >= 4 else 1

    breathing_difficulty = int(
        "breathing difficulty" in all_symptoms or
        "hard to breathe" in combined_text or
        "breathe" in combined_text or
        "briit" in combined_text
    )

    chest_pain = int(
        "chest pain" in all_symptoms or
        location == "chest"
    )

    severe_weakness = int(
        "weakness" in all_symptoms or
        "weak" in combined_text or
        "wik" in combined_text
    )

    fever_flag = 2 if (
        "fever" in all_symptoms or
        "hot" in combined_text or
        "bodi hot" in combined_text
    ) else 0

    cough_flag = int(
        "cough" in all_symptoms or
        "kof" in combined_text
    )

    vomiting_level = 1 if (
        "vomiting" in all_symptoms or
        "vomit" in combined_text
    ) else 0

    diarrhoea_level = 1 if (
        "diarrhoea" in all_symptoms or
        "diarrhea" in combined_text or
        "ranbeli" in combined_text
    ) else 0

    eat_drink_status = 2 if (
        "cannot drink" in combined_text or
        "cant drink" in combined_text or
        "no kyan drink" in combined_text or
        "no kan drink" in combined_text
    ) else 0

    features = {
        "location": location,
        "intensity": intensity,
        "duration_days_group": duration_days_group,
        "worsening": 1,

        "breathing_difficulty": breathing_difficulty,
        "chest_pain": chest_pain,
        "severe_weakness": severe_weakness,
        "fever_flag": fever_flag,
        "cough_flag": cough_flag,

        "vomiting_level": vomiting_level,
        "diarrhoea_level": diarrhoea_level,
        "eat_drink_status": eat_drink_status,

        "age_group": "adult",
        "gender": "unknown",
        "bp_level": "normal",
        "cholesterol_level": "normal",

        "weight_score": estimate_weight_score(all_symptoms),
        "pain_score": pain_score,
        "medicine_taken": input_data.medicine_taken,
        "medicine_type": medicine_type,
        "additional_pain_areas": input_data.additional_pain_areas
    }

    features["moderate_signal"] = (
        int(features["intensity"] == 2) +
        int(features["duration_days_group"] >= 2) +
        int(features["fever_flag"] >= 1) +
        int(4 <= features["pain_score"] <= 7) +
        int(features["medicine_taken"] == 1) +
        int(features["additional_pain_areas"] == 1)
    )

    features["emergency_signal"] = (
        int(features["breathing_difficulty"] == 1) +
        int(features["chest_pain"] == 1 and features["intensity"] >= 2) +
        int(features["pain_score"] >= 8) +
        int(features["additional_pain_areas"] >= 1 and features["pain_score"] >= 7)
    )

    features["gastro_signal"] = (
        int(features["location"] in ["stomach", "abdomen"]) +
        int(features["vomiting_level"] >= 1) +
        int(features["diarrhoea_level"] >= 1) +
        int(features["eat_drink_status"] >= 1)
    )

    features["respiratory_signal"] = (
        int(features["location"] == "chest") +
        int(features["cough_flag"] == 1) +
        int(features["breathing_difficulty"] == 1)
    )

    return features, all_symptoms, combined_text

def build_ranked_possible_symptoms(detected_symptoms, features, severity_probs):
    scores = {}

    def add(symptom, base_score, source):
        symptom = symptom.strip().lower()
        if not symptom:
            return

        if symptom not in scores:
            scores[symptom] = {
                "symptom": symptom,
                "score": 0.0,
                "sources": set()
            }

        scores[symptom]["score"] += base_score
        scores[symptom]["sources"].add(source)

    moderate_prob = severity_probs.get("moderate", 0.0)
    severe_prob = severity_probs.get("severe", 0.0)

    # 1. NLP detected symptoms
    for symptom in detected_symptoms:
        add(symptom, 0.55 + max(moderate_prob, severe_prob) * 0.20, "nlp_ml_weighted")

    # 2. Location-based symptom inference
    location = features.get("location", "")

    if location in ["stomach", "abdomen"]:
        add("stomach pain", 0.55 + moderate_prob * 0.20, "location_ml_weighted")
        if features.get("vomiting_level", 0) > 0 or features.get("diarrhoea_level", 0) > 0:
            add("gastrointestinal illness", 0.60 + moderate_prob * 0.25, "ml_symptom_pattern")
        if features.get("eat_drink_status", 0) == 2:
            add("dehydration risk", 0.70 + severe_prob * 0.25, "ml_symptom_pattern")

    if location == "chest":
        add("chest discomfort", 0.50 + moderate_prob * 0.15, "location_ml_weighted")
        if features.get("cough_flag", 0) == 1:
            add("respiratory infection", 0.55 + moderate_prob * 0.25, "ml_symptom_pattern")
        if features.get("breathing_difficulty", 0) == 1:
            add("breathing difficulty", 0.85 + severe_prob * 0.15, "ml_symptom_pattern")
        if features.get("chest_pain", 0) == 1:
            add("chest pain", 0.80 + severe_prob * 0.20, "ml_symptom_pattern")

    if location in ["head", "neck"]:
        add("headache or dizziness", 0.50 + moderate_prob * 0.20, "location_ml_weighted")

    if location in ["whole body", "other"]:
        if features.get("fever_flag", 0) > 0:
            add("fever", 0.60 + moderate_prob * 0.25, "followup_ml_weighted")
        if features.get("severe_weakness", 0) == 1:
            add("weakness or fatigue", 0.55 + max(moderate_prob, severe_prob) * 0.25, "followup_ml_weighted")

    # 3. Follow-up answer inference
    if features.get("pain_score", 0) >= 7:
        add("high pain level", 0.65 + severe_prob * 0.25, "pain_score_ml_weighted")
    elif 4 <= features.get("pain_score", 0) <= 6:
        add("moderate pain level", 0.55 + moderate_prob * 0.25, "pain_score_ml_weighted")

    if features.get("additional_pain_areas", 0) >= 1:
        add("pain in another body area", 0.45 + moderate_prob * 0.20, "followup_ml_weighted")

    if features.get("medicine_taken", 0) == 1 and features.get("pain_score", 0) >= 6:
        add("symptoms continuing after medicine", 0.50 + max(moderate_prob, severe_prob) * 0.25, "medicine_ml_weighted")

    # 4. Convert scores to ranked top 3
    ranked = []
    for item in scores.values():
        confidence = min(item["score"], 0.99)
        ranked.append({
            "symptom": item["symptom"],
            "confidence": round(confidence, 2),
            "sources": sorted(list(item["sources"]))
        })

    ranked.sort(key=lambda x: x["confidence"], reverse=True)

    return ranked[:3]

@app.get("/")
def root():
    return {
        "message": "SACA Kriol API running",
        "available_models": ["lr", "rf", "svm", "hybrid"],
        "comparison_models": ["lr", "rf", "svm"],
        "final_model": "hybrid"
    }

@app.post("/start_assessment")
def start_assessment(input_data: StartAssessmentInput):
    normalized = normalize_text(input_data.text)

    phrase_matches = match_phrases(normalized)

    # Phrase-level translation first
    phrase_translated_text = apply_phrase_translations(normalized, phrase_matches)

    # Word-level translation second
    translated_text, matched_words = translate_words(phrase_translated_text)

    phrase_symptoms = []
    for item in phrase_matches:
        phrase_symptoms.extend(item.get("symptoms", []))

    combined_text = normalize_text(normalized + " " + translated_text)

    extracted_symptoms = extract_symptoms(combined_text)
    duration_worsening_features = extract_duration_worsening_features(combined_text)
    emergency_phrase_hits = detect_emergency_phrases(combined_text)

    # Include symptoms selected from image/body-location mode
    selected_basic_symptoms = [
        normalize_phrase(symptom)
        for symptom in input_data.selected_basic_symptoms
        if symptom
    ]

    all_symptoms = sorted(list(set(
        phrase_symptoms +
        extracted_symptoms +
        selected_basic_symptoms
    )))

    location = input_data.location.strip().lower() if input_data.location else ""

    if not location:
        location = infer_location(all_symptoms, translated_text)

    followup_questions = generate_followup_questions(location)
    weight_score = estimate_weight_score(all_symptoms)

    return {
        "language": input_data.language,
        "input_mode": input_data.input_mode,
        "original_text": input_data.text,
        "normalized_text": normalized,
        "translated_text": translated_text,
        "matched_words": matched_words,
        "phrase_matches": phrase_matches,
        "symptoms": all_symptoms,
        "selected_basic_symptoms": selected_basic_symptoms,
        "basic_symptom_options": BASIC_SYMPTOMS,
        "body_location_options": BODY_LOCATION_OPTIONS,
        "location": location,
        "weight_score": weight_score,
        "duration_worsening_hints": duration_worsening_features,
        "emergency_phrase_hits": emergency_phrase_hits,
        "followup_questions": followup_questions
    }

@app.post("/final_assessment")
def final_assessment(input_data: FinalAssessmentInput):
    model_type = input_data.model_type.lower().strip()
    if model_type not in VALID_MODELS:
        model_type = "rf"

    features, detected_symptoms, combined_final_text = build_features_from_frontend_input(input_data)

    input_df = pd.DataFrame([features])
    severity, decision_type, model_confidence, severity_probabilities = predict_with_model(
        model_type,
        input_df,
        features
    )

    possible_symptoms = build_ranked_possible_symptoms(
        detected_symptoms,
        features,
        severity_probabilities
    )

    recommendation = RECOMMENDATIONS.get(severity, "More information is needed.")

    return {
        "selected_model": model_type,
        "symptom_text": combined_final_text,
        "possible_symptoms": possible_symptoms,
        "features_used": features,
        "severity": severity,
        "severity_probabilities": {
            "mild": round(severity_probabilities.get("mild", 0.0), 4),
            "moderate": round(severity_probabilities.get("moderate", 0.0), 4),
            "severe": round(severity_probabilities.get("severe", 0.0), 4)
        },
        "recommendation": recommendation,
        "decision_type": decision_type,
        "model_confidence": round(model_confidence, 4)
    }