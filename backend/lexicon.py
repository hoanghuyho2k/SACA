"""Kriol/English lexicon loading and text matching.

All lookups are built once at import time. Phrase matching uses word
boundaries, so short aliases such as "hot" do not match inside unrelated
words like "shoot" or "photo".
"""

import json
import re
from functools import lru_cache
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data" / "processed"


def _load(name: str):
    with open(DATA_DIR / name, "r", encoding="utf-8") as f:
        return json.load(f)


KRIOL_DICT = _load("kriol_dictionary.json")
KRIOL_PHRASES = _load("kriol_phrases.json")
SYMPTOM_MAP = _load("symptom_map.json")
MEDICAL_CONCEPT_MAP = _load("medical_concept_map.json")
DURATION_WORSENING_MAP = _load("duration_worsening_map.json")
EMERGENCY_PHRASES = _load("emergency_phrases.json")
KRIOL_OUTPUT_MAP = _load("kriol_output_map.json")


def normalize_text(text: str) -> str:
    text = text.lower().strip()
    text = re.sub(r"[^a-z0-9\s']", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def normalize_phrase(text: str) -> str:
    return normalize_text(text.replace("_", " "))


@lru_cache(maxsize=None)
def _phrase_pattern(phrase: str) -> re.Pattern:
    return re.compile(r"(?<![a-z0-9'])" + re.escape(phrase) + r"(?![a-z0-9'])")


def contains_phrase(text: str, phrase: str) -> bool:
    """True when ``phrase`` occurs in normalized ``text`` as whole words."""
    phrase = normalize_phrase(phrase)
    return bool(phrase) and _phrase_pattern(phrase).search(text) is not None


def contains_any(text: str, phrases) -> bool:
    return any(contains_phrase(text, phrase) for phrase in phrases)


# word -> dictionary entry; the first entry listing a variant wins, as before.
_WORD_LOOKUP: dict[str, dict] = {}
for _entry in KRIOL_DICT:
    for _variant in [_entry["kriol"], *_entry.get("variants", [])]:
        _WORD_LOOKUP.setdefault(normalize_phrase(_variant), _entry)


def match_phrases(text: str) -> list[dict]:
    return [entry for entry in KRIOL_PHRASES if contains_phrase(text, entry["kriol_phrase"])]


def apply_phrase_translations(text: str, phrase_matches: list[dict]) -> str:
    translated = text
    for entry in sorted(phrase_matches, key=lambda e: len(e.get("kriol_phrase", "")), reverse=True):
        kriol = normalize_phrase(entry["kriol_phrase"])
        english = normalize_phrase(entry.get("english", kriol))
        translated = _phrase_pattern(kriol).sub(english, translated)
    return translated


def translate_words(text: str) -> tuple[str, list[dict]]:
    translated, matched = [], []
    for token in text.split():
        entry = _WORD_LOOKUP.get(token)
        if entry:
            translated.append(entry["english"][0])
            matched.append({"token": token, "english": entry["english"], "type": entry["type"]})
        else:
            translated.append(token)
    return " ".join(translated), matched


def translate_kriol(normalized: str) -> dict:
    """Phrase-level then word-level Kriol to English translation."""
    phrase_matches = match_phrases(normalized)
    phrase_translated = apply_phrase_translations(normalized, phrase_matches)
    translated, matched_words = translate_words(phrase_translated)
    phrase_symptoms = sorted({s for entry in phrase_matches for s in entry.get("symptoms", [])})
    return {
        "translated_text": translated,
        "matched_words": matched_words,
        "phrase_matches": phrase_matches,
        "phrase_symptoms": phrase_symptoms,
        # Original and translated text together, so both Kriol and English aliases match.
        "analysis_text": normalize_text(normalized + " " + translated),
    }


def _extract(text: str, concept_map: list[dict]) -> set[str]:
    return {
        entry["canonical_symptom"]
        for entry in concept_map
        if contains_any(text, entry.get("aliases", []))
    }


def extract_symptoms(text: str) -> list[str]:
    return sorted(_extract(text, MEDICAL_CONCEPT_MAP) | _extract(text, SYMPTOM_MAP))


def extract_duration_worsening_features(text: str) -> dict:
    return {
        entry["feature"]: entry["value"]
        for entry in DURATION_WORSENING_MAP
        if contains_phrase(text, entry["pattern"])
    }


def detect_emergency_phrases(text: str) -> list[dict]:
    """Match each emergency phrase in Kriol or its English equivalent."""
    return [
        entry for entry in EMERGENCY_PHRASES
        if contains_phrase(text, entry["phrase"]) or contains_phrase(text, entry.get("english", ""))
    ]


def translate_output_to_kriol(category: str, text: str) -> str:
    return KRIOL_OUTPUT_MAP.get(category, {}).get(text, text)
