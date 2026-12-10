"""Okno Ustawień – ciemne, w stylu strony smileyy. (odpowiednik SettingsView.swift)."""

from __future__ import annotations

import datetime as dt
from typing import TYPE_CHECKING

from PySide6.QtCore import QEvent, Qt, QTimer
from PySide6.QtGui import QKeySequence, QShortcut
from PySide6.QtWidgets import QFrame, QHBoxLayout, QScrollArea, QVBoxLayout, QWidget

from . import __version__, i18n, system, theme
from .i18n import tr
from .store import BUBBLE_FREQUENCIES, SEASON_MODES, title
from .theme import DIM, ERROR_TEXT, Section, Segments

if TYPE_CHECKING:
    from .app import MacFriendApp


class SettingsWindow(QWidget):
    def __init__(self, app: "MacFriendApp") -> None:
        super().__init__()
        self.app = app
        self.setWindowIcon(theme.app_icon())
        self.setFixedWidth(520)
        self.resize(520, 720)
        QShortcut(QKeySequence(Qt.Key_Escape), self, activated=self.close)

        root = QVBoxLayout(self)
        root.setContentsMargins(0, 0, 0, 0)
        root.setSpacing(0)
        self.scroll = QScrollArea()
        self.scroll.setWidgetResizable(True)
        self.scroll.setFrameShape(QFrame.NoFrame)
        root.addWidget(self.scroll, 1)
        bar, lay = theme.footer_bar()
        lay.addWidget(theme.dot())
        self.footer_saved = theme.mono_label("", DIM)
        lay.addWidget(self.footer_saved)
        lay.addStretch(1)
        self.footer_keys = theme.mono_label("", DIM)
        lay.addWidget(self.footer_keys)
        root.addWidget(bar)
        self.build()

    def build(self) -> None:
        """Buduje całą stronę od nowa (także po zmianie języka)."""
        s = self.app.settings
        self.setWindowTitle(tr("Ustawienia – MacFriend", "Settings – MacFriend"))
        self.footer_saved.setText(tr("Zmiany zapisują się od razu", "Changes are saved right away"))
        self.footer_keys.setText(tr("Esc zamknij", "Esc close"))
        position = self.scroll.verticalScrollBar().value()
        page = QWidget()
        col = QVBoxLayout(page)
        col.setContentsMargins(28, 14, 28, 32)
        col.setSpacing(30)
        col.addWidget(theme.brand_bar("MacFriend", f"v{__version__} · Windows"))
        col.addWidget(theme.page_title(tr("Ustawienia", "Settings"),
                                       tr("Jak smoczek się rusza, kiedy śpi, o czym przypomina i co mówi w dymkach.",
                                          "How the dragon moves, when it sleeps, what it reminds you of and what it says.")))

        sec = Section("01", tr("Ruch", "Movement"))
        for label, key, low, high in [(tr("Szybkość chodzenia", "Walking speed"), "walkSpeed", 0.5, 2.0),
                                      (tr("Jak często się przemieszcza", "How often it moves"), "activity", 0.3, 2.0),
                                      (tr("Rozmiar smoczka", "Dragon size"), "petScale", 0.5, 2.0)]:
            widget, _ = theme.percent_row(label, getattr(s, key), low, high, lambda v, k=key: s.set(k, v))
            sec.add(widget)
        col.addWidget(sec)

        sec = Section("02", tr("Sen i noc", "Sleep and night"))
        sec.add_row(tr("Zasypia po bezczynności", "Falls asleep when idle"),
                    theme.stepper(s.sleepAfterMinutes, 1, 120, "min", lambda v: s.set("sleepAfterMinutes", v)))
        hours = [(h, f"{h:02d}:00") for h in range(24)]
        sec.add_row(tr("Tryb nocny", "Night mode"), self._inline(
            theme.mono_label(tr("od", "from"), DIM),
            theme.menu_field(hours, s.nightStartHour, lambda v: s.set("nightStartHour", v)),
            theme.mono_label(tr("do", "to"), DIM),
            theme.menu_field(hours, s.nightEndHour, lambda v: s.set("nightEndHour", v))))
        sec.add(theme.switch_row(tr("Piżamka od północy do rana 🌙", "Pyjamas from midnight until morning 🌙"),
                                 s.pajamas, lambda v: s.set("pajamas", v))[0])
        sec.add(theme.padded(theme.note(tr(
            "Wieczorem smoczek częściej ziewa i siada, a raz na wieczór zapyta, czy nie pora spać.",
            "In the evening the dragon yawns and sits more often, and once an evening asks if it's bedtime."))))
        col.addWidget(sec)

        reduce = system.reduce_motion()
        sec = Section("03", tr("Zachowanie", "Behaviour"))
        sec.add(theme.switch_row(tr("Siadanie na oknach", "Sitting on windows"), s.windowSitting,
                                 lambda v: s.set("windowSitting", v))[0])
        widget, chase = theme.switch_row(tr("Gonienie kursora", "Chasing the cursor"), s.cursorChasing,
                                         lambda v: s.set("cursorChasing", v))
        chase.setEnabled(not reduce)
        sec.add(widget)
        if reduce:
            sec.add(theme.padded(theme.note(tr(
                "W Windowsie wyłączone są efekty animacji – smoczek ma mniej animacji i nie goni kursora.",
                "Animation effects are off in Windows, so the dragon has fewer animations and doesn't chase the cursor."))))
        col.addWidget(sec)

        sec = Section("04", tr("Przypomnienia", "Reminders"))
        for label, flag, minutes in [(tr("Picie wody 💧", "Drinking water 💧"), "waterReminder", "waterEveryMinutes"),
                                     (tr("Przerwa od ekranu 👀", "Screen break 👀"), "breakReminder", "breakEveryMinutes")]:
            every = theme.stepper(getattr(s, minutes), 15, 240, "min", lambda v, k=minutes: s.set(k, v))
            every.setSingleStep(5)
            every.setEnabled(getattr(s, flag))
            widget, _ = theme.switch_row(label, getattr(s, flag),
                                         lambda v, k=flag, box=every: (s.set(k, v), box.setEnabled(v)))
            sec.add(widget)
            sec.body.addWidget(theme.row(tr("Co ile", "Every"), every))
        sec.add(theme.padded(theme.note(tr(
            "Liczy się tylko czas, gdy pracujesz. Smoczek podchodzi do kursora i mówi w dymku, bez systemowych "
            "powiadomień. Po 5 minutach z dala od komputera licznik przerwy zaczyna od nowa.",
            "Only time you spend working counts. The dragon walks up to the cursor and tells you in a bubble, with no "
            "system notifications. After 5 minutes away from the computer the break timer starts over."))))
        col.addWidget(sec)

        sec = Section("05", tr("Wydarzenia", "Events"))
        sec.add(theme.switch_row(tr("Zmęczony przy słabej baterii 🔋", "Tired when the battery is low 🔋"),
                                 s.batteryReaction, lambda v: s.set("batteryReaction", v))[0])
        self.birthday_date = self._inline(
            theme.menu_field([(d, str(d)) for d in range(1, 32)], s.birthdayDay, self._set_birthday_day),
            theme.menu_field([(m, month_name(m)) for m in range(1, 13)], max(1, s.birthdayMonth),
                             self._set_birthday_month))
        sec.add(theme.switch_row(tr("Moje urodziny 🎂", "My birthday 🎂"), s.birthdayMonth != 0, self._set_birthday)[0])
        self.birthday_row = theme.row(tr("Data", "Date"), self.birthday_date)
        self.birthday_row.setVisible(s.birthdayMonth != 0)
        sec.body.addWidget(self.birthday_row)
        sec.add(theme.padded(theme.note(tr(
            "Przy słabej baterii smoczek ziewa i zwalnia. W urodziny zakłada czapeczkę i sypie konfetti. "
            "Data zostaje tylko na tym komputerze.",
            "With a low battery the dragon yawns and slows down. On your birthday it wears a party hat and throws "
            "confetti. The date stays on this computer."))))
        col.addWidget(sec)

        sec = Section("06", tr("Dymki", "Bubbles"))
        widget, bubbles = theme.switch_row(tr("Pokazuj dymki z tekstem", "Show speech bubbles"), s.bubblesEnabled,
                                           self._set_bubbles)
        sec.add(widget)
        self.frequency = Segments([(k, title(v[0])) for k, v in BUBBLE_FREQUENCIES.items()], s.bubbleFrequency)
        self.frequency.changed.connect(lambda v: s.set("bubbleFrequency", v))
        sec.add_row(tr("Częstotliwość", "Frequency"), self.frequency)
        widget, self.facts = theme.switch_row(tr("Opowiadaj ciekawostki o świecie 💡", "Tell fun facts about the world 💡"),
                                              s.funFactsEnabled, lambda v: s.set("funFactsEnabled", v))
        sec.add(widget)
        self.custom_count = theme.mono_label("", DIM)
        sec.add_row(tr("Moje ciekawostki", "My fun facts"), self._inline(
            self.custom_count, theme.ghost_button(tr("Otwórz plik", "Open file"), self._open_custom, compact=True)))
        widget, self.only_custom = theme.switch_row(tr("Tylko moje ciekawostki", "Only my fun facts"),
                                                    s.onlyCustomFacts, lambda v: s.set("onlyCustomFacts", v))
        sec.add(widget)
        sec.add(theme.padded(theme.note(tr(
            "Ciekawostki zapisane są w aplikacji, więc działają bez internetu. Własne dopisz w pliku fun-facts.txt, "
            "po jednej w linii; smoczek wczyta je po zapisaniu pliku.",
            "Fun facts are built into the app, so they work offline. Add your own to fun-facts.txt, one per line; "
            "the dragon picks them up once you save the file."))))
        self._bubbles_enabled(s.bubblesEnabled)
        self._refresh_custom_count()
        col.addWidget(sec)

        sec = Section("07", tr("Pory roku", "Seasons"))
        sec.add_row(tr("Pora roku", "Season"), theme.menu_field(
            [(k, title(v)) for k, v in SEASON_MODES.items()], s.seasonMode, lambda v: s.set("seasonMode", v)))
        for label, key in [(tr("Zima: szalik, czapka i płatki śniegu", "Winter: scarf, hat and snowflakes"), "seasonalWinter"),
                           (tr("Wiosna: kwiatek przy różku", "Spring: a flower by the horn"), "seasonalSpring"),
                           (tr("Lato: okularki przeciwsłoneczne", "Summer: sunglasses"), "seasonalSummer"),
                           (tr("Jesień: listek na głowie", "Autumn: a leaf on the head"), "seasonalAutumn")]:
            sec.add(theme.switch_row(label, getattr(s, key), lambda v, k=key: s.set(k, v))[0])
        col.addWidget(sec)

        sec = Section("08", tr("Język i system", "Language and system"))
        sec.add_row(tr("Język", "Language"), theme.menu_field(
            [(k, i18n.language_title(k)) for k in i18n.LANGUAGES], s.language, self._set_language))
        widget, self.autostart = theme.switch_row(tr("Uruchamiaj przy starcie Windowsa", "Start with Windows"),
                                                  system.autostart_enabled(), self._set_autostart)
        sec.add(widget)
        if not system.autostart_available():
            self.autostart.setEnabled(False)
            sec.add(theme.padded(theme.note(tr("Autostart działa w wersji .exe pobranej z Releases.",
                                               "Autostart works in the .exe version from Releases."))))
        self.autostart_error = theme.note("", ERROR_TEXT)
        self.autostart_error.hide()
        sec.body.addWidget(self.autostart_error)
        sec.add(theme.padded(theme.ghost_button(tr("↺  Przywróć ustawienia domyślne", "↺  Restore defaults"),
                                                self._reset), 12, 12))
        col.addWidget(sec)
        col.addStretch(1)
        self.scroll.setWidget(page)
        self.scroll.verticalScrollBar().setValue(position)

    @staticmethod
    def _inline(*widgets: QWidget) -> QWidget:
        box = QWidget()
        lay = QHBoxLayout(box)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(8)
        for widget in widgets:
            lay.addWidget(widget)
        return box

    def showEvent(self, event) -> None:  # noqa: N802 (Qt)
        super().showEvent(event)
        self._refresh_custom_count()

    def changeEvent(self, event) -> None:  # noqa: N802 (Qt)
        super().changeEvent(event)
        if event.type() == QEvent.ActivationChange and self.isActiveWindow():
            self._refresh_custom_count()  # po powrocie z edytora tekstu

    def _refresh_custom_count(self) -> None:
        count = len(self.app.brain.fun_facts.custom_facts())
        self.custom_count.setText(facts_label(count))
        self.only_custom.setEnabled(self.app.settings.bubblesEnabled and count > 0)

    def _open_custom(self) -> None:
        self.app.brain.fun_facts.open_custom_file()

    def _rebuild_later(self) -> None:
        """Przebudowa po powrocie do pętli zdarzeń – kontrolka, która ją wywołała, nie znika w trakcie sygnału."""
        QTimer.singleShot(0, self.build)

    def _set_language(self, value: str) -> None:
        self.app.settings.set("language", value)
        self._rebuild_later()

    def _set_birthday(self, on: bool) -> None:
        s = self.app.settings
        if on:
            today = dt.date.today()
            s.set("birthdayDay", today.day)
            s.set("birthdayMonth", today.month)
        else:
            s.set("birthdayMonth", 0)
        self._rebuild_later()

    def _set_birthday_day(self, day: int) -> None:
        s = self.app.settings
        s.set("birthdayDay", min(day, days_in(s.birthdayMonth)))

    def _set_birthday_month(self, month: int) -> None:
        s = self.app.settings
        s.set("birthdayMonth", month)
        if s.birthdayDay > days_in(month):
            s.set("birthdayDay", days_in(month))
            self._rebuild_later()

    def _set_bubbles(self, value: bool) -> None:
        self.app.settings.set("bubblesEnabled", value)
        self._bubbles_enabled(value)
        self._refresh_custom_count()

    def _bubbles_enabled(self, value: bool) -> None:
        self.frequency.setEnabled(value)
        self.facts.setEnabled(value)

    def _set_autostart(self, enabled: bool) -> None:
        try:
            system.set_autostart(enabled)
            self.autostart_error.hide()
        except OSError as error:
            self.autostart_error.setText(tr("Nie udało się zmienić autostartu: ", "Couldn't change autostart: ") + str(error))
            self.autostart_error.show()
        self.autostart.blockSignals(True)
        self.autostart.setChecked(system.autostart_enabled())
        self.autostart.blockSignals(False)

    def _reset(self) -> None:
        self.app.settings.reset_to_defaults()
        self.build()


def days_in(month: int) -> int:
    return [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][max(1, min(12, month)) - 1]


MONTHS = (("styczeń", "January"), ("luty", "February"), ("marzec", "March"), ("kwiecień", "April"),
          ("maj", "May"), ("czerwiec", "June"), ("lipiec", "July"), ("sierpień", "August"),
          ("wrzesień", "September"), ("październik", "October"), ("listopad", "November"), ("grudzień", "December"))


def month_name(month: int) -> str:
    return tr(*MONTHS[month - 1])


def facts_label(count: int) -> str:
    """„3 ciekawostki” / „5 ciekawostek” / „1 fact”."""
    if i18n.current() == "en":
        return "1 fact" if count == 1 else f"{count} facts"
    if count == 1:
        return "1 ciekawostka"
    few = count % 10 in (2, 3, 4) and count % 100 not in (12, 13, 14)
    return f"{count} ciekawostki" if few else f"{count} ciekawostek"
