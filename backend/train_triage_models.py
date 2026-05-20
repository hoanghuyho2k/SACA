import json
import joblib
import pandas as pd
from pathlib import Path

from sklearn.model_selection import train_test_split
from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.linear_model import LogisticRegression
from sklearn.ensemble import RandomForestClassifier
from sklearn.svm import SVC

from imblearn.over_sampling import SMOTE
from imblearn.pipeline import Pipeline as ImbPipeline

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_PATH = BASE_DIR / "data" / "processed" / "final_triage_dataset.csv"
MODEL_DIR = Path(__file__).resolve().parent / "trained_models"
MODEL_DIR.mkdir(exist_ok=True)

df = pd.read_csv(DATA_PATH)
target_col = "severity"

# -------------------------------------------------
# Feature engineering
# -------------------------------------------------
df["moderate_signal"] = (
    (df["intensity"] == 2).astype(int) +
    (df["duration_days_group"] >= 2).astype(int) +
    (df["worsening"] == 2).astype(int) +
    (df["fever_flag"] >= 1).astype(int) +
    (df["eat_drink_status"] == 1).astype(int) +
    ((df["pain_score"] >= 4) & (df["pain_score"] <= 7)).astype(int) +
    (df["medicine_taken"] == 1).astype(int) +
    (df["additional_pain_areas"] == 1).astype(int)
)

df["emergency_signal"] = (
    (df["breathing_difficulty"] == 1).astype(int) +
    ((df["chest_pain"] == 1) & (df["intensity"] >= 2)).astype(int) +
    ((df["severe_weakness"] == 1) & (df["worsening"] >= 2)).astype(int) +
    (df["pain_score"] >= 8).astype(int) +
    ((df["additional_pain_areas"] >= 2) & (df["pain_score"] >= 7)).astype(int) +
    ((df["medicine_taken"] == 1) & (df["worsening"] >= 2)).astype(int)
)

df["gastro_signal"] = (
    (df["location"] == "stomach").astype(int) +
    (df["vomiting_level"] >= 1).astype(int) +
    (df["diarrhoea_level"] >= 1).astype(int) +
    (df["eat_drink_status"] >= 1).astype(int)
)

df["respiratory_signal"] = (
    (df["location"] == "chest").astype(int) +
    (df["cough_flag"] == 1).astype(int) +
    (df["breathing_difficulty"] == 1).astype(int)
)

# -------------------------------------------------
# Structured features
# -------------------------------------------------
structured_features = [
    "location",
    "intensity",
    "duration_days_group",
    "worsening",
    "breathing_difficulty",
    "chest_pain",
    "severe_weakness",
    "fever_flag",
    "cough_flag",
    "vomiting_level",
    "diarrhoea_level",
    "eat_drink_status",
    "age_group",
    "gender",
    "bp_level",
    "cholesterol_level",
    "weight_score",
    "pain_score",
    "medicine_taken",
    "medicine_type",
    "additional_pain_areas",
    "moderate_signal",
    "emergency_signal",
    "gastro_signal",
    "respiratory_signal",
]

categorical_features = [
    "location",
    "age_group",
    "gender",
    "bp_level",
    "cholesterol_level",
    "medicine_type"
]

numeric_features = [
    "intensity",
    "duration_days_group",
    "worsening",
    "breathing_difficulty",
    "chest_pain",
    "severe_weakness",
    "fever_flag",
    "cough_flag",
    "vomiting_level",
    "diarrhoea_level",
    "eat_drink_status",
    "weight_score",
    "pain_score",
    "medicine_taken",
    "additional_pain_areas",
    "moderate_signal",
    "emergency_signal",
    "gastro_signal",
    "respiratory_signal",
]

preprocessor = ColumnTransformer(
    transformers=[
        ("cat", OneHotEncoder(handle_unknown="ignore"), categorical_features),
        ("num", "passthrough", numeric_features),
    ]
)

X = df[structured_features]
y = df[target_col]

X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.2,
    random_state=42,
    stratify=y
)

class_weight = {
    "mild": 2,
    "moderate": 3,
    "severe": 1
}

