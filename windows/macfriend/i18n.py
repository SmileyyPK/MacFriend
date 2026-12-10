"""Język interfejsu i dymków: polski albo angielski (odpowiednik Localization.swift).

Teksty są zapisane parami w kodzie: `tr("Zapisz", "Save")`.
"""

from __future__ import annotations

import locale
import os
import sys

LANGUAGES = {"automatic": ("Jak w systemie", "Same as system"), "polish": ("Polski", "Polski"),
             "english": ("English", "English")}

_current = "pl"


def system_language() -> str:
    """Polski, gdy system albo region jest polski; w pozostałych przypadkach angielski."""
    if sys.platform == "win32":
        import ctypes
        k = ctypes.windll.kernel32
        lang_ids = (k.GetUserDefaultUILanguage(), k.GetUserDefaultLangID())
        return "pl" if any(lid & 0x3FF == 0x15 for lid in lang_ids) else "en"  # 0x15 = LANG_POLISH
    names = [os.environ.get(v, "") for v in ("LC_ALL", "LC_MESSAGES", "LANG")]
    names.append(locale.getlocale()[0] or "")
    return "pl" if any(n.lower().startswith("pl") for n in names) else "en"


def resolve(choice: str) -> str:
    return {"polish": "pl", "english": "en"}.get(choice) or system_language()


def set_language(choice: str) -> None:
    global _current
    _current = resolve(choice)


def current() -> str:
    return _current


def tr(pl: str, en: str) -> str:
    return en if _current == "en" else pl


def language_title(choice: str) -> str:
    pl, en = LANGUAGES[choice]
    return tr(pl, en)
