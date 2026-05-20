import pandas as pd
import random
from pathlib import Path

random.seed(42)

BASE_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = BASE_DIR / "data" / "raw"
PROCESSED_DIR = BASE_DIR / "data" / "processed"
PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

profile_path = RAW_DIR / "Disease_symptom_and_patient_profile_dataset.csv"
weight_path = RAW_DIR / "Symptom-severity.csv"

df = pd.read_csv(profile_path, encoding="latin1")
symptom_weight_df = pd.read_csv(weight_path, encoding="latin1")

# -----------------------------
# Build symptom weight lookup
# -----------------------------
weight_lookup = {
    str(row["Symptom"]).strip().lower().replace("_", " "): int(row["weight"])
    for _, row in symptom_weight_df.iterrows()
}

fallback_weight_lookup = {
    "fever": 5,
    "cough": 4,
    "fatigue": 3,
    "breathing difficulty": 7,
    "difficulty breathing": 7,
    "chest pain": 8,
    "stomach pain": 6,
    "vomiting": 5,
    "diarrhoea": 5,
    "weakness": 4,
    "illness": 3
}

def get_weight(symptom_name: str) -> int:
    s = symptom_name.strip().lower()
    if s in weight_lookup:
        return weight_lookup[s]
    return fallback_weight_lookup.get(s, 3)

# -----------------------------
# Severity mapping
# -----------------------------
mild_diseases = {
    "common cold", "allergic rhinitis", "eczema", "acne",
    "conjunctivitis (pink eye)", "migraine", "sinusitis",
    "tonsillitis", "otitis media (ear infection)", "rubella",
    "mumps", "chickenpox", "psoriasis", "hemorrhoids"
}

moderate_diseases = {
    "influenza", "asthma", "bronchitis", "gastroenteritis",
    "urinary tract infection", "urinary tract infection (uti)",
    "malaria", "dengue fever", "typhoid fever", "tuberculosis",
    "pneumonia", "hepatitis", "hepatitis b", "cholera",
    "diverticulitis", "pancreatitis", "appendicitis"
}

severe_keywords = [
    "cancer", "stroke", "sepsis", "ebola", "myocardial infarction",
    "coronary artery disease", "hypertensive heart disease",
    "pneumothorax", "hiv/aids", "chronic kidney disease",
    "brain tumor", "liver disease", "kidney disease",
    "pneumocystis pneumonia", "copd"
]

def map_severity(disease: str) -> str:
    d = str(disease).strip().lower()

    if d in mild_diseases:
        return "mild"
    if d in moderate_diseases:
        return "moderate"
    for keyword in severe_keywords:
        if keyword in d:
            return "severe"

    if "cold" in d or "eczema" in d or "acne" in d:
        return "mild"
    if "asthma" in d or "bronchitis" in d or "influenza" in d or "infection" in d:
        return "moderate"
    return "severe"

# -----------------------------
# Symptom text
# -----------------------------
def make_symptom_text(row):
    symptoms = []
    if str(row["Fever"]).strip().lower() == "yes":
        symptoms.append("fever")
    if str(row["Cough"]).strip().lower() == "yes":
        symptoms.append("cough")
    if str(row["Fatigue"]).strip().lower() == "yes":
        symptoms.append("fatigue")
    if str(row["Difficulty Breathing"]).strip().lower() == "yes":
        symptoms.append("breathing difficulty")
    return " ".join(symptoms) if symptoms else "general illness"

def infer_location(symptom_text: str, disease: str) -> str:
    s = symptom_text.lower()
    d = str(disease).lower()

    if "breathing" in s or "cough" in s or "pneumonia" in d or "bronch" in d or "asthma" in d:
        return "chest"
    if "appendicitis" in d or "gastro" in d or "pancreatitis" in d or "diverticulitis" in d:
        return "stomach"
    if "migraine" in d or "sinus" in d:
        return "head"
    if "tonsillitis" in d:
        return "throat"
    if "fever" in s or "fatigue" in s:
        return "whole body"
    return "other"

def make_weight_score(symptom_text: str) -> int:
    total = 0
    for token in symptom_text.split():
        if token == "difficulty":
            continue
        total += get_weight(token)
    if "breathing difficulty" in symptom_text:
        total += get_weight("breathing difficulty")
    return total if total > 0 else 2

def map_age_group(age: int) -> str:
    if age < 13:
        return "child"
    if age < 60:
        return "adult"
    return "elderly"

def normalize_bp(bp: str) -> str:
    s = str(bp).strip().lower()
    if s in ["low", "normal", "high"]:
        return s
    return "normal"

