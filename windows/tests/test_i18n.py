"""Język: angielski domyślnie, polski w Ustawieniach; każdy tekst ma obie wersje z tymi samymi wstawkami."""

import ast
import json
import re
import string
from pathlib import Path

import pytest

from macfriend import i18n, store
from macfriend.i18n import tr
from macfriend.store import Settings

ROOT = Path(__file__).resolve().parents[2]
PY_SOURCES = sorted((ROOT / "windows" / "macfriend").glob("*.py"))
SWIFT_SOURCES = sorted((ROOT / "Iskra").rglob("*.swift"))


@pytest.fixture
def real_defaults(monkeypatch):
    """Cofa polski z conftest: prawdziwe ustawienia domyślne."""
    monkeypatch.setitem(store.DEFAULTS, "language", i18n.DEFAULT_LANGUAGE)


def test_default_language_is_english(tmp_path, real_defaults):
    i18n.set_language("polish")
    s = Settings(tmp_path)
    assert s.language == "english" and i18n.current() == "en"
    assert tr("Ustawienia", "Settings") == "Settings"


@pytest.mark.parametrize("saved", [{}, {"language": "automatic"}, {"language": "klingon"}, {"language": 3}])
def test_missing_or_old_language_setting_means_english(tmp_path, real_defaults, saved):
    (tmp_path / "settings.json").write_text(json.dumps({"walkSpeed": 1.5, **saved}), encoding="utf-8")
    s = Settings(tmp_path)
    assert s.language == "english" and i18n.current() == "en" and s.walkSpeed == 1.5


def test_language_menu_offers_english_and_polish():
    assert list(i18n.LANGUAGES) == ["english", "polish"]
    assert [i18n.language_title(k) for k in i18n.LANGUAGES] == ["English", "Polski"]


def test_switching_to_polish_changes_texts_and_persists(tmp_path, real_defaults):
    s = Settings(tmp_path)
    assert tr("Ukryj smoczka", "Hide dragon") == "Hide dragon"
    s.set("language", "polish")
    assert i18n.current() == "pl" and tr("Ukryj smoczka", "Hide dragon") == "Ukryj smoczka"
    assert json.loads((tmp_path / "settings.json").read_text(encoding="utf-8"))["language"] == "polish"
    i18n.set_language("english")
    assert Settings(tmp_path).language == "polish" and i18n.current() == "pl"
    s.set("language", "english")
    assert Settings(tmp_path).language == "english" and i18n.current() == "en"


def test_settings_window_switches_language_live(qapp, tmp_path, real_defaults):
    from macfriend.app import MacFriendApp
    from tests.conftest import pump
    app = MacFriendApp(qapp, tmp_path, tray=False)
    try:
        app.show_settings()
        assert app.settings_window.windowTitle().startswith("Settings")
        app.settings_window._set_language("polish")
        pump(qapp, 0.05)
        assert app.settings_window.windowTitle().startswith("Ustawienia")
    finally:
        app.brain.stop()
        app.settings_window.close()


# --- Wszystkie pary tr(pl, en) w kodzie: obie wersje niepuste, te same wstawki ---

def _python_pairs():
    for path in PY_SOURCES:
        tree = ast.parse(path.read_text(encoding="utf-8"))
        for node in ast.walk(tree):
            name = getattr(node.func, "id", None) or getattr(node.func, "attr", None) if isinstance(node, ast.Call) else None
            if name == "tr" and path.name != "i18n.py" and not any(isinstance(a, ast.Starred) for a in node.args):
                yield f"{path.name}:{node.lineno}", node.args  # tr(*para) – tabele sprawdza test niżej


def _py_placeholders(node: ast.expr) -> list[str]:
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return sorted(f for _, f, _, _ in string.Formatter().parse(node.value) if f is not None)
    if isinstance(node, ast.JoinedStr):
        return sorted(ast.unparse(v.value) for v in node.values if isinstance(v, ast.FormattedValue))
    raise AssertionError(f"tr() expects string literals, got {ast.dump(node)}")


def _py_text(node: ast.expr) -> str:
    if isinstance(node, ast.Constant):
        return node.value
    return "".join(v.value if isinstance(v, ast.Constant) else "{}" for v in node.values)


def test_every_python_text_has_both_languages_with_same_placeholders():
    pairs = list(_python_pairs())
    assert len(pairs) > 100
    for where, args in pairs:
        assert len(args) == 2, where
        pl, en = args
        assert _py_text(pl).strip() and _py_text(en).strip(), where
        assert _py_placeholders(pl) == _py_placeholders(en), where


def test_every_python_pair_table_has_both_languages():
    from macfriend import appearance, settings_window
    tables = {"HORN_STYLES": appearance.HORN_STYLES, "TAIL_TIPS": appearance.TAIL_TIPS,
              "MONTHS": dict(enumerate(settings_window.MONTHS)), "SEASON_MODES": store.SEASON_MODES,
              "BUBBLE_FREQUENCIES": {k: v[0] for k, v in store.BUBBLE_FREQUENCIES.items()},
              "LANGUAGES": i18n.LANGUAGES}
    for name, table in tables.items():
        assert table, name
        for key, pair in table.items():
            assert len(pair) == 2 and all(isinstance(x, str) and x.strip() for x in pair), (name, key)


def _swift_literal(src: str, i: int) -> tuple[str, list[str], int]:
    """Czyta literał Swift od cudzysłowu `i`; zwraca tekst, wstawki \\(…) i indeks za literałem."""
    assert src[i] == '"'
    i += 1
    text, parts = [], []
    while src[i] != '"':
        if src[i] == "\\" and src[i + 1] == "(":
            depth, j = 1, i + 2
            while depth:
                if src[j] == '"':  # literał wewnątrz wstawki
                    _, _, j = _swift_literal(src, j)
                    continue
                depth += {"(": 1, ")": -1}.get(src[j], 0)
                j += 1
            parts.append(re.sub(r"\s+", "", src[i + 2:j - 1]))
            text.append("{}")
            i = j
        elif src[i] == "\\":
            text.append(src[i:i + 2])
            i += 2
        else:
            text.append(src[i])
            i += 1
    return "".join(text), sorted(parts), i + 1


def _swift_pairs():
    for path in SWIFT_SOURCES:
        src = path.read_text(encoding="utf-8")
        for m in re.finditer(r"(?<![\w.])tr\(\s*", src):
            if src[m.end()] != '"':
                continue  # definicja funkcji: tr(_ pl: String, …)
            pl, pl_parts, i = _swift_literal(src, m.end())
            comma = re.match(r"\s*,\s*", src[i:])
            assert comma, f"{path.name}: tr() with one argument"
            en, en_parts, i = _swift_literal(src, i + comma.end())
            assert re.match(r"\s*\)", src[i:]), f"{path.name}: tr() with more than two arguments"
            yield f"{path.name}:{src.count(chr(10), 0, m.start()) + 1}", (pl, pl_parts), (en, en_parts)


def test_every_swift_text_has_both_languages_with_same_placeholders():
    pairs = list(_swift_pairs())
    assert len(pairs) > 100
    for where, (pl, pl_parts), (en, en_parts) in pairs:
        assert pl.strip() and en.strip(), where
        assert pl_parts == en_parts, where


def test_swift_has_no_system_language_detection():
    src = (ROOT / "Iskra" / "Support" / "Localization.swift").read_text(encoding="utf-8")
    assert "preferredLanguages" not in src and "case english, polish" in src
    assert "static var current: Lang = .en" in src