smote = SMOTE(random_state=42)

# -------------------------------------------------
# Model 1: Logistic Regression
# -------------------------------------------------
lr_model = ImbPipeline([
    ("preprocessor", preprocessor),
    ("smote", smote),
    ("classifier", LogisticRegression(
        max_iter=3000,
        class_weight=class_weight
    ))
])

lr_model.fit(X_train, y_train)
lr_preds = lr_model.predict(X_test)

lr_results = {
    "name": "Logistic Regression",
    "accuracy": float(accuracy_score(y_test, lr_preds)),
    "classification_report": classification_report(
        y_test, lr_preds, output_dict=True, zero_division=0
    ),
    "confusion_matrix": confusion_matrix(
        y_test, lr_preds, labels=["mild", "moderate", "severe"]
    ).tolist()
}

joblib.dump(lr_model, MODEL_DIR / "model_lr.joblib")

# -------------------------------------------------
# Model 2: Random Forest
# -------------------------------------------------
rf_model = ImbPipeline([
    ("preprocessor", preprocessor),
    ("smote", smote),
    ("classifier", RandomForestClassifier(
        n_estimators=300,
        random_state=42,
        class_weight=class_weight,
        min_samples_leaf=2
    ))
])

rf_model.fit(X_train, y_train)
rf_preds = rf_model.predict(X_test)

rf_results = {
    "name": "Random Forest",
    "accuracy": float(accuracy_score(y_test, rf_preds)),
    "classification_report": classification_report(
        y_test, rf_preds, output_dict=True, zero_division=0
    ),
    "confusion_matrix": confusion_matrix(
        y_test, rf_preds, labels=["mild", "moderate", "severe"]
    ).tolist()
}

joblib.dump(rf_model, MODEL_DIR / "model_rf.joblib")

# -------------------------------------------------
# Model 3: SVM
# -------------------------------------------------
svm_model = ImbPipeline([
    ("preprocessor", preprocessor),
    ("smote", smote),
    ("classifier", SVC(
        kernel="rbf",
        probability=True,
        class_weight=class_weight,
        random_state=42
    ))
])

svm_model.fit(X_train, y_train)
svm_preds = svm_model.predict(X_test)

svm_results = {
    "name": "SVM",
    "accuracy": float(accuracy_score(y_test, svm_preds)),
    "classification_report": classification_report(
        y_test, svm_preds, output_dict=True, zero_division=0
    ),
    "confusion_matrix": confusion_matrix(
        y_test, svm_preds, labels=["mild", "moderate", "severe"]
    ).tolist()
}

joblib.dump(svm_model, MODEL_DIR / "model_svm.joblib")

# -------------------------------------------------
# Hybrid Evaluation on Dataset Test Split
# Rule-based emergency detection + Random Forest primary + SVM fallback
# -------------------------------------------------

RF_CONF_THRESHOLD_LOW = 0.55
RF_CONF_THRESHOLD_HIGH = 0.80
LABELS = ["mild", "moderate", "severe"]


