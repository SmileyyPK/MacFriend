"""Przypomnienia (woda, przerwa od ekranu) i teksty reakcji na zdarzenia (odpowiednik Reminders.swift)."""

from __future__ import annotations

import random

from .i18n import tr

AWAY_THRESHOLD = 5 * 60  # tyle nieobecności to już przerwa
ACTIVE_THRESHOLD = 60  # dotknięcie myszy/klawiatury w ostatniej minucie = praca


class ReminderClock:
    """Licznik jednego przypomnienia. Liczy tylko czas, gdy użytkownik faktycznie pracuje;
    dłuższa nieobecność (≥ 5 min) to już przerwa, więc licznik przerwy się zeruje."""

    def __init__(self, resets_after_away: bool) -> None:
        self.resets_after_away = resets_after_away
        self.active_seconds = 0.0

    def tick(self, seconds: float, user_idle: float) -> None:
        if self.resets_after_away and user_idle >= AWAY_THRESHOLD:
            self.active_seconds = 0.0
        elif user_idle < ACTIVE_THRESHOLD:
            self.active_seconds += seconds

    def is_due(self, every_minutes: int) -> bool:
        return self.active_seconds >= max(1, every_minutes) * 60

    def reset(self) -> None:
        self.active_seconds = 0.0


def water() -> str:
    return random.choice([tr("💧 Pora na łyk wody!", "💧 Time for a sip of water!"),
                          tr("💧 Napijesz się wody?\nJa już wypiłem.", "💧 How about some water?\nI just had mine."),
                          tr("💧 Szklanka wody dobrze ci zrobi.", "💧 A glass of water will do you good.")])


def screen_break() -> str:
    return random.choice([
        tr("👀 Przerwa od ekranu!\nPopatrz w dal przez 20 sekund.", "👀 Screen break!\nLook into the distance for 20 seconds."),
        tr("🌿 Wstań na chwilę i się przeciągnij.", "🌿 Get up for a moment and stretch."),
        tr("👀 Daj oczom odpocząć.\nZamknij je na kilka sekund.", "👀 Give your eyes a rest.\nClose them for a few seconds.")])


def low_battery() -> str:
    return tr("🔋 Bateria mi siada…\nPodłączysz ładowarkę?", "🔋 My battery is running low…\nCould you plug in the charger?")


def charged() -> str:
    return tr("⚡ Dziękuję! Od razu lepiej.", "⚡ Thank you! Much better.")


def midnight() -> str:
    return tr("🌙 Północ! Zakładam piżamkę.", "🌙 Midnight! Time for my pyjamas.")


def late_night() -> str:
    return tr("🌙 Już po północy, mam piżamkę.\nTy też niedługo idź spać.",
              "🌙 It's past midnight, I'm in my pyjamas.\nYou should get some sleep soon, too.")


def birthday() -> str:
    return tr("🎂 Wszystkiego najlepszego!\nDziś Twoje urodziny!", "🎂 Happy birthday!\nToday is your day!")
