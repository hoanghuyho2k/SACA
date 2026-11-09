import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel
import json
import re
import joblib
import pandas as pd
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data" / "processed"
MODEL_DIR = Path(__file__).resolve().parent / "trained_models"
WEB_DIR = BASE_DIR / "frontend" / "build" / "web"

LR_MODEL = joblib.load(MODEL_DIR / "model_lr.joblib")
RF_MODEL = joblib.load(MODEL_DIR / "model_rf.joblib")
SVM_MODEL = joblib.load(MODEL_DIR / "model_svm.joblib")

HYBRID_CONFIG_PATH = MODEL_DIR / "hybrid_config.json"
with open(HYBRID_CONFIG_PATH, "r", encoding="utf-8") as f:
    HYBRID_CONFIG = json.load(f)

RF_CONF_THRESHOLD_LOW = HYBRID_CONFIG.get("rf_conf_threshold_low", 0.55)
RF_CONF_THRESHOLD_HIGH = HYBRID_CONFIG.get("rf_conf_threshold_high", 0.80)

app = FastAPI()

local_origins = [
    "http://localhost:3000",
    "http://localhost:5173",
    "http://localhost:8000",
    "http://localhost:8080",
    "http://127.0.0.1:3000",
    "http://127.0.0.1:5173",
    "http://127.0.0.1:8000",
    "http://127.0.0.1:8080",
]
cors_origins = [
    origin.strip()
    for origin in os.getenv("SACA_CORS_ORIGINS", ",".join(local_origins)).split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=cors_origins,
    allow_origin_regex=r"^https?://(localhost|127[.]0[.]0[.]1)(:[0-9]+)?$",
    allow_credentials=False,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type", "Authorization"],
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

with open(DATA_DIR / "kriol_output_map.json", "r", encoding="utf-8") as f:
    KRIOL_OUTPUT_MAP = json.load(f)

def translate_output_to_kriol(category: str, text: str) -> str:
    return KRIOL_OUTPUT_MAP.get(category, {}).get(text, text)


def translate_possible_symptoms_to_kriol(possible_symptoms):
    return [
        {
            **item,
            "symptom": translate_output_to_kriol("symptoms", item["symptom"])
        }
        for item in possible_symptoms
    ]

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
    language: str
    input_mode: str

    symptom_text: str = ""
    location: str = ""

    selected_basic_symptoms: list[str] = []

    problem_text: str = ""

    duration_days_group: int = 0
    pain_score: int = 0

    medicine_taken: int = 0
    medicine_type: str = "none"
    medicine_text: str = ""

    additional_pain_areas: int = 0
    additional_pain_location: str = ""

    additional_text: str = ""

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
    if (
        features.get("breathing_difficulty", 0) == 1
        and features.get("intensity", 0) == 3
        and features.get("pain_score", 0) >= 8
    ):
        return "severe"

    if (
        features.get("chest_pain", 0) == 1
        and features.get("intensity", 0) == 3
        and features.get("pain_score", 0) >= 8
    ):
        return "severe"

    if (
        features.get("eat_drink_status", 0) == 2
        and features.get("vomiting_level", 0) >= 1
        and features.get("diarrhoea_level", 0) >= 1
    ):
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
        "chest pain" in combined_text or
        "chest hurts" in combined_text or
        "pain in chest" in combined_text or
        "chest tight" in combined_text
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

    def add(symptom, score, source):
        symptom = symptom.strip().lower()
        if not symptom:
            return

        if symptom not in scores:
            scores[symptom] = {
                "symptom": symptom,
                "confidence": 0.0,
                "sources": set()
            }

        scores[symptom]["confidence"] = max(
            scores[symptom]["confidence"],
            min(score, 0.99)
        )
        scores[symptom]["sources"].add(source)

    moderate_prob = severity_probs.get("moderate", 0.0)
    severe_prob = severity_probs.get("severe", 0.0)

    # 1. Direct NLP symptoms first
    for symptom in detected_symptoms:
        add(
            symptom,
            0.75 + max(moderate_prob, severe_prob) * 0.10,
            "nlp_detected"
        )

    # 2. Respiratory symptom pattern
    if features.get("cough_flag", 0) == 1:
        add("cough", 0.82, "nlp_feature")

    if features.get("fever_flag", 0) > 0:
        add("fever", 0.82, "nlp_feature")

    if (
        features.get("cough_flag", 0) == 1
        and features.get("fever_flag", 0) > 0
    ):
        add(
            "respiratory infection",
            0.72 + moderate_prob * 0.15,
            "symptom_pattern"
        )

    if features.get("breathing_difficulty", 0) == 1:
        add(
            "breathing difficulty",
            0.90 + severe_prob * 0.05,
            "emergency_symptom"
        )

    if features.get("chest_pain", 0) == 1:
        add(
            "chest pain",
            0.90 + severe_prob * 0.05,
            "emergency_symptom"
        )

    # 3. Gastro symptom pattern
    if features.get("location", "") in ["stomach", "abdomen"]:
        add("stomach pain", 0.78, "location_symptom")

    if features.get("vomiting_level", 0) >= 1:
        add("vomiting", 0.84, "nlp_feature")

    if features.get("diarrhoea_level", 0) >= 1:
        add("diarrhoea", 0.84, "nlp_feature")

    if (
        features.get("vomiting_level", 0) >= 1
        or features.get("diarrhoea_level", 0) >= 1
    ):
        add(
            "gastrointestinal illness",
            0.70 + moderate_prob * 0.15,
            "symptom_pattern"
        )

    if (
        features.get("eat_drink_status", 0) >= 1
        and (
            features.get("vomiting_level", 0) >= 1
            or features.get("diarrhoea_level", 0) >= 1
        )
    ):
        add(
            "dehydration risk",
            0.72 + severe_prob * 0.15,
            "risk_symptom"
        )

    # 4. General symptom pattern
    if features.get("severe_weakness", 0) == 1:
        add("weakness", 0.80, "nlp_feature")

    if features.get("location", "") == "head":
        add("headache", 0.72, "location_symptom")

    ranked = list(scores.values())

    for item in ranked:
        item["confidence"] = round(item["confidence"], 2)
        item["sources"] = sorted(list(item["sources"]))

    # Ensure minimum 3 ranked symptoms
    existing_names = {
        item["symptom"].lower()
        for item in ranked
    }

    fallback_candidates = []

    location = features.get("location", "")

    if location == "chest":
        fallback_candidates.extend([
            ("respiratory infection", 0.65),
            ("cough", 0.62),
            ("chest pain", 0.60),
        ])

    elif location in ["stomach", "abdomen"]:
        fallback_candidates.extend([
            ("stomach pain", 0.65),
            ("gastrointestinal illness", 0.62),
            ("vomiting", 0.60),
            ("diarrhoea", 0.60),
        ])

    elif location == "head":
        fallback_candidates.extend([
            ("headache", 0.65),
            ("weakness", 0.60),
        ])

    else:
        fallback_candidates.extend([
            ("weakness", 0.55),
        ])

    for symptom_name, confidence in fallback_candidates:

        if len(ranked) >= 3:
            break

        if symptom_name.lower() not in existing_names:

            ranked.append({
                "symptom": symptom_name,
                "confidence": round(confidence, 2),
                "sources": ["backend_fallback"]
            })

            existing_names.add(symptom_name.lower())

    ranked.sort(key=lambda x: x["confidence"], reverse=True)

    return ranked[:3]

@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/")
def root():
    web_index = WEB_DIR / "index.html"
    if web_index.is_file():
        return FileResponse(web_index)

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

    (
        features,
        detected_symptoms,
        combined_final_text
    ) = build_features_from_frontend_input(input_data)

    input_df = pd.DataFrame([features])

    (
        severity,
        decision_type,
        model_confidence,
        severity_probabilities
    ) = predict_with_model(
        model_type,
        input_df,
        features
    )

    possible_symptoms = build_ranked_possible_symptoms(
        detected_symptoms,
        features,
        severity_probabilities
    )

    recommendation = RECOMMENDATIONS.get(
        severity,
        "More information is needed."
    )

    severity_label = severity

    # Translate backend outputs to Kriol
    if input_data.language.lower() == "kriol":

        severity_label = translate_output_to_kriol(
            "severity",
            severity
        )

        recommendation = translate_output_to_kriol(
            "recommendations",
            recommendation
        )

        possible_symptoms = (
            translate_possible_symptoms_to_kriol(
                possible_symptoms
            )
        )

    return {
        "selected_model": model_type,

        "symptom_text": combined_final_text,

        "possible_symptoms": possible_symptoms,

        "features_used": features,

        # translated display label
        "severity": severity_label,

        # original severity code
        "severity_code": severity,

        "severity_probabilities": {
            "mild": round(
                severity_probabilities.get("mild", 0.0),
                4
            ),

            "moderate": round(
                severity_probabilities.get("moderate", 0.0),
                4
            ),

            "severe": round(
                severity_probabilities.get("severe", 0.0),
                4
            )
        },

        "recommendation": recommendation,

        "decision_type": decision_type,

        "model_confidence": round(
            model_confidence,
            4
        )
    }


@app.get("/{asset_path:path}", include_in_schema=False)
def serve_web_app(asset_path: str):
    """Serve Flutter web assets and support client-side routes."""
    if not WEB_DIR.is_dir():
        return {"detail": "Not Found"}

    requested_file = (WEB_DIR / asset_path).resolve()
    try:
        requested_file.relative_to(WEB_DIR.resolve())
    except ValueError:
        return {"detail": "Not Found"}

    if requested_file.is_file():
        return FileResponse(requested_file)

    web_index = WEB_DIR / "index.html"
    if web_index.is_file():
        return FileResponse(web_index)

    return {"detail": "Not Found"}
