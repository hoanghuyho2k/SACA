import pytest

from backend.lexicon import (
    contains_phrase, detect_emergency_phrases, extract_symptoms, normalize_text, translate_kriol,
)


@pytest.mark.parametrize("text, phrase, expected", [
    ("i feel hot", "hot", True),
    ("photo shoot", "hot", False),          # substring inside another word
    ("shot in the arm", "hot", False),
    ("pain in chest", "pain in chest", True),
    ("i can't breathe", "can't breathe", True),
    ("anything", "", False),
])
def test_contains_phrase_matches_whole_words_only(text, phrase, expected):
    assert contains_phrase(normalize_text(text), phrase) is expected


def test_normalize_text_lowercases_and_strips_punctuation():
    assert normalize_text("  My CHEST hurts!!  ") == "my chest hurts"


def test_kriol_phrase_translation_and_symptoms():
    result = translate_kriol(normalize_text("mi beli pein"))
    assert "stomach pain" in result["phrase_symptoms"]
    assert "stomach" in result["analysis_text"]
    assert "mi beli pein" in result["analysis_text"]  # original kept for Kriol alias matching


def test_symptom_extraction_handles_kriol_and_english():
    assert "fever" in extract_symptoms(normalize_text("bodi hot"))
    assert "fever" not in extract_symptoms(normalize_text("photo shoot"))


@pytest.mark.parametrize("text, label", [
    ("mi no kyan briit", "breathing difficulty"),
    ("I cannot breathe", "breathing difficulty"),   # English equivalent of the Kriol phrase
    ("mi blid plenti", "heavy bleeding"),
    ("mi seiza", "seizure"),
])
def test_emergency_phrases_detected_in_kriol_and_english(text, label):
    labels = {hit["emergency_label"] for hit in detect_emergency_phrases(normalize_text(text))}
    assert label in labels


def test_no_emergency_for_ordinary_text():
    assert detect_emergency_phrases(normalize_text("i have a sore knee")) == []
