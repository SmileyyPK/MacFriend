"""Przypomnienia, zdarzenia (bateria, piżamka, urodziny), własne ciekawostki i język."""

import datetime as dt

import pytest

from macfriend import i18n
from macfriend.appearance import ISKRA, SeasonalExtras
from macfriend.brain import PetBrain
from macfriend.funfacts import ENGLISH, POLISH, FunFacts, parse
from macfriend.reminders import ReminderClock
from macfriend.store import AppearanceStore, Settings
from macfriend.system import is_low_battery
from tests.test_brain import FakeMover


@pytest.fixture
def brain(qapp, tmp_path):
    settings = Settings(tmp_path)
    settings.set("nightStartHour", 0)
    settings.set("nightEndHour", 0)
    b = PetBrain(settings, AppearanceStore(tmp_path), reduce_motion=lambda: False, idle_seconds=lambda: 0,
                 battery=lambda: None)
    b.mover = FakeMover()
    b.mover.reminder_walk_target = lambda: 900.0
    b.start()
    yield b
    b.stop()


# ---------- przypomnienia ----------

def test_reminder_clock_counts_only_active_time():
    clock = ReminderClock(resets_after_away=False)
    for _ in range(12):
        clock.tick(5, user_idle=0)
    assert clock.active_seconds == 60 and clock.is_due(1) and not clock.is_due(2)
    clock.tick(5, user_idle=120)  # użytkownik odszedł – czas stoi
    assert clock.active_seconds == 60
    clock.tick(5, user_idle=600)  # woda nie zeruje się po przerwie
    assert clock.active_seconds == 60


def test_break_clock_resets_after_being_away():
    clock = ReminderClock(resets_after_away=True)
    clock.tick(300, user_idle=0)
    clock.tick(5, user_idle=301)
    assert clock.active_seconds == 0


def test_reminder_walks_to_cursor_and_speaks_on_arrival(brain):
    assert brain.remind("💧 Woda")
    assert brain.state == "walking" and brain.pending_reminder == "💧 Woda"
    assert ("walk", (900.0, brain.walk_speed * 1.8)) in brain.mover.calls
    brain.did_arrive()
    assert brain.bubble == "💧 Woda" and brain.state == "sitting" and brain.pending_reminder is None


def test_reminder_said_on_the_spot_when_cursor_is_close(brain):
    brain.mover.reminder_walk_target = lambda: brain.mover.foot[0] + 10
    assert brain.remind("Przerwa")
    assert brain.bubble == "Przerwa" and brain.pending_reminder is None


def test_no_reminder_while_held(brain):
    brain.drag_began()
    assert not brain.remind("Woda") and brain.bubble is None


def test_due_reminder_fires_from_idle_tick(brain):
    brain.settings.set("waterEveryMinutes", 15)
    brain._water.active_seconds = 15 * 60
    brain.idle_tick()
    assert brain.pending_reminder and "💧" in brain.pending_reminder
    assert brain._water.active_seconds == 0


def test_disabled_reminder_does_not_fire(brain):
    brain.settings.set("waterReminder", False)
    brain.settings.set("breakReminder", False)
    brain._water.active_seconds = brain._break.active_seconds = 10_000
    brain.idle_tick()
    assert brain.pending_reminder is None and brain.bubble is None


# ---------- zdarzenia ----------

def test_low_battery_thresholds():
    assert is_low_battery((15, True), was_low=False)
    assert not is_low_battery((22, True), was_low=False)
    assert is_low_battery((22, True), was_low=True)  # bez migania przy 20/21%
    assert not is_low_battery((10, False), was_low=True)  # ładowarka podłączona
    assert not is_low_battery(None, was_low=False)  # komputer bez baterii


def test_low_battery_makes_dragon_tired(brain):
    brain.battery = lambda: (12, True)
    brain._events_tick(0)
    assert brain.is_tired and "🔋" in brain.bubble and brain.sleepy_time
    brain.battery = lambda: (13, False)
    brain._last_battery_check = -1e9
    brain._events_tick(0)
    assert not brain.is_tired and "⚡" in brain.bubble


