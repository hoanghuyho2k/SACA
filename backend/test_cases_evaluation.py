import json
import joblib
import pandas as pd
from pathlib import Path
from sklearn.metrics import confusion_matrix, ConfusionMatrixDisplay
import matplotlib.pyplot as plt

MODEL_DIR = Path(__file__).resolve().parent / "trained_models"

LR_MODEL = joblib.load(MODEL_DIR / "model_lr.joblib")
RF_MODEL = joblib.load(MODEL_DIR / "model_rf.joblib")
SVM_MODEL = joblib.load(MODEL_DIR / "model_svm.joblib")

with open(MODEL_DIR / "hybrid_config.json", "r") as f:
    HYBRID_CONFIG = json.load(f)

RF_CONF_THRESHOLD_LOW = HYBRID_CONFIG.get("rf_conf_threshold_low", 0.55)
RF_CONF_THRESHOLD_HIGH = HYBRID_CONFIG.get("rf_conf_threshold_high", 0.80)


# =========================
# RULE-BASED EMERGENCY
# =========================
def emergency_rule_check(features):
    if features["breathing_difficulty"] == 1:
        return "severe"

    if features["chest_pain"] == 1 and features["intensity"] == 3:
        return "severe"

    if features["pain_score"] >= 8 and features["worsening"] >= 2:
        return "severe"

    if features["additional_pain_areas"] >= 2 and features["pain_score"] >= 7:
        return "severe"

    return None


# =========================
# FEATURE ENGINEERING
# =========================
def add_engineered_features(features: dict):
    if "medicine_type" not in features or not features["medicine_type"]:
        features["medicine_type"] = "none"

    features["medicine_type"] = str(features["medicine_type"]).lower()

    features["moderate_signal"] = (
        int(features["intensity"] == 2) +
        int(features["duration_days_group"] >= 2) +
        int(features["worsening"] >= 2) +
        int(features["fever_flag"] >= 1) +
        int(features["eat_drink_status"] == 1) +
        int(4 <= features["pain_score"] <= 7) +
        int(features["medicine_taken"] == 1) +
        int(features["additional_pain_areas"] == 1)
    )

    features["emergency_signal"] = (
        int(features["breathing_difficulty"] == 1) +
        int(features["chest_pain"] == 1 and features["intensity"] >= 2) +
        int(features["severe_weakness"] == 1 and features["worsening"] >= 2) +
        int(features["pain_score"] >= 8) +
        int(features["additional_pain_areas"] >= 2 and features["pain_score"] >= 7) +
        int(features["medicine_taken"] == 1 and features["worsening"] >= 3 and features["pain_score"] >= 7)
    )

    features["gastro_signal"] = (
        int(features["location"] == "stomach") +
        int(features["vomiting_level"] >= 1) +
        int(features["diarrhoea_level"] >= 1) +
        int(features["eat_drink_status"] >= 1)
    )

    features["respiratory_signal"] = (
        int(features["location"] == "chest") +
        int(features["cough_flag"] == 1) +
        int(features["breathing_difficulty"] == 1)
    )

    return features


# =========================
# HYBRID MODEL
# =========================
def predict_hybrid(features, X):
    emergency = emergency_rule_check(features)
    if emergency:
        return emergency, "rule_based"

    rf_probs = RF_MODEL.predict_proba(X)[0]
    rf_pred = RF_MODEL.classes_[rf_probs.argmax()]
    rf_conf = max(rf_probs)

    if rf_conf >= RF_CONF_THRESHOLD_HIGH:
        return rf_pred, "rf_high_conf"

    if rf_conf < RF_CONF_THRESHOLD_LOW:
        return SVM_MODEL.predict(X)[0], "svm_fallback"

    svm_pred = SVM_MODEL.predict(X)[0]

    if svm_pred == rf_pred:
        return rf_pred, "agree"

    if features["emergency_signal"] >= 1:
        return "severe", "safety_override"

    if features["moderate_signal"] >= 3:
        return "moderate", "moderate_bias"

    return rf_pred, "rf_default"


