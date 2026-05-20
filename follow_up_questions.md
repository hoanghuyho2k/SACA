
# Follow up list

```json
[
  {
    "feature": "intensity",
    "question": "How bad is it now?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "A little", "value": 1 },
      { "label": "Medium", "value": 2 },
      { "label": "Very bad", "value": 3 }
    ]
  },
  {
    "feature": "pain_score",
    "question": "How bad is the pain?",
    "type": "slider",
    "min": 1,
    "max": 10,
    "default": 5,
    "required": true
  },
  {
    "feature": "medicine_taken",
    "question": "Have you taken any medicine?",
    "type": "yes_no",
    "required": true,
    "options": [
      { "label": "Yes", "value": 1 },
      { "label": "No", "value": 0 }
    ]
  },
  {
    "feature": "additional_pain_areas",
    "question": "Does anything else hurt?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "No other area", "value": 0 },
      { "label": "One extra area", "value": 1 },
      { "label": "Two or more extra areas", "value": 2 }
    ]
  },
  {
    "feature": "duration_days_group",
    "question": "How long have you felt sick?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "Today", "value": 1 },
      { "label": "1–2 days", "value": 2 },
      { "label": "3–7 days", "value": 3 },
      { "label": "More than 1 week", "value": 4 }
    ]
  },
  {
    "feature": "worsening",
    "question": "Is it getting worse?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "Getting better", "value": 0 },
      { "label": "Same", "value": 1 },
      { "label": "A little worse", "value": 2 },
      { "label": "Much worse", "value": 3 }
    ]
  }
]
```

## Location-based extra questions

### Chest

```json
[
  { "feature": "breathing_difficulty", "question": "Is it hard to breathe?", "type": "yes_no", "required": true },
  { "feature": "chest_pain", "question": "Do you have chest pain?", "type": "yes_no", "required": true },
  { "feature": "cough_flag", "question": "Do you have cough?", "type": "yes_no", "required": true },
  { "feature": "severe_weakness", "question": "Do you feel very weak?", "type": "yes_no", "required": true }
]
```

### Stomach

```json
[
  {
    "feature": "vomiting_level",
    "question": "Have you been vomiting?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "No", "value": 0 },
      { "label": "A little", "value": 1 },
      { "label": "Many times", "value": 2 }
    ]
  },
  {
    "feature": "diarrhoea_level",
    "question": "Do you have diarrhoea?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "No", "value": 0 },
      { "label": "A little", "value": 1 },
      { "label": "Many times", "value": 2 }
    ]
  },
  {
    "feature": "eat_drink_status",
    "question": "Can you eat or drink?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "Yes, normally", "value": 0 },
      { "label": "A little only", "value": 1 },
      { "label": "No", "value": 2 }
    ]
  },
  {
    "feature": "fever_flag",
    "question": "Does your body feel hot?",
    "type": "single_choice",
    "required": true,
    "options": [
      { "label": "No", "value": 0 },
      { "label": "Not sure", "value": 1 },
      { "label": "Yes", "value": 2 }
    ]
  }
]
```

## Full Work Flow summary

```bash
Language page
   ↓
Input method page
   ↓
POST /start_assessment
   ↓
Backend NLP:
- translate Kriol/English
- detect symptoms
- infer location
- generate follow-up questions
   ↓
Frontend follow-up pages
- one question per page
- store answers
   ↓
POST /final_assessment
   ↓
Backend ML:
- build feature vector
- run selected model
- rank possible symptoms
- classify severity
   ↓
Final page:
- severity
- possible symptoms
- recommendation
```

## POST /final_assessment structure

NOTE: Static/default fields (age_group; gender; bp_level; cholesterol_level) were added to keep dataset consistent. KEEP IT AS DEFAULT

```json
{
  "symptom_text": "stomach pain",
  "location": "stomach",

  "intensity": 2,
  "pain_score": 6,
  "medicine_taken": 1,
  "additional_pain_areas": 1,

  "duration_days_group": 2,
  "worsening": 1,

  "breathing_difficulty": 0,
  "chest_pain": 0,
  "severe_weakness": 0,

  "fever_flag": 1,
  "cough_flag": 0,

  "vomiting_level": 1,
  "diarrhoea_level": 0,
  "eat_drink_status": 1,

  "age_group": "adult",
  "gender": "unknown",
  "bp_level": "normal",
  "cholesterol_level": "normal",

  "weight_score": 6,

  "model_type": "hybrid"
}
```