def test_pajamas_after_midnight_once_per_night(brain):
    night = dt.datetime(2026, 12, 11, 0, 5)
    brain._events_tick(0, now=night)
    assert brain.event_extras.nightcap and "Północ" in brain.bubble
    brain.bubble = None
    brain._events_tick(0, now=night + dt.timedelta(minutes=30))
    assert brain.bubble is None and brain.event_extras.nightcap
    brain._events_tick(0, now=dt.datetime(2026, 12, 11, 9, 0))
    assert not brain.event_extras.nightcap


def test_pajama_time_follows_night_mode(tmp_path):
    s = Settings(tmp_path)  # domyślnie noc 22–6
    assert s.is_pajama_time(dt.datetime(2026, 1, 1, 5, 59))
    assert not s.is_pajama_time(dt.datetime(2026, 1, 1, 6, 0))
    assert not s.is_pajama_time(dt.datetime(2026, 1, 1, 23, 0))


def test_birthday_party_hat_and_greeting_once(brain):
    brain.settings.set("birthdayMonth", 12)
    brain.settings.set("birthdayDay", 10)
    day = dt.datetime(2026, 12, 10, 14, 0)
    brain._events_tick(0, now=day)
    assert brain.event_extras.party_hat and brain.state == "celebrating" and "🎂" in brain.bubble
    assert brain.settings.last_birthday_greeting == 2026
    brain.bubble = None
    brain._events_tick(0, now=day)
    assert brain.bubble is None
    brain._events_tick(0, now=dt.datetime(2026, 12, 11, 14, 0))
    assert not brain.event_extras.party_hat


def test_leap_day_birthday(tmp_path):
    s = Settings(tmp_path)
    s.set("birthdayMonth", 2)
    s.set("birthdayDay", 29)
    assert s.is_birthday(dt.date(2027, 2, 28)) and not s.is_birthday(dt.date(2028, 2, 28))
    assert s.is_birthday(dt.date(2028, 2, 29))
    s.set("birthdayMonth", 0)
    assert not s.is_birthday(dt.date(2028, 2, 29))


def test_event_hats_render(qapp):
    from PySide6.QtGui import QImage, QPainter

    from macfriend.drawing import IdleMotion, Pose, draw_dragon

    def render(extras):
        img = QImage(100, 100, QImage.Format_ARGB32_Premultiplied)
        img.fill(0)
        qp = QPainter(img)
        draw_dragon(qp, ISKRA, Pose(), extras, IdleMotion(), False)
        qp.end()
        return img
    plain = render(SeasonalExtras())
    assert render(SeasonalExtras(nightcap=True)) != plain
    assert render(SeasonalExtras(party_hat=True, flower=True)) != plain
    assert SeasonalExtras(leaf=True).merged(SeasonalExtras(nightcap=True)) == SeasonalExtras(leaf=True, nightcap=True)


# ---------- ciekawostki i język ----------

def test_custom_fun_facts_file(tmp_path):
    facts = FunFacts(tmp_path)
    (tmp_path / "fun-facts.txt").write_text("# komentarz\n\nMój kot to Pixel.\n  Drugi fakt  \n", encoding="utf-8")
    assert facts.custom_facts() == ["Mój kot to Pixel.", "Drugi fakt"]
    assert {facts.next(only_custom=True) for _ in range(6)} == {"Mój kot to Pixel.", "Drugi fakt"}
    mixed = {facts.next() for _ in range(len(POLISH) + 2)}
    assert "Drugi fakt" in mixed and len(mixed) == len(POLISH) + 2


def test_only_custom_falls_back_to_built_in_when_file_is_empty(tmp_path):
    assert FunFacts(tmp_path).next(only_custom=True) in POLISH
    assert parse("#a\n\n#b") == []


def test_english_fun_facts_and_phrases(brain):
    brain.settings.set("language", "english")
    assert i18n.current() == "en"
    brain.tell_fun_fact()
    assert brain.bubble.startswith("💡 Did you know…\n") and brain.bubble.split("\n", 1)[1] in ENGLISH
    brain.petting_detected()
    assert brain.bubble == "Purrr…"


def test_reset_keeps_language_and_birthday(tmp_path):
    s = Settings(tmp_path)
    s.set("language", "english")
    s.set("birthdayMonth", 5)
    s.set("waterEveryMinutes", 120)
    s.reset_to_defaults()
    assert s.language == "english" and s.birthdayMonth == 5 and s.waterEveryMinutes == 60
    assert Settings(tmp_path).language == "english"