# =========================
# 30 REALISTIC TEST CASES
# =========================
test_cases = [
    # =========================
    # MILD CASES
    # =========================
    {
        "name": "Mild general tiredness",
        "features": {"location": "whole body", "intensity": 1, "duration_days_group": 1, "worsening": 0, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 2, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild cough no breathing issue",
        "features": {"location": "chest", "intensity": 1, "duration_days_group": 1, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 1, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 4, "pain_score": 3, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild sore throat",
        "features": {"location": "throat", "intensity": 1, "duration_days_group": 2, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 3, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild headache short duration",
        "features": {"location": "head", "intensity": 1, "duration_days_group": 1, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 3, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild stomach discomfort",
        "features": {"location": "stomach", "intensity": 1, "duration_days_group": 1, "worsening": 0, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 3, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild body ache improving",
        "features": {"location": "whole body", "intensity": 1, "duration_days_group": 2, "worsening": 0, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 3, "medicine_taken": 1, "medicine_type": "traditional_medicine", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild cough with low pain",
        "features": {"location": "chest", "intensity": 1, "duration_days_group": 2, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 1, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 4, "pain_score": 2, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild dizziness only",
        "features": {"location": "head", "intensity": 1, "duration_days_group": 1, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 4, "pain_score": 2, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild shoulder pain localised",
        "features": {"location": "left shoulder", "intensity": 1, "duration_days_group": 1, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 3, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "mild"
    },
    {
        "name": "Mild lower back pain",
        "features": {"location": "lower back", "intensity": 1, "duration_days_group": 2, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 3, "pain_score": 3, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 0},
        "expected": "mild"
    },

    # =========================
    # MODERATE CASES
    # =========================
    {
        "name": "Moderate fever three days",
        "features": {"location": "whole body", "intensity": 2, "duration_days_group": 3, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 2, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 8, "pain_score": 6, "medicine_taken": 1, "medicine_type": "fever_reducer", "additional_pain_areas": 1},
        "expected": "moderate"
    },
    {
        "name": "Moderate stomach pain vomiting",
        "features": {"location": "stomach", "intensity": 2, "duration_days_group": 2, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 1, "diarrhoea_level": 0, "eat_drink_status": 1, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 7, "pain_score": 5, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 1},
        "expected": "moderate"
    },
    {
        "name": "Moderate diarrhoea and vomiting",
        "features": {"location": "stomach", "intensity": 2, "duration_days_group": 3, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 2, "diarrhoea_level": 1, "eat_drink_status": 1, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 10, "pain_score": 6, "medicine_taken": 1, "medicine_type": "unknown", "additional_pain_areas": 1},
        "expected": "moderate"
    },
    {
        "name": "Moderate cough with fever",
        "features": {"location": "chest", "intensity": 2, "duration_days_group": 3, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 2, "cough_flag": 1, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 9, "pain_score": 5, "medicine_taken": 1, "medicine_type": "fever_reducer", "additional_pain_areas": 0},
        "expected": "moderate"
    },
    {
        "name": "Moderate headache dizziness",
        "features": {"location": "head", "intensity": 2, "duration_days_group": 2, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 6, "pain_score": 6, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 1},
        "expected": "moderate"
    },
    {
        "name": "Moderate abdomen pain one week",
        "features": {"location": "stomach", "intensity": 2, "duration_days_group": 4, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 1, "eat_drink_status": 1, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 7, "pain_score": 5, "medicine_taken": 1, "medicine_type": "traditional_medicine", "additional_pain_areas": 1},
        "expected": "moderate"
    },
    {
        "name": "Moderate fever no medicine",
        "features": {"location": "whole body", "intensity": 2, "duration_days_group": 2, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 2, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 7, "pain_score": 5, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "moderate"
    },
    {
        "name": "Moderate chest cough no breathing difficulty",
        "features": {"location": "chest", "intensity": 2, "duration_days_group": 3, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 0, "fever_flag": 1, "cough_flag": 1, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 7, "pain_score": 4, "medicine_taken": 1, "medicine_type": "unknown", "additional_pain_areas": 0},
        "expected": "moderate"
    },
    {
        "name": "Moderate vomiting cannot eat much",
        "features": {"location": "stomach", "intensity": 2, "duration_days_group": 2, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 2, "diarrhoea_level": 0, "eat_drink_status": 1, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 9, "pain_score": 6, "medicine_taken": 1, "medicine_type": "unknown", "additional_pain_areas": 1},
        "expected": "moderate"
    },
    {
        "name": "Moderate body pain after medicine",
        "features": {"location": "whole body", "intensity": 2, "duration_days_group": 3, "worsening": 1, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 7, "pain_score": 6, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 1},
        "expected": "moderate"
    },

    # =========================
    # SEVERE CASES
    # =========================
    {
        "name": "Severe breathing emergency",
        "features": {"location": "chest", "intensity": 3, "duration_days_group": 1, "worsening": 3, "breathing_difficulty": 1, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 0, "cough_flag": 1, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 15, "pain_score": 9, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 1},
        "expected": "severe"
    },
    {
        "name": "Severe chest pain",
        "features": {"location": "chest", "intensity": 3, "duration_days_group": 1, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 1, "severe_weakness": 0, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 12, "pain_score": 9, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 0},
        "expected": "severe"
    },
    {
        "name": "Severe dehydration risk",
        "features": {"location": "stomach", "intensity": 3, "duration_days_group": 2, "worsening": 3, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 2, "diarrhoea_level": 2, "eat_drink_status": 2, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 14, "pain_score": 8, "medicine_taken": 1, "medicine_type": "unknown", "additional_pain_areas": 1},
        "expected": "severe"
    },
    {
        "name": "Severe widespread pain worsening",
        "features": {"location": "whole body", "intensity": 3, "duration_days_group": 2, "worsening": 3, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 2, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 1, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 12, "pain_score": 9, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 2},
        "expected": "severe"
    },
    {
        "name": "Severe fainting weakness",
        "features": {"location": "whole body", "intensity": 3, "duration_days_group": 1, "worsening": 3, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 10, "pain_score": 8, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 1},
        "expected": "severe"
    },
    {
        "name": "Severe chest pain after medicine",
        "features": {"location": "chest", "intensity": 3, "duration_days_group": 2, "worsening": 3, "breathing_difficulty": 0, "chest_pain": 1, "severe_weakness": 1, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 14, "pain_score": 8, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 1},
        "expected": "severe"
    },
    {
        "name": "Severe breathing with fever",
        "features": {"location": "chest", "intensity": 3, "duration_days_group": 3, "worsening": 3, "breathing_difficulty": 1, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 2, "cough_flag": 1, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 16, "pain_score": 8, "medicine_taken": 1, "medicine_type": "fever_reducer", "additional_pain_areas": 1},
        "expected": "severe"
    },
    {
        "name": "Severe stomach pain cannot drink",
        "features": {"location": "stomach", "intensity": 3, "duration_days_group": 1, "worsening": 3, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 2, "diarrhoea_level": 1, "eat_drink_status": 2, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 13, "pain_score": 9, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 1},
        "expected": "severe"
    },
    {
        "name": "Severe multiple pain areas",
        "features": {"location": "lower back", "intensity": 3, "duration_days_group": 2, "worsening": 3, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 0, "cough_flag": 0, "vomiting_level": 0, "diarrhoea_level": 0, "eat_drink_status": 0, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 10, "pain_score": 9, "medicine_taken": 1, "medicine_type": "painkiller", "additional_pain_areas": 2},
        "expected": "severe"
    },
    {
        "name": "Severe very high pain no medicine",
        "features": {"location": "abdomen", "intensity": 3, "duration_days_group": 2, "worsening": 2, "breathing_difficulty": 0, "chest_pain": 0, "severe_weakness": 1, "fever_flag": 1, "cough_flag": 0, "vomiting_level": 1, "diarrhoea_level": 0, "eat_drink_status": 1, "age_group": "adult", "gender": "unknown", "bp_level": "normal", "cholesterol_level": "normal", "weight_score": 11, "pain_score": 10, "medicine_taken": 0, "medicine_type": "none", "additional_pain_areas": 1},
        "expected": "severe"
    }
]

# =========================
# RUN
# =========================
results = []

for case in test_cases:
    features = add_engineered_features(case["features"].copy())
    X = pd.DataFrame([features])

    lr_pred = LR_MODEL.predict(X)[0]
    rf_pred = RF_MODEL.predict(X)[0]
    svm_pred = SVM_MODEL.predict(X)[0]
    hybrid_pred, decision = predict_hybrid(features, X)

    results.append({
        "test_case": case["name"],
        "expected": case["expected"],
        "lr": lr_pred,
        "rf": rf_pred,
        "svm": svm_pred,
        "hybrid": hybrid_pred,
        "decision": decision
    })

df = pd.DataFrame(results)
print(df)

summary = {
    "lr_accuracy": (df["lr"] == df["expected"]).mean(),
    "rf_accuracy": (df["rf"] == df["expected"]).mean(),
    "svm_accuracy": (df["svm"] == df["expected"]).mean(),
    "hybrid_accuracy": (df["hybrid"] == df["expected"]).mean(),
    "total": len(df)
}

LABELS = ["mild", "moderate", "severe"]

def save_confusion_matrix(y_true, y_pred, model_name):
    cm = confusion_matrix(y_true, y_pred, labels=LABELS)

    disp = ConfusionMatrixDisplay(
        confusion_matrix=cm,
        display_labels=LABELS
    )

    disp.plot(values_format="d")
    plt.title(f"{model_name} Confusion Matrix")
    plt.xlabel("Predicted Severity")
    plt.ylabel("Actual Severity")

    output_path = MODEL_DIR / f"{model_name.lower().replace(' ', '_')}_confusion_matrix.png"
    plt.savefig(output_path, bbox_inches="tight")
    plt.close()

    print(f"Saved confusion matrix: {output_path}")


# =========================
# CONFUSION MATRICES
# =========================
save_confusion_matrix(df["expected"], df["lr"], "Logistic Regression")
save_confusion_matrix(df["expected"], df["rf"], "Random Forest")
save_confusion_matrix(df["expected"], df["svm"], "SVM")
save_confusion_matrix(df["expected"], df["hybrid"], "Hybrid")

print("\nSummary:")
print(json.dumps(summary, indent=2))


# =========================
# MODEL ACCURACY COMPARISON
# =========================
import matplotlib.pyplot as plt

accuracy_data = {
    "Logistic Regression": summary["lr_accuracy"],
    "Random Forest": summary["rf_accuracy"],
    "SVM": summary["svm_accuracy"],
    "Hybrid": summary["hybrid_accuracy"]
}

plt.figure()
plt.bar(accuracy_data.keys(), accuracy_data.values())
plt.ylim(0, 1)
plt.ylabel("Accuracy")
plt.title("Model Accuracy Comparison")
plt.xticks(rotation=20)

comparison_path = MODEL_DIR / "model_accuracy_comparison.png"
plt.savefig(comparison_path, bbox_inches="tight")
plt.close()

print(f"Saved model comparison chart: {comparison_path}")