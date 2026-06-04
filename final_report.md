1. Introduction
Healthcare access remains a significant challenge for many remote Indigenous communities throughout Australia. Residents living in geographically isolated regions often experience barriers including limited access to healthcare facilities, shortages of medical professionals, transportation difficulties, and communication challenges arising from language differences. These barriers can contribute to delayed diagnosis, reduced access to preventative healthcare, and poorer overall health outcomes.
The Northern Territory community of Jilkminggan was selected as the focus of this project due to its unique linguistic and healthcare context. Many residents primarily communicate using Australian Kriol, a distinct language that differs considerably from Standard Australian English in vocabulary, grammar, and sentence structure. Most digital healthcare technologies are designed for English-speaking users and therefore provide limited support for Kriol speakers.
To address this problem, the Smart Adaptive Clinical Assistant (SACA) was developed as an AI-powered healthcare triage support system. The purpose of SACA is to provide an accessible platform through which users can describe symptoms using text, voice, or guided questionnaire interactions. The system then uses Natural Language Processing (NLP) and Machine Learning (ML) techniques to identify symptoms, assess severity levels, and provide healthcare recommendations.
Unlike traditional symptom checker applications that rely exclusively on English text input, SACA supports both English and Kriol interactions while also incorporating speech recognition to improve accessibility for users with limited literacy skills. The project therefore combines technological innovation with culturally responsive design principles to improve healthcare accessibility for underserved populations.
 
2. Project Background and Motivation
Remote Indigenous communities face significantly higher healthcare accessibility challenges compared to urban populations. According to the Australian Institute of Health and Welfare, remote communities often experience reduced availability of healthcare practitioners, longer travel distances to medical facilities, and higher rates of chronic disease.
Communication barriers further compound these issues. In communities such as Jilkminggan, Kriol is frequently used as the primary language of communication. Healthcare information is often delivered in English, creating difficulties for community members when describing symptoms or understanding healthcare advice.
The project team identified several key challenges:
Language Barriers
Many existing healthcare applications assume English fluency and literacy. Users who primarily communicate in Kriol may struggle to accurately describe symptoms using English terminology.
Limited Healthcare Access
Remote communities may have limited access to doctors and healthcare professionals, particularly outside normal operating hours.
Low Literacy Considerations
Some users may feel more comfortable speaking rather than typing symptoms. Existing healthcare systems rarely provide adequate support for multilingual voice-based interactions.
Lack of Indigenous-Focused Healthcare Technology
Few healthcare triage systems have been specifically designed with Indigenous Australian communities in mind.
These challenges motivated the development of a healthcare support system capable of:
•	Supporting multilingual interactions. 
•	Accepting both voice and text inputs. 
•	Identifying symptoms automatically. 
•	Providing preliminary severity assessments. 
•	Generating culturally appropriate healthcare recommendations. 
 
3. Problem Statement
Current healthcare triage systems generally rely on English-language text interfaces and are not optimised for remote Indigenous communities. As a result, users may encounter difficulties when attempting to communicate symptoms accurately, particularly when English is not their first language.
The problem addressed by this project is:
How can a multilingual AI-powered triage system assist users in remote Indigenous communities by identifying symptoms, classifying severity levels, and providing healthcare recommendations through accessible text and voice interactions?
The solution must satisfy the following requirements:
1.	Support English and Kriol language inputs. 
2.	Support voice and text interactions. 
3.	Perform automatic symptom identification using NLP. 
4.	Predict severity levels using machine learning. 
5.	Generate healthcare recommendations. 
6.	Operate using low-cost hardware and common mobile devices. 
7.	Provide an intuitive user interface suitable for diverse literacy levels. 
 
4. Design Concepts
Several alternative approaches were considered during system design.
Concept 1: Questionnaire-Only Triage System
The first concept involved a traditional symptom questionnaire in which users would answer a predefined sequence of questions.
Advantages:
•	Simple implementation. 
•	Structured data collection. 
•	High reliability. 
Disadvantages:
•	Poor flexibility. 
•	Limited support for spontaneous symptom descriptions. 
•	Increased burden on users. 
Concept 2: Voice-Based Symptom Reporting
The second concept focused primarily on voice interactions.
Advantages:
•	Better accessibility. 
•	Reduced literacy requirements. 
•	More natural communication. 
Disadvantages:
•	Increased technical complexity. 
•	Speech recognition accuracy concerns. 
Concept 3: Hybrid Multimodal System (Selected Design)
The final concept combined questionnaire responses, text input, and voice input into a unified workflow.
This design was selected because it maximised accessibility while maintaining sufficient structure for machine learning classification.
 
