## POST /final_assessment

Use when user clicks Submit on Q6.

Required request structure

```json
{
  "language": "kriol",
  "input_mode": "text",

  "symptom_text": "stomach pain",
  "location": "stomach",
  "selected_basic_symptoms": ["stomach pain"],

  "problem_text": "mi beli pein",
  "duration_days_group": 2,
  "pain_score": 6,

  "medicine_taken": 1,
  "medicine_type": "painkiller",
  "medicine_text": "panadol",

  "additional_pain_areas": 1,
  "additional_pain_location": "lower back",
  "additional_text": "mi fil wik",

  "model_type": "hybrid"
}
```

### Use default when empty

```json
{
  "symptom_text": "",
  "location": "",
  "selected_basic_symptoms": [],
  "medicine_taken": 0,
  "medicine_type": "none",
  "medicine_text": "",
  "additional_pain_areas": 0,
  "additional_pain_location": "",
  "additional_text": "",
  "model_type": "hybrid"
}
```

## Parameter values

### language

`english | kriol`

### input_mode

`text | voice | picture`

### duration_days_group

```json
1 = Today
2 = 2–3 days
3 = 1 week
4 = More than 1 week
```

### pain_score

`1-10`

### medicine_taken

```json
0 = No
1 = Yes
```

### medicine_type

Use "none" when medicine_taken = 0

```json
none
painkiller
fever_reducer
antibiotic
traditional_medicine
unknown
```

### additional_pain_areas

```json
0 = No
1 = Yes
```

### additional_pain_location

Use empty string when no extra pain

```json
""
"head"
"neck"
"chest"
"stomach"
"abdomen"
"upper back"
"lower back"
"left shoulder"
"right shoulder"
"left arm"
"right arm"
"left leg"
"right leg"
"left foot"
"right foot"
"hands"
"feet"
```

### model_type

Use "hybrid" for normal app use

`lr | rf | svm | hybrid`

## Backend Return paremeters

```json
{
  "severity": "moderate",
  "possible_symptoms": [
    {
      "symptom": "stomach pain",
      "confidence": 0.88,
      "sources": ["nlp_ml_weighted"]
    },
    {
      "symptom": "gastrointestinal illness",
      "confidence": 0.76,
      "sources": ["ml_symptom_pattern"]
    },
    {
      "symptom": "symptoms continuing after medicine",
      "confidence": 0.69,
      "sources": ["medicine_ml_weighted"]
    }
  ],
  "recommendation": "Visit a clinic or speak to a health worker soon.",
  "symptom_text": "mi beli pein lower back mi fil wik"
}
```
