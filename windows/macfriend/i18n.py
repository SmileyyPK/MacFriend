"""Język interfejsu i dymków: angielski (domyślny) albo polski (odpowiednik Localization.swift).

Teksty są zapisane parami w kodzie: `tr("Zapisz", "Save")` – polski, potem angielski.
Języka systemu nie wykrywamy: bez zapisanego wyboru aplikacja mówi po angielsku.
"""

from __future__ import annotations

# Nazwa języka zawsze w nim samym, żeby każdy znalazł swój. Kolejność = kolejność w menu.
LANGUAGES = {"english": ("English", "English"), "polish": ("Polski", "Polski")}
DEFAULT_LANGUAGE = "english"

_current = "en"


def resolve(choice: object) -> str:
    """Kod języka dla zapisanego wyboru; brak, nieznany albo stary „automatic” → angielski."""
    return "pl" if choice == "polish" else "en"


def set_language(choice: object) -> None:
    global _current
    _current = resolve(choice)


def current() -> str:
    return _current


def tr(pl: str, en: str) -> str:
    return en if _current == "en" else pl


def language_title(choice: str) -> str:
    pl, en = LANGUAGES[choice]
    return tr(pl, en)
