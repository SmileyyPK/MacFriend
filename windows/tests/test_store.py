import datetime as dt
import json

from macfriend.appearance import BUILT_IN_PRESETS, ISKRA
from macfriend.funfacts import ENGLISH, POLISH, FunFacts, reading_time
from macfriend.store import AppearanceStore, Settings


def test_settings_defaults_validation_and_persistence(tmp_path):
    s = Settings(tmp_path)
    assert s.walkSpeed == 1.0 and s.sleepAfterMinutes == 5 and not s.windowSitting
    s.set("walkSpeed", 1.7)
    s.set("seasonMode", "summer")
    s.set("sleepAfterMinutes", 12.4)
    again = Settings(tmp_path)
    assert again.walkSpeed == 1.7 and again.seasonMode == "summer" and again.sleepAfterMinutes == 12
    (tmp_path / "settings.json").write_text(json.dumps({"walkSpeed": 99, "seasonMode": "lato", "windowSitting": 1}))
    broken = Settings(tmp_path)
    assert broken.walkSpeed == 1.0 and broken.seasonMode == "automatic" and broken.windowSitting is False
    calls = []
    broken.on_change(lambda: calls.append(1))
    broken.reset_to_defaults()
    assert calls == [1]


def test_night_and_evening_key(tmp_path):
    s = Settings(tmp_path)
    at = lambda h: dt.datetime(2026, 12, 10, h, 0)  # noqa: E731
    assert s.is_night(at(23)) and s.is_night(at(3)) and not s.is_night(at(12))
    assert s.evening_key(at(23)) == "2026-12-10" and s.evening_key(at(2)) == "2026-12-9"
    s.set("nightStartHour", 1)
    s.set("nightEndHour", 5)
    assert s.is_night(at(3)) and not s.is_night(at(23))
    s.set("nightEndHour", 1)
    assert not s.is_night(at(1))  # od = do -> tryb nocny wyłączony


def test_seasons(tmp_path):
    s = Settings(tmp_path)
    assert s.seasonal_extras(dt.date(2026, 1, 5)).winter_outfit
    assert s.seasonal_extras(dt.date(2026, 4, 5)).flower
    assert s.seasonal_extras(dt.date(2026, 7, 5)).sunglasses
    assert s.seasonal_extras(dt.date(2026, 10, 5)).leaf
    s.set("seasonalWinter", False)
    assert not s.seasonal_extras(dt.date(2026, 1, 5)).winter_outfit
    s.set("seasonMode", "summer")
    assert s.seasonal_extras(dt.date(2026, 1, 5)).sunglasses


def test_appearance_store(tmp_path):
    store = AppearanceStore(tmp_path)
    assert store.current == ISKRA
    store.save(BUILT_IN_PRESETS[2])
    store.add_preset(BUILT_IN_PRESETS[1], "  Moja mięta  ")
    store.add_preset(BUILT_IN_PRESETS[3], "")
    again = AppearanceStore(tmp_path)
    assert again.current == BUILT_IN_PRESETS[2]
    assert [p.title for p in again.custom_presets] == ["Moja mięta", "Popiołek"]
    again.delete_preset(again.custom_presets[0].id)
    assert [p.title for p in AppearanceStore(tmp_path).custom_presets] == ["Popiołek"]


def test_export_import(tmp_path):
    path = tmp_path / "smok.json"
    AppearanceStore.export(BUILT_IN_PRESETS[3], path)
    assert AppearanceStore.import_appearance(path) == BUILT_IN_PRESETS[3]
    (tmp_path / "zly.json").write_text("[1, 2]")
    try:
        AppearanceStore.import_appearance(tmp_path / "zly.json")
        raise AssertionError("powinien być błąd")
    except ValueError:
        pass


def test_fun_facts_do_not_repeat(tmp_path):
    facts = FunFacts(tmp_path)
    first_round = [facts.next() for _ in POLISH]
    assert len(set(first_round)) == len(POLISH) == len(ENGLISH) == 92
    assert reading_time("krótko") == 6 and reading_time("x" * 1000) == 14
