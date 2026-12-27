"""SACA HTTP API: assessment endpoints plus same-origin hosting of the Flutter web app."""

import os
from pathlib import Path

import pandas as pd
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse

from backend.lexicon import (
    detect_emergency_phrases,
    extract_duration_worsening_features,
    extract_symptoms,
    normalize_phrase,
    normalize_text,
    translate_kriol,
    translate_output_to_kriol,
)
from backend.schemas import FinalAssessmentInput, StartAssessmentInput
from backend.triage import (
    BASIC_SYMPTOMS,
    BODY_LOCATION_OPTIONS,
    MODELS,
    RECOMMENDATIONS,
    VALID_MODELS,
    build_features,
    estimate_weight_score,
    generate_followup_questions,
    infer_location,
    predict,
    rank_possible_symptoms,
)

WEB_DIR = Path(__file__).resolve().parent.parent / "frontend" / "build" / "web"

app = FastAPI(
    title="SACA Assessment API",
    version="1.1.0",
    description=(
        "Multilingual (English/Kriol) symptom assessment prototype. "
        "For demonstration only; not a medical device and not medical advice."
    ),
)

LOCAL_ORIGINS = [
    f"http://{host}:{port}"
    for host in ("localhost", "127.0.0.1")
    for port in (3000, 5173, 8000, 8080)
]
cors_origins = [
    origin.strip()
    for origin in os.getenv("SACA_CORS_ORIGINS", ",".join(LOCAL_ORIGINS)).split(",")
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


@app.get("/health")
def health():
    return {"status": "ok", "models_loaded": sorted(MODELS)}


@app.get("/")
def root():
    web_index = WEB_DIR / "index.html"
    if web_index.is_file():
        return FileResponse(web_index)
    return {
        "message": "SACA Kriol API running",
        "available_models": list(VALID_MODELS),
        "comparison_models": ["lr", "rf", "svm"],
        "final_model": "hybrid",
    }


@app.post("/start_assessment")
def start_assessment(input_data: StartAssessmentInput):
    normalized = normalize_text(input_data.text)
    kriol = translate_kriol(normalized)
    text = kriol["analysis_text"]

    selected = [normalize_phrase(s) for s in input_data.selected_basic_symptoms if s]
    all_symptoms = sorted(set(kriol["phrase_symptoms"] + extract_symptoms(text) + selected))
    location = input_data.location.strip().lower() or infer_location(all_symptoms, kriol["translated_text"])

    return {
        "language": input_data.language,
        "input_mode": input_data.input_mode,
        "original_text": input_data.text,
        "normalized_text": normalized,
        "translated_text": kriol["translated_text"],
        "matched_words": kriol["matched_words"],
        "phrase_matches": kriol["phrase_matches"],
        "symptoms": all_symptoms,
        "selected_basic_symptoms": selected,
        "basic_symptom_options": BASIC_SYMPTOMS,
        "body_location_options": BODY_LOCATION_OPTIONS,
        "location": location,
        "weight_score": estimate_weight_score(all_symptoms),
        "duration_worsening_hints": extract_duration_worsening_features(text),
        "emergency_phrase_hits": detect_emergency_phrases(text),
        "followup_questions": generate_followup_questions(location),
    }


@app.post("/final_assessment")
def final_assessment(input_data: FinalAssessmentInput):
    features, detected_symptoms, combined_text, emergency_hits = build_features(input_data)
    emergency_labels = {hit["emergency_label"] for hit in emergency_hits}

    severity, decision_type, confidence, probabilities = predict(
        input_data.model_type, pd.DataFrame([features]), features, emergency_labels)

    possible_symptoms = rank_possible_symptoms(detected_symptoms, features, probabilities)
    recommendation = RECOMMENDATIONS.get(severity, RECOMMENDATIONS["unknown"])
    severity_label = severity

    if input_data.language == "kriol":
        severity_label = translate_output_to_kriol("severity", severity)
        recommendation = translate_output_to_kriol("recommendations", recommendation)
        possible_symptoms = [
            {**item, "symptom": translate_output_to_kriol("symptoms", item["symptom"])}
            for item in possible_symptoms
        ]

    return {
        "selected_model": input_data.model_type,
        "symptom_text": combined_text,
        "possible_symptoms": possible_symptoms,
        "features_used": features,
        "severity": severity_label,
        "severity_code": severity,
        "severity_probabilities": {
            label: round(probabilities.get(label, 0.0), 4) for label in ("mild", "moderate", "severe")
        },
        "recommendation": recommendation,
        "decision_type": decision_type,
        "model_confidence": round(confidence, 4),
        "safety_flags": sorted(emergency_labels),
    }


@app.get("/{asset_path:path}", include_in_schema=False)
def serve_web_app(asset_path: str):
    """Serve Flutter web assets; unknown routes fall back to index.html for client-side routing."""
    not_found = JSONResponse({"detail": "Not Found"}, status_code=404)
    if not WEB_DIR.is_dir():
        return not_found

    requested = (WEB_DIR / asset_path).resolve()
    try:
        requested.relative_to(WEB_DIR.resolve())
    except ValueError:
        return not_found
    if requested.is_file():
        return FileResponse(requested)
    # A missing file with an extension (e.g. /missing.js) is a real 404, not an app route.
    if Path(asset_path).suffix:
        return not_found

    web_index = WEB_DIR / "index.html"
    return FileResponse(web_index) if web_index.is_file() else not_found
