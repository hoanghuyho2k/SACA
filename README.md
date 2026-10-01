# SACA – Smart Adaptive Clinical Assistant

> **My role: Backend Developer**  
> My primary contribution is the Python/FastAPI assessment backend and its integration with the Flutter client. I worked on symptom-processing endpoints, assessment logic, model integration, emergency-rule handling, data preparation and debugging across the frontend/backend boundary.

## My Backend Contribution

- Developed and integrated FastAPI assessment endpoints including `/start_assessment` and `/final_assessment`.
- Implemented symptom and assessment data processing used by the triage workflow.
- Integrated rule-based emergency handling with machine-learning assessment approaches.
- Supported English/Kriol symptom mapping and structured assessment inputs.
- Debugged API validation/server errors, CORS and frontend/backend communication issues.
- Integrated backend responses with the Flutter assessment flow.


SACA (Smart Adaptive Clinical Assistant) is an AI-powered multilingual triage and symptom assessment system designed to support healthcare accessibility for remote Indigenous communities in Australia.

The project integrates:

- Machine Learning (ML)
- Natural Language Processing (NLP)
- Voice-to-Text (Speech Recognition)
- Flutter Frontend
- FastAPI Backend
- Kriol Language Support

SACA allows users to describe symptoms through:
- Text input
- Voice input
- Guided questionnaire flow

The system predicts:
- Severity level (Mild / Moderate / Severe)
- Ranked possible symptoms
- Healthcare recommendations

---

# Project Objectives

The project aims to:

- Improve early symptom identification
- Support healthcare triage in remote communities
- Provide multilingual healthcare assistance
- Integrate NLP with Machine Learning
- Support low-literacy and voice-based interaction
- Demonstrate AI-assisted healthcare screening

---

# Technologies Used

## Frontend
- Flutter
- Dart
- Riverpod
- Speech-to-Text
- Flutter Localization

## Backend
- Python
- FastAPI
- Pandas
- Scikit-learn
- Joblib
- Uvicorn

## Machine Learning
- Logistic Regression (LR)
- Random Forest (RF)
- Support Vector Machine (SVM)
- Hybrid ML + Rule-based System

---

# Project Structure

```text
SACA/
│
├── backend/
│   ├── app.py
│   ├── prepare_triage_dataset.py
│   ├── train_triage_models.py
│   ├── test_cases_evaluation.py
│   ├── trained_models/
│   ├── data/
│   │   ├── raw/
│   │   └── processed/
│   └── requirements.txt
│
├── frontend/
│   ├── lib/
│   ├── assets/
│   ├── android/
│   └── pubspec.yaml
│
└── README.md
```

---

# Key Features

## NLP Symptom Detection

The backend uses NLP and medical concept mapping to:
- Detect symptoms from free-text input
- Recognise Kriol and English symptom phrases
- Extract symptom patterns
- Identify emergency-related symptoms

Example:
```text
"I have fever and cough"
→ fever
→ cough
→ respiratory infection
```

Kriol Example:
```text
"Mi garram bodi hot en kof"
→ bodi hot (fever)
→ kof (cough)
```

---

## Voice Recognition

The frontend integrates speech-to-text functionality:
- Chrome voice recognition support
- Android support (requires Google Speech Services)
- Real-time voice transcription
- Automatic questionnaire population

---

## Hybrid ML Prediction System

The project uses a hybrid prediction architecture:

```text
Rule-based emergency detection
        ↓
Random Forest prediction
        ↓
SVM fallback for uncertain predictions
```

### Why Hybrid?
- Improves safety for emergency detection
- Handles uncertain predictions better
- Provides better moderate/severe classification balance

---

# Machine Learning Models

## Logistic Regression (LR)
- Fast and interpretable
- Strong overall baseline accuracy
- Good for linear decision boundaries

## Random Forest (RF)
- Handles complex symptom interactions
- Strong robustness
- Used as primary hybrid model

