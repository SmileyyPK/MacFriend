"""Okno Ustawień – ciemne, w stylu strony smileyy. (odpowiednik SettingsView.swift)."""

from __future__ import annotations

from typing import TYPE_CHECKING

from PySide6.QtCore import Qt
from PySide6.QtGui import QKeySequence, QShortcut
from PySide6.QtWidgets import QFrame, QLabel, QScrollArea, QVBoxLayout, QWidget

from . import __version__, system, theme
from .store import BUBBLE_FREQUENCIES, SEASON_MODES
from .theme import DIM, ERROR_TEXT, Section, Segments

if TYPE_CHECKING:
    from .app import MacFriendApp


class SettingsWindow(QWidget):
    def __init__(self, app: "MacFriendApp") -> None:
        super().__init__()
        self.app = app
        self.setWindowTitle("Ustawienia – MacFriend")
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
        lay.addWidget(theme.mono_label("Zmiany zapisują się od razu", DIM))
        lay.addStretch(1)
        lay.addWidget(theme.mono_label("Esc zamknij", DIM))
        root.addWidget(bar)
        self.build()

    def build(self) -> None:
        s = self.app.settings
        page = QWidget()
        col = QVBoxLayout(page)
        col.setContentsMargins(28, 14, 28, 32)
        col.setSpacing(30)
        col.addWidget(theme.brand_bar("MacFriend", f"v{__version__} · Windows"))
        col.addWidget(theme.page_title("Ustawienia", "Jak smoczek się rusza, kiedy śpi i co mówi w dymkach."))

        sec = Section("01", "Ruch")
        for title, key, low, high in [("Szybkość chodzenia", "walkSpeed", 0.5, 2.0),
                                      ("Jak często się przemieszcza", "activity", 0.3, 2.0),
                                      ("Rozmiar smoczka", "petScale", 0.5, 2.0)]:
            widget, _ = theme.percent_row(title, getattr(s, key), low, high, lambda v, k=key: s.set(k, v))
            sec.add(widget)
        col.addWidget(sec)

        sec = Section("02", "Sen i noc")
        sec.add_row("Zasypia po bezczynności",
                    theme.stepper(s.sleepAfterMinutes, 1, 120, "min", lambda v: s.set("sleepAfterMinutes", v)))
        hours = [(h, f"{h:02d}:00") for h in range(24)]
        night = QWidget()
        from PySide6.QtWidgets import QHBoxLayout
        lay = QHBoxLayout(night)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(8)
        lay.addWidget(theme.mono_label("od", DIM))
        lay.addWidget(theme.menu_field(hours, s.nightStartHour, lambda v: s.set("nightStartHour", v)))
        lay.addWidget(theme.mono_label("do", DIM))
        lay.addWidget(theme.menu_field(hours, s.nightEndHour, lambda v: s.set("nightEndHour", v)))
        sec.add_row("Tryb nocny", night)
        sec.add(theme.padded(theme.note("Wieczorem smoczek częściej ziewa i siada, a raz na wieczór zapyta, "
                                        "czy nie pora spać.")))
        col.addWidget(sec)

        reduce = system.reduce_motion()
        sec = Section("03", "Zachowanie")
        sec.add(theme.switch_row("Siadanie na oknach", s.windowSitting, lambda v: s.set("windowSitting", v))[0])
        widget, chase = theme.switch_row("Gonienie kursora", s.cursorChasing, lambda v: s.set("cursorChasing", v))
        chase.setEnabled(not reduce)
        sec.add(widget)
        if reduce:
            sec.add(theme.padded(theme.note("W Windowsie wyłączone są efekty animacji – smoczek ma mniej "
                                            "animacji i nie goni kursora.")))
        col.addWidget(sec)

        sec = Section("04", "Dymki")
        widget, bubbles = theme.switch_row("Pokazuj dymki z tekstem", s.bubblesEnabled, self._set_bubbles)
        sec.add(widget)
        self.frequency = Segments([(k, v[0]) for k, v in BUBBLE_FREQUENCIES.items()], s.bubbleFrequency)
        self.frequency.changed.connect(lambda v: s.set("bubbleFrequency", v))
        sec.add_row("Częstotliwość", self.frequency)
        widget, self.facts = theme.switch_row("Opowiadaj ciekawostki o świecie 💡", s.funFactsEnabled,
                                              lambda v: s.set("funFactsEnabled", v))
        sec.add(widget)
        sec.add(theme.padded(theme.note("Ciekawostki zapisane są w aplikacji, więc działają bez internetu. "
                                        "Kolejną możesz też wywołać z menu.")))
        self._bubbles_enabled(s.bubblesEnabled)
        col.addWidget(sec)

        sec = Section("05", "Pory roku")
        sec.add_row("Pora roku", theme.menu_field(list(SEASON_MODES.items()), s.seasonMode,
                                                  lambda v: s.set("seasonMode", v)))
        for title, key in [("Zima: szalik, czapka i płatki śniegu", "seasonalWinter"),
                           ("Wiosna: kwiatek przy różku", "seasonalSpring"),
                           ("Lato: okularki przeciwsłoneczne", "seasonalSummer"),
                           ("Jesień: listek na głowie", "seasonalAutumn")]:
            sec.add(theme.switch_row(title, getattr(s, key), lambda v, k=key: s.set(k, v))[0])
        col.addWidget(sec)

        sec = Section("06", "System")
        widget, self.autostart = theme.switch_row("Uruchamiaj przy starcie Windowsa", system.autostart_enabled(),
                                                  self._set_autostart)
        sec.add(widget)
        if not system.autostart_available():
            self.autostart.setEnabled(False)
            sec.add(theme.padded(theme.note("Autostart działa w wersji .exe pobranej z Releases.")))
        self.autostart_error = theme.note("", ERROR_TEXT)
        self.autostart_error.hide()
        sec.body.addWidget(self.autostart_error)
        sec.add(theme.padded(theme.ghost_button("↺  Przywróć ustawienia domyślne", self._reset), 12, 12))
        col.addWidget(sec)
        col.addStretch(1)
        self.scroll.setWidget(page)

    def _set_bubbles(self, value: bool) -> None:
        self.app.settings.set("bubblesEnabled", value)
        self._bubbles_enabled(value)

    def _bubbles_enabled(self, value: bool) -> None:
        self.frequency.setEnabled(value)
        self.facts.setEnabled(value)

    def _set_autostart(self, enabled: bool) -> None:
        try:
            system.set_autostart(enabled)
            self.autostart_error.hide()
        except OSError as error:
            self.autostart_error.setText(f"Nie udało się zmienić autostartu: {error}")
            self.autostart_error.show()
        self.autostart.blockSignals(True)
        self.autostart.setChecked(system.autostart_enabled())
        self.autostart.blockSignals(False)

    def _reset(self) -> None:
        self.app.settings.reset_to_defaults()
        self.build()