def predict_hybrid_dataset(features: dict, x_row: pd.DataFrame):
    """
    Hybrid prediction logic evaluated on the same X_test split.
    Rule-based logic only handles clear emergency cases.
    RF is the primary model.
    SVM is used only when RF confidence is low.
    """

    # 1. Strict rule-based emergency detection
    if (
        features.get("breathing_difficulty", 0) == 1
        and features.get("intensity", 0) == 3
        and features.get("pain_score", 0) >= 8
    ):
        return "severe", "rule_based_breathing"

    if (
        features.get("chest_pain", 0) == 1
        and features.get("intensity", 0) == 3
        and features.get("pain_score", 0) >= 8
    ):
        return "severe", "rule_based_chest_pain"

    if (
        features.get("eat_drink_status", 0) == 2
        and features.get("vomiting_level", 0) >= 1
        and features.get("diarrhoea_level", 0) >= 1
    ):
        return "severe", "rule_based_dehydration"

    # 2. Random Forest as primary model
    rf_probs = rf_model.predict_proba(x_row)[0]
    rf_classes = rf_model.classes_
    rf_idx = rf_probs.argmax()
    rf_pred = rf_classes[rf_idx]
    rf_conf = float(rf_probs[rf_idx])

    if rf_conf >= RF_CONF_THRESHOLD_HIGH:
        return rf_pred, "random_forest_high_conf"

    # 3. SVM fallback for low RF confidence
    if rf_conf < RF_CONF_THRESHOLD_LOW:
        svm_pred = svm_model.predict(x_row)[0]
        return svm_pred, "svm_fallback_low_conf"

    # 4. Agreement check
    svm_pred = svm_model.predict(x_row)[0]

    if svm_pred == rf_pred:
        return rf_pred, "rf_svm_agree"

    # 5. Safer disagreement handling
    # Only escalate to severe if there are multiple emergency indicators.
    if features.get("emergency_signal", 0) >= 2:
        return "severe", "disagreement_safety_override"

    # Moderate bias only when moderate signal is strong and no strong emergency signal.
    if (
        features.get("moderate_signal", 0) >= 4
        and features.get("emergency_signal", 0) == 0
    ):
        return "moderate", "disagreement_moderate_bias"

    return rf_pred, "disagreement_rf_default"


hybrid_preds = []
hybrid_decisions = []

for i in range(len(X_test)):
    x_row = X_test.iloc[[i]]
    features = X_test.iloc[i].to_dict()

    pred, decision_type = predict_hybrid_dataset(features, x_row)

    hybrid_preds.append(pred)
    hybrid_decisions.append(decision_type)


hybrid_results = {
    "name": "Hybrid",
    "description": "Rule-based emergency detection + Random Forest primary + SVM fallback",
    "accuracy": float(accuracy_score(y_test, hybrid_preds)),
    "classification_report": classification_report(
        y_test,
        hybrid_preds,
        output_dict=True,
        zero_division=0
    ),
    "confusion_matrix": confusion_matrix(
        y_test,
        hybrid_preds,
        labels=LABELS
    ).tolist(),
    "decision_breakdown": pd.Series(hybrid_decisions).value_counts().to_dict(),
    "rf_conf_threshold_low": RF_CONF_THRESHOLD_LOW,
    "rf_conf_threshold_high": RF_CONF_THRESHOLD_HIGH,
    "rules": [
        "breathing_difficulty == 1 and intensity >= 2 -> severe",
        "chest_pain == 1 and intensity == 3 and pain_score >= 8 -> severe",
        "eat_drink_status == 2 and vomiting_level >= 1 and diarrhoea_level >= 1 -> severe",
        "emergency_signal >= 2 during RF/SVM disagreement -> severe",
        "moderate_signal >= 4 and emergency_signal == 0 during disagreement -> moderate"
    ],
    "primary_model": "model_rf.joblib",
    "fallback_model": "model_svm.joblib"
}

print("\n=== Hybrid ===")
print("Accuracy:", hybrid_results["accuracy"])
print(classification_report(y_test, hybrid_preds, zero_division=0))
print("Decision breakdown:", hybrid_results["decision_breakdown"])

# -------------------------------------------------
# Hybrid configuration
# -------------------------------------------------
hybrid_info = hybrid_results

with open(MODEL_DIR / "hybrid_config.json", "w", encoding="utf-8") as f:
    json.dump(hybrid_info, f, indent=2)

summary = {
    "lr": lr_results,
    "rf": rf_results,
    "svm": svm_results,
    "hybrid": hybrid_info
}

with open(MODEL_DIR / "metrics_summary.json", "w", encoding="utf-8") as f:
    json.dump(summary, f, indent=2)

print("\n=== Logistic Regression ===")
print("Accuracy:", lr_results["accuracy"])
print(classification_report(y_test, lr_preds, zero_division=0))

print("\n=== Random Forest ===")
print("Accuracy:", rf_results["accuracy"])
print(classification_report(y_test, rf_preds, zero_division=0))

print("\n=== SVM ===")
print("Accuracy:", svm_results["accuracy"])
print(classification_report(y_test, svm_preds, zero_division=0))

print("\nSaved models and metrics in:", MODEL_DIR)