def normalize_chol(ch: str) -> str:
    s = str(ch).strip().lower()
    if s in ["normal", "high", "low"]:
        return s
    return "normal"

def yes_no_to_int(v: str) -> int:
    return 1 if str(v).strip().lower() == "yes" else 0

# -----------------------------
# Engineered triage features
# -----------------------------
def make_intensity(location: str, symptom_text: str, severity: str) -> int:
    s = symptom_text.lower()

    if "breathing difficulty" in s or location == "chest":
        return random.choices([2, 3], weights=[0.3, 0.7])[0]

    if location == "stomach":
        return random.choices([1, 2, 3], weights=[0.2, 0.6, 0.2])[0]

    if severity == "mild":
        return random.choices([1, 2], weights=[0.8, 0.2])[0]
    if severity == "moderate":
        return random.choices([1, 2, 3], weights=[0.2, 0.6, 0.2])[0]
    return random.choices([2, 3], weights=[0.4, 0.6])[0]

def make_duration(symptom_text: str, disease: str, severity: str) -> int:
    d = str(disease).lower()
    s = symptom_text.lower()

    if "cold" in d or "influenza" in d or "bronchitis" in d:
        return random.choice([2, 3])
    if "appendicitis" in d or "myocardial" in d or "stroke" in d:
        return random.choice([1, 2])
    if "fever" in s:
        return random.choice([1, 2, 3])

    if severity == "mild":
        return random.choice([1, 2])
    if severity == "moderate":
        return random.choice([2, 3])
    return random.choice([1, 2, 3])

def make_worsening(symptom_text: str, location: str, severity: str) -> int:
    s = symptom_text.lower()

    if "breathing difficulty" in s or location == "chest":
        return random.choices([2, 3], weights=[0.4, 0.6])[0]
    if severity == "mild":
        return random.choices([0, 1, 2], weights=[0.2, 0.6, 0.2])[0]
    if severity == "moderate":
        return random.choices([1, 2, 3], weights=[0.2, 0.6, 0.2])[0]
    return random.choices([2, 3], weights=[0.4, 0.6])[0]

def make_vomiting(location: str, disease: str) -> int:
    d = str(disease).lower()
    if location == "stomach" or any(k in d for k in ["gastro", "appendicitis", "pancreatitis", "cholera"]):
        return random.choices([0, 1, 2], weights=[0.3, 0.4, 0.3])[0]
    return random.choices([0, 1], weights=[0.9, 0.1])[0]

def make_diarrhoea(location: str, disease: str) -> int:
    d = str(disease).lower()
    if location == "stomach" or any(k in d for k in ["gastro", "cholera", "diverticulitis"]):
        return random.choices([0, 1, 2], weights=[0.3, 0.5, 0.2])[0]
    return random.choices([0, 1], weights=[0.9, 0.1])[0]

def make_eat_drink_status(location: str, intensity: int, vomiting_level: int, diarrhoea_level: int) -> int:
    if location == "stomach":
        if vomiting_level == 2 or diarrhoea_level == 2:
            return random.choice([1, 2])
        if intensity >= 2:
            return random.choice([0, 1])
    return random.choices([0, 1], weights=[0.85, 0.15])[0]

def make_fever_flag(fever_col: str, symptom_text: str) -> int:
    if str(fever_col).strip().lower() == "yes":
        return 2
    if "fever" in symptom_text.lower():
        return random.choice([1, 2])
    return 0

# -----------------------------
# NEW questions/features
# -----------------------------
def make_pain_score(intensity: int, severity: str, location: str) -> int:
    """
    Pain score is rated from 1 to 10.
    """
    if severity == "mild":
        return random.choices([1, 2, 3, 4], weights=[0.25, 0.35, 0.30, 0.10])[0]

    if severity == "moderate":
        return random.choices([4, 5, 6, 7], weights=[0.20, 0.30, 0.30, 0.20])[0]

    if location == "chest":
        return random.choices([7, 8, 9, 10], weights=[0.15, 0.30, 0.35, 0.20])[0]

    return random.choices([6, 7, 8, 9, 10], weights=[0.10, 0.20, 0.30, 0.25, 0.15])[0]

def make_medicine_taken(severity: str, duration_days_group: int, worsening: int) -> int:
    """
    0 = no, 1 = yes.
    """
    if severity == "mild":
        return random.choices([0, 1], weights=[0.75, 0.25])[0]

    if severity == "moderate":
        return random.choices([0, 1], weights=[0.45, 0.55])[0]

    if duration_days_group >= 2 or worsening >= 2:
        return random.choices([0, 1], weights=[0.30, 0.70])[0]

    return random.choices([0, 1], weights=[0.45, 0.55])[0]

