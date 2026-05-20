
# 🩺 Adaptive Clinical Assistant (SACA)

AI-Powered Medical Triage System for Remote Indigenous Communities

## 📌 Project Overview

The Adaptive Clinical Assistant (SACA) is an intelligent healthcare support system designed to assist remote Indigenous communities in Australia with early medical triage.

The system leverages Natural Language Processing (NLP) and Machine Learning (ML) to analyse patient-reported symptoms (via text or voice) and classify the severity of health conditions into:

🟢 Mild
🟡 Moderate
🔴 Severe

The solution aims to improve accessibility, early diagnosis, and healthcare decision-making in remote areas with limited medical resources.

## 🎯 Objectives

Develop an AI-powered triage system for remote healthcare support
Enable multilingual voice and text input, including Indigenous languages (e.g., Kriol)
Apply machine learning algorithms for symptom identification and severity classification
Build cross-platform applications for:
💻 Windows
📱 Android
Provide real-time, user-friendly health assessment

## 🧠 Key Features

🗣️ Multilingual voice input (NLP-based)
🔍 Symptom extraction and analysis
🤖 AI-based triage classification (Mild / Moderate / Severe)
📊 Multiple ML model comparison (3 algorithm combinations)
⚡ Real-time assessment and feedback
🧩 Simple UI for low-literacy users
🌐 Designed for remote and low-resource environments

## 🏗️ System Architecture

```bash
User Input (Voice/Text)
        ↓
Natural Language Processing (NLP)
        ↓
Symptom Extraction & Mapping
        ↓
Machine Learning Models
        ↓
Severity Classification
        ↓
User Feedback / Recommendation
```

## 🤖 Machine Learning Approach

The system implements three combinations of algorithms to compare performance:

🔹 Model Set 1
`TF-IDF + Logistic Regression`
🔹 Model Set 2
`Word Embeddings + Random Forest`
🔹 Model Set 3
`NLP + Deep Learning (LSTM / Neural Network)`

Each model is evaluated using:

Accuracy
Precision
Recall
F1-score

## 🗂️ Project Structure

```bash
saca-triage-system/
│
├── backend/          # FastAPI backend + ML model
├── app/         # Android / Flutter / Web app
├── models/           # Trained ML models (.pkl)
├── data/             # Datasets (or links)
├── docs/             # Reports & documentation
├── README.md
└── requirements.txt
```

## ⚙️ Technologies Used

### Backend

Python
FastAPI
Scikit-learn
Pandas
Joblib

### Frontend

Flutter / Android / Window

### AI & NLP

Natural Language Processing (NLP)
Machine Learning (ML)

### Tools

Git & GitHub
Docker (optional)

## 📊 Dataset

The system is trained using publicly available datasets, including:

Disease-Symptom datasets (Kaggle)
Patient profile datasets
Custom symptom mapping datasets

## 🚀 Getting Started

### Clone the repository

```bash
git clone https://github.com/hoanghuyho2k/saca-project.git
cd saca-project
```

### Setup Backend

```bash
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

### Run the server:

```bash
uvicorn app:app --reload
```

Open API docs:
`http://127.0.0.1:8000/docs`

### Run Frontend

```bash
cd frontend
flutter pub get
flutter run
```

## 👥 Team Members

Gaurav Sharma (Frontend Developer & NLP)
Courtenay Price (Frontend Developer & Researcher)
Zhihui Guo (NLP & Frontend Design)
Huy Ho (Backend Developer)

## 📌 Use Case

A user in a remote Indigenous community can:

1. Speak or type symptoms
2. System processes input using NLP
3. ML model predicts severity
4. User receives guidance:
- Stay home
- Visit clinic
- Emergency attention

## ⚠️ Limitations

Not a replacement for professional medical diagnosis
Accuracy depends on dataset quality
Limited support for some Indigenous languages

## 🔮 Future Improvements

Integration with wearable health devices
More Indigenous language support
Offline functionality
Cloud-based deployment
Real-time doctor connection

## 📄 License

This project is developed for academic purposes at Swinburne University.

## 🙌 Acknowledgements

Swinburne University
IoT Training Academy
Public datasets from Kaggle
