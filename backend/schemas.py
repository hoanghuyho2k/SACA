"""Validated request bodies. Invalid input returns 422 instead of being silently coerced."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

MAX_TEXT = 2000  # per free-text answer; bounds per-request matching work
MAX_SHORT = 100

Language = Literal["english", "kriol"]
InputMode = Literal["text", "voice", "picture"]
ModelType = Literal["lr", "rf", "svm", "hybrid"]


def ShortText():
    return Field(default="", max_length=MAX_SHORT)


def LongText():
    return Field(default="", max_length=MAX_TEXT)


class _Base(BaseModel):
    # Allow the API's existing "model_type" field name (Pydantic reserves "model_").
    model_config = ConfigDict(protected_namespaces=())

    @field_validator("language", "input_mode", "model_type", mode="before", check_fields=False)
    @classmethod
    def _lowercase(cls, value):
        return value.strip().lower() if isinstance(value, str) else value

    @field_validator("selected_basic_symptoms", check_fields=False)
    @classmethod
    def _short_items(cls, items: list[str]) -> list[str]:
        if any(len(item) > MAX_SHORT for item in items):
            raise ValueError(f"each symptom must be at most {MAX_SHORT} characters")
        return items


class StartAssessmentInput(_Base):
    language: Language = "english"
    input_mode: InputMode
    text: str = LongText()
    location: str = ShortText()
    selected_basic_symptoms: list[str] = Field(default_factory=list, max_length=20)


class FinalAssessmentInput(_Base):
    language: Language
    input_mode: InputMode
    symptom_text: str = LongText()
    location: str = ShortText()
    selected_basic_symptoms: list[str] = Field(default_factory=list, max_length=20)
    problem_text: str = LongText()
    # 0 means "not answered"; the backend treats it as the lowest category.
    duration_days_group: int = Field(default=0, ge=0, le=4)
    pain_score: int = Field(default=0, ge=0, le=10)
    medicine_taken: int = Field(default=0, ge=0, le=1)
    medicine_type: str = Field(default="none", max_length=50)
    medicine_text: str = Field(default="", max_length=500)
    additional_pain_areas: int = Field(default=0, ge=0, le=1)
    additional_pain_location: str = ShortText()
    additional_text: str = LongText()
    model_type: ModelType = "hybrid"