def make_medicine_type(medicine_taken: int, severity: str) -> str:
    """
    General medicine category.
    Used only when medicine_taken = 1.
    """
    if medicine_taken == 0:
        return "none"

    if severity == "mild":
        return random.choices(
            ["painkiller", "fever_reducer", "traditional_medicine", "unknown"],
            weights=[0.35, 0.30, 0.20, 0.15]
        )[0]

    if severity == "moderate":
        return random.choices(
            ["painkiller", "fever_reducer", "antibiotic", "traditional_medicine", "unknown"],
            weights=[0.30, 0.25, 0.20, 0.15, 0.10]
        )[0]

    return random.choices(
        ["painkiller", "fever_reducer", "antibiotic", "traditional_medicine", "unknown"],
        weights=[0.25, 0.20, 0.25, 0.15, 0.15]
    )[0]

def make_additional_pain_areas(location: str, symptom_text: str, severity: str) -> int:
    """
    0 = no extra area
    1 = one extra area
    2 = two or more extra areas
    """
    s = symptom_text.lower()

    if severity == "severe":
        return random.choices([0, 1, 2], weights=[0.25, 0.35, 0.40])[0]

    if severity == "moderate":
        return random.choices([0, 1, 2], weights=[0.45, 0.40, 0.15])[0]

    if "fever" in s and "fatigue" in s:
        return random.choices([0, 1], weights=[0.70, 0.30])[0]

    return random.choices([0, 1], weights=[0.85, 0.15])[0]

# -----------------------------
# Build final dataset
# -----------------------------
df["symptom_text"] = df.apply(make_symptom_text, axis=1)
df["severity"] = df["Disease"].apply(map_severity)
df["location"] = df.apply(lambda row: infer_location(row["symptom_text"], row["Disease"]), axis=1)
df["weight_score"] = df["symptom_text"].apply(make_weight_score)

df["age_group"] = df["Age"].apply(map_age_group)
df["bp_level"] = df["Blood Pressure"].apply(normalize_bp)
df["cholesterol_level"] = df["Cholesterol Level"].apply(normalize_chol)

df["breathing_difficulty"] = df["Difficulty Breathing"].apply(yes_no_to_int)
df["cough_flag"] = df["Cough"].apply(yes_no_to_int)
df["severe_weakness"] = df["Fatigue"].apply(yes_no_to_int)
df["fever_flag"] = df.apply(lambda row: make_fever_flag(row["Fever"], row["symptom_text"]), axis=1)

df["chest_pain"] = df["location"].apply(lambda x: 1 if x == "chest" else 0)

df["intensity"] = df.apply(
    lambda row: make_intensity(row["location"], row["symptom_text"], row["severity"]), axis=1
)
df["duration_days_group"] = df.apply(
    lambda row: make_duration(row["symptom_text"], row["Disease"], row["severity"]), axis=1
)
df["worsening"] = df.apply(
    lambda row: make_worsening(row["symptom_text"], row["location"], row["severity"]), axis=1
)

df["vomiting_level"] = df.apply(
    lambda row: make_vomiting(row["location"], row["Disease"]), axis=1
)
df["diarrhoea_level"] = df.apply(
    lambda row: make_diarrhoea(row["location"], row["Disease"]), axis=1
)
df["eat_drink_status"] = df.apply(
    lambda row: make_eat_drink_status(
        row["location"],
        row["intensity"],
        row["vomiting_level"],
        row["diarrhoea_level"]
    ),
    axis=1
)

df["pain_score"] = df.apply(
    lambda row: make_pain_score(row["intensity"], row["severity"], row["location"]),
    axis=1
)

df["medicine_taken"] = df.apply(
    lambda row: make_medicine_taken(row["severity"], row["duration_days_group"], row["worsening"]),
    axis=1
)

df["medicine_type"] = df.apply(
    lambda row: make_medicine_type(row["medicine_taken"], row["severity"]),
    axis=1
)

df["additional_pain_areas"] = df.apply(
    lambda row: make_additional_pain_areas(row["location"], row["symptom_text"], row["severity"]),
    axis=1
)

final_cols = [
    "symptom_text",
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
    "Gender",
    "bp_level",
    "cholesterol_level",
    "weight_score",
    "pain_score",
    "medicine_taken",
    "medicine_type",
    "additional_pain_areas",
    "severity"
]

final_df = df[final_cols].rename(columns={"Gender": "gender"})

output_path = PROCESSED_DIR / "final_triage_dataset.csv"
final_df.to_csv(output_path, index=False)

print(f"Saved: {output_path}")
print(final_df.head())
print("\nSeverity distribution:")
print(final_df["severity"].value_counts())