5. Final System Architecture
The final architecture consists of four major layers.
Frontend Layer
Developed using Flutter.
Responsibilities:
•	User interaction. 
•	Voice recording. 
•	Questionnaire management. 
•	Results display. 
•	Localisation. 
NLP Processing Layer
Implemented in FastAPI backend.
Responsibilities:
•	Text cleaning. 
•	Kriol translation. 
•	Symptom extraction. 
•	Medical concept mapping. 
Machine Learning Layer
Responsibilities:
•	Feature processing. 
•	Severity prediction. 
•	Confidence estimation. 
Recommendation Layer
Responsibilities:
•	Recommendation generation. 
•	Severity explanation. 
•	Symptom ranking. 
Include a system architecture diagram here.
 
6. Dataset Preparation and Feature Engineering
One of the most important components of the project was the creation of a healthcare triage dataset suitable for machine learning classification.
The project utilised publicly available healthcare datasets obtained from Kaggle. These datasets contained symptom information, patient characteristics, and severity-related indicators.
The raw data underwent extensive preprocessing using the prepare_triage_dataset.py pipeline.
Data Cleaning
The following preprocessing steps were performed:
•	Missing value handling. 
•	Duplicate removal. 
•	Standardisation of symptom labels. 
•	Normalisation of categorical values. 
Feature Engineering
Twenty-five engineered features were generated.
Examples include:
Feature	Purpose
pain_score	Pain intensity
duration_days_group	Symptom duration
breathing_difficulty	Respiratory risk
fever_flag	Fever severity
cough_flag	Respiratory symptoms
vomiting_level	Gastrointestinal severity
diarrhoea_level	Gastrointestinal severity
emergency_signal	Emergency indicator
respiratory_signal	Respiratory pattern score

Feature engineering improved model performance by transforming raw symptom information into clinically meaningful indicators.
7. Natural Language Processing Design
The NLP subsystem performs symptom identification from both text and speech inputs.
Text Processing Pipeline
1.	User input received. 
2.	Text converted to lowercase. 
3.	Stop-word removal. 
4.	Symptom keyword matching. 
5.	Medical concept mapping. 
Kriol Language Processing
Custom dictionaries were developed to support Kriol symptom recognition.
Example mappings:
Kriol	English
bodi hot	fever
kof	cough
no gud win	breathing difficulty
sik longa chest	chest pain

These mappings allow Kriol symptom descriptions to be converted into standard medical concepts before classification.
Symptom Ranking
The system uses build_ranked_possible_symptoms() to combine:
•	Direct NLP symptom detection. 
•	Medical concept mapping. 
•	Feature-based symptom inference. 
The top-ranked symptoms are returned with confidence scores.
8. Machine Learning Design
Three machine learning algorithms were implemented and compared.
Logistic Regression
Achieved approximately 88.6% accuracy.
Reasons for selection:
•	Fast training. 
•	Highly interpretable. 
•	Strong baseline model. 
Random Forest
Achieved approximately 87.1% accuracy.
Reasons for selection:
•	Handles nonlinear relationships. 
•	Robust against noisy healthcare data. 
•	Provides probability estimates. 
Support Vector Machine
Achieved approximately 85.7% accuracy.
Reasons for selection:
•	Strong classification boundaries. 
•	Effective fallback model. 
Hybrid Model
The final implementation combines:
Rule-Based Emergency Detection
↓
Random Forest
↓
SVM Fallback
↓
Safety Override
This design prioritises patient safety by ensuring that critical symptoms trigger immediate severe classifications regardless of machine learning uncertainty.
 
9. System Integration
The frontend and backend communicate using REST APIs.
Start Assessment
POST /start_assessment
Used to perform early symptom extraction.
Final Assessment
POST /final_assessment
Used to:
•	Generate features. 
•	Run ML prediction. 
•	Return severity classification. 
•	Return ranked symptoms. 
•	Return recommendation. 
The frontend processes the JSON response and updates the results screen dynamically.
 
10. Testing and Evaluation
The system underwent extensive testing using:
Unit Testing
•	NLP functions. 
•	Symptom extraction. 
•	Feature generation. 
API Testing
Performed using curl requests.
Machine Learning Testing
Performance evaluated using:
•	Accuracy 
•	Precision 
•	Recall 
•	F1-score 
•	Confusion matrices 
User Interface Testing
Tested on:
•	Android devices 
•	Chrome browser 
•	Windows desktop 
Voice Recognition Testing
Evaluated using:
•	English speech input. 
•	Kriol speech input. 
•	Numeric pain score recognition. 
 
11. Design Benefits
(Expand significantly on accessibility, multilingual support, low-literacy design, scalability, maintainability, healthcare impact.)
 
12. Limitations
(Expand with dataset limitations, speech recognition issues, Kriol resource scarcity, lack of clinical validation.)
 
13. Conclusion
(Tie back to objectives and outcomes with specific achievements.)
 
14. Future Recommendations
Include:
•	Whisper-based speech recognition. 
•	Transformer NLP models. 
•	Larger clinical datasets. 
•	Indigenous language expansion. 
•	Cloud deployment. 
•	Clinical pilot testing.

