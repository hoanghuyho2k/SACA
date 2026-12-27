import pytest


def test_health_reports_loaded_models(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok", "models_loaded": ["lr", "rf", "svm"]}


def test_final_assessment_response_contract(client, payload):
    body = client.post("/final_assessment", json=payload(problem_text="I have a headache", location="head")).json()
    for key in ("severity", "severity_code", "severity_probabilities", "recommendation",
                "possible_symptoms", "decision_type", "model_confidence", "safety_flags"):
        assert key in body
    assert 1 <= len(body["possible_symptoms"]) <= 3
    assert abs(sum(body["severity_probabilities"].values()) - 1) < 0.01


def test_kriol_emergency_end_to_end(client, payload):
    body = client.post("/final_assessment", json=payload(language="kriol", problem_text="mi no kyan briit")).json()
    assert body["severity_code"] == "severe"
    assert body["safety_flags"] == ["breathing difficulty"]
    assert body["severity"] != "severe"  # display label is translated to Kriol


def test_frontend_default_answers_are_accepted(client, payload):
    response = client.post("/final_assessment", json=payload(pain_score=0, duration_days_group=0))
    assert response.status_code == 200


@pytest.mark.parametrize("override", [
    {"model_type": "hybird"},        # a typo must not silently bypass the safety rules
    {"pain_score": -1},
    {"pain_score": 11},
    {"duration_days_group": 5},
    {"medicine_taken": 2},
    {"language": "french"},
    {"input_mode": "telepathy"},
    {"problem_text": "x" * 2001},
    {"selected_basic_symptoms": ["fever"] * 21},
])
def test_invalid_input_is_rejected(client, payload, override):
    assert client.post("/final_assessment", json=payload(**override)).status_code == 422


def test_enum_fields_are_case_insensitive(client, payload):
    response = client.post("/final_assessment", json=payload(language="Kriol", model_type=" HYBRID "))
    assert response.status_code == 200


def test_missing_required_field_is_rejected(client, payload):
    body = payload()
    del body["language"]
    assert client.post("/final_assessment", json=body).status_code == 422


def test_start_assessment_translates_and_flags_emergencies(client):
    body = client.post("/start_assessment", json={"input_mode": "text", "text": "mi no kyan briit"}).json()
    assert "breathing difficulty" in body["symptoms"]
    assert body["emergency_phrase_hits"][0]["emergency_label"] == "breathing difficulty"
    assert body["followup_questions"]


def test_unknown_asset_returns_404(client):
    assert client.get("/missing-file.js").status_code == 404