## Support Vector Machine (SVM)
- Effective for uncertain classifications
- Used as fallback model in hybrid system

---

# Severity Levels

The system predicts:

| Severity | Meaning |
|---|---|
| Mild | Low-risk symptoms |
| Moderate | Medical review recommended |
| Severe | Urgent medical attention required |

---

# Ranked Symptom Prediction

The backend returns:
- Top 3 ranked symptoms
- Confidence percentages
- Symptom source tracking

Example:
```json
[
  {
    "symptom": "fever",
    "confidence": 0.82
  },
  {
    "symptom": "cough",
    "confidence": 0.82
  },
  {
    "symptom": "respiratory infection",
    "confidence": 0.77
  }
]
```

---

# Kriol Language Support

The system supports:
- Kriol symptom detection
- Kriol UI translations
- Kriol recommendation output
- Kriol symptom ranking output

Example:
```text
English: fever
Kriol: bodi hot
```

---

# Backend API

## Start Backend

```bash
cd backend

python3 -m venv venv
source venv/bin/activate

pip install -r requirements.txt

uvicorn app:app --reload
```

Backend URL:
```text
http://localhost:8000
```

---

# Frontend Setup

## Install Flutter Packages

```bash
cd frontend

flutter pub get
```

## Run Frontend

### Chrome
```bash
flutter run -d chrome
```

### Android
```bash
flutter run
```

---

# API Endpoints

## 1. Start Assessment

```http
POST /start_assessment
```

Used for:
- Initial symptom extraction
- NLP preprocessing

---

## 2. Final Assessment

```http
POST /final_assessment
```

Returns:
- Severity prediction
- Ranked symptoms
- Recommendation
- ML confidence

---

# Example API Request

```json
{
  "language": "english",
  "input_mode": "text",
  "symptom_text": "fever cough",
  "location": "chest",
  "problem_text": "I have fever and cough",
  "duration_days_group": 2,
  "pain_score": 4,
  "medicine_taken": 0,
  "medicine_type": "none",
  "model_type": "hybrid"
}
```

---

# Example API Response

```json
{
  "severity": "mild",
  "severity_code": "mild",
  "possible_symptoms": [
    {
      "symptom": "fever",
      "confidence": 0.82
    },
    {
      "symptom": "cough",
      "confidence": 0.82
    },
    {
      "symptom": "respiratory infection",
      "confidence": 0.77
    }
  ],
  "recommendation": "Monitor symptoms, rest, and drink water."
}
```

---

# Dataset Processing

## prepare_triage_dataset.py

Responsible for:
- Cleaning datasets
- Feature engineering
- Severity label generation
- Combining medical datasets
- Preparing final ML dataset

Output:
```text
final_triage_dataset.csv
```

---

# Model Training

## train_triage_models.py

Responsible for:
- Training LR, RF, and SVM models
- Model evaluation
- Confusion matrix generation
- Accuracy comparison charts
- Hybrid system evaluation

Generated outputs:
- Trained `.joblib` models
- Metrics summary
- Confusion matrices
- Accuracy comparison graphs

---

# Model Evaluation

## test_cases_evaluation.py

Responsible for:
- Running realistic clinical test cases
- Evaluating ML predictions
- Comparing model performance
- Testing hybrid model behaviour

---

# Research & Ethical Considerations

This project was designed to support:
- Indigenous healthcare accessibility
- Remote healthcare assistance
- Low-literacy interaction
- Multilingual healthcare support

The system is intended as:
```text
Decision-support assistance only
```

It is NOT a replacement for professional medical diagnosis.

---

# Future Improvements

- More Indigenous language support
- Image-based symptom detection
- Wearable sensor integration
- Cloud deployment
- Real-world clinical dataset integration
- Advanced LLM-based NLP support

---

# Authors

Developed as part of Group 3 - COS70008:
```text
Adaptive Clinical Assistant for Remote Indigenous Communities
```

Swinburne University of Technology

---

# License

This project is for academic and research purposes.