import pytest
from fastapi.testclient import TestClient

from backend.app import app


@pytest.fixture(scope="session")
def client():
    return TestClient(app)


@pytest.fixture
def payload():
    """A complete /final_assessment body shaped like the Flutter client's request."""
    def build(**overrides):
        body = {
            "language": "english", "input_mode": "text", "symptom_text": "", "location": "",
            "selected_basic_symptoms": [], "problem_text": "", "duration_days_group": 2, "pain_score": 5,
            "medicine_taken": 0, "medicine_type": "none", "medicine_text": "", "additional_pain_areas": 0,
            "additional_pain_location": "", "additional_text": "", "model_type": "hybrid",
        }
        body.update(overrides)
        return body
    return build
