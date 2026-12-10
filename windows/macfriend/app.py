"""Wspólny stan aplikacji: ustawienia, wygląd, mózg, okno smoczka i ikona w zasobniku
(odpowiednik AppModel.swift i IskraApp.swift)."""

from __future__ import annotations

import datetime as dt
import sys
from pathlib import Path
from typing import Optional

from PySide6.QtCore import QObject, QTimer, QUrl, Signal
from PySide6.QtGui import QAction, QDesktopServices, QGuiApplication
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

from . import APP_NAME, REPO, __version__, system, theme, updates
from .brain import PetBrain
from .pet import PetController
from .store import AppearanceStore, Settings


UPDATE_EVERY_MS = 24 * 60 * 60 * 1000  # smoczek mieszka na pulpicie całymi dniami — sprawdzamy raz na dobę


class _UpdateSignal(QObject):
    checked = Signal(object, object, bool)  # Release | None, błąd | None, ręcznie? (z wątku w tle)


class MacFriendApp:
    def __init__(self, qt_app: QApplication, directory: Optional[Path] = None, tray: bool = True) -> None:
        self.qt = qt_app
        directory = directory or system.data_dir()
        self.settings = Settings(directory)
        self.appearance = AppearanceStore(directory)
        self.brain = PetBrain(self.settings, self.appearance)
        self.pet = PetController(self.brain, self.appearance, self.settings)
        self.is_visible = True
        self.hidden_until: Optional[dt.datetime] = None
        self._unhide = QTimer()
        self._unhide.setSingleShot(True)
        self._unhide.timeout.connect(self.show_pet)
        self.editor = None
        self.settings_window = None
        self.tray: Optional[QSystemTrayIcon] = None
        self._size = self._dragon_size()
        self.update_release: Optional[updates.Release] = None
        self._update_announced = ""
        self._update_signal = _UpdateSignal()
        self._update_signal.checked.connect(self._update_checked)
        self._update_timer = QTimer()
        self._update_timer.setInterval(UPDATE_EVERY_MS)
        self._update_timer.timeout.connect(self.check_updates)

        self.settings.on_change(self._inputs_changed)
        self.appearance.on_change(self._inputs_changed)
        if tray and QSystemTrayIcon.isSystemTrayAvailable():
            self._make_tray()

    # ---------- start ----------

    def start(self) -> None:
        self.pet.update_size(self._size)
        self.pet.show()
        self.brain.start()
        if updates.auto_check_allowed():
            QTimer.singleShot(8000, self.check_updates)
            self._update_timer.start()

    def _dragon_size(self) -> float:
        """Rozmiar = 100 px × rozmiar z ustawień × rozmiar całości z edytora."""
        return 100 * self.settings.petScale * self.appearance.current.size

    def _inputs_changed(self) -> None:
        size = self._dragon_size()
        if size != self._size:
            self._size = size
            self.pet.update_size(size)
        self.pet.refresh()
        self._update_menu()

    # ---------- zasobnik ----------

    def _make_tray(self) -> None:
        self.tray = QSystemTrayIcon(theme.app_icon())
        self.tray.setToolTip("MacFriend")
        menu = QMenu()
        self.menu_title = menu.addAction("")
        self.menu_title.setEnabled(False)
        menu.addSeparator()
        self.menu_toggle = menu.addAction("", self.toggle_visibility)
        self.menu_hide_hour = menu.addAction("Schowaj na 1 godzinę", self.hide_for_one_hour)
        menu.addAction("Przywołaj tutaj", self.summon_here)
        self.menu_fact = menu.addAction("Powiedz ciekawostkę 💡", self.brain.tell_fun_fact)
        menu.addSeparator()
        menu.addAction("Edytor wyglądu…", self.show_editor)
        menu.addAction("Ustawienia…", self.show_settings)
        self.menu_update = menu.addAction("", self.update_clicked)
        menu.addSeparator()
        menu.addAction("Zakończ", self.quit)
        self.tray.setContextMenu(menu)
        self.tray.activated.connect(self._tray_clicked)
        self.tray.messageClicked.connect(self.update_clicked)
        self._menu = menu
        self._update_menu()
        self.tray.show()

    def _tray_clicked(self, reason) -> None:
        if reason == QSystemTrayIcon.DoubleClick:
            self.summon_here()

    def _update_menu(self) -> None:
        if self.tray is None:
            return
        name = self.appearance.current.name
        self.menu_title.setText(f"🐉 {name}")
        self.menu_toggle.setText("Ukryj smoczka" if self.is_visible else "Pokaż smoczka")
        if self.hidden_until:
            self.menu_hide_hour.setText(f"{name} wróci o {self.hidden_until:%H:%M}")
            self.menu_hide_hour.setEnabled(False)
        else:
            self.menu_hide_hour.setText("Schowaj na 1 godzinę")
            self.menu_hide_hour.setEnabled(True)
        self.menu_fact.setEnabled(self.is_visible)
        self.menu_update.setText(f"Pobierz nową wersję {self.update_release.version}…" if self.update_release
                                 else f"Sprawdź aktualizacje (v{__version__})…")

    # ---------- aktualizacje ----------

    def check_updates(self, manual: bool = False) -> None:
        updates.check_in_background(REPO, APP_NAME, __version__,
                                    lambda found, error: self._update_signal.checked.emit(found, error, manual))

    def update_clicked(self) -> None:
        if self.update_release:
            QDesktopServices.openUrl(QUrl(self.update_release.download_url))
        else:
            self.check_updates(manual=True)

    def _notify(self, title: str, text: str) -> None:
        if self.tray is not None and QSystemTrayIcon.supportsMessages():
            self.tray.showMessage(title, text, QSystemTrayIcon.Information, 8000)

    def _update_checked(self, found: Optional[updates.Release], error: Optional[str], manual: bool) -> None:
        if found:
            self.update_release = found
            self._update_menu()
            if manual or found.version != self._update_announced:
                self._update_announced = found.version
                if self.is_visible:
                    self.brain.say(f"🔥 Jest nowa wersja {found.version}!\nPobierz ją z menu w zasobniku.", duration=8)
                self._notify(f"Nowa wersja MacFriend {found.version}", "Kliknij, żeby pobrać.")
        elif manual:
            self._notify("MacFriend", error or f"Masz najnowszą wersję ({__version__}).")

    # ---------- akcje z menu ----------

    def toggle_visibility(self) -> None:
        if self.is_visible:
            self.hide_pet()
        else:
            self.show_pet()

    def show_pet(self) -> None:
        self._unhide.stop()
        self.hidden_until = None
        if not self.is_visible:
            self.is_visible = True
            self.pet.show()
            self.brain.start()
        self._update_menu()

    def hide_pet(self, until: Optional[dt.datetime] = None) -> None:
        self.brain.stop()
        self.pet.hide()
        self.is_visible = False
        self.hidden_until = until
        self._unhide.stop()
        if until:
            self._unhide.start(max(1000, int((until - dt.datetime.now()).total_seconds() * 1000)))
        self._update_menu()

    def hide_for_one_hour(self) -> None:
        self.hide_pet(dt.datetime.now() + dt.timedelta(hours=1))

    def summon_here(self) -> None:
        """Smoczek zjawia się przy kursorze."""
        self._unhide.stop()
        self.hidden_until = None
        if not self.is_visible:
            self.is_visible = True
            self.brain.start()
        self.pet.summon()
        self.brain.summoned()
        self._update_menu()

    def show_editor(self) -> None:
        from .editor import EditorWindow
        if self.editor is None:
            self.editor = EditorWindow(self)
        self._bring(self.editor)

    def show_settings(self) -> None:
        from .settings_window import SettingsWindow
        if self.settings_window is None:
            self.settings_window = SettingsWindow(self)
        self._bring(self.settings_window)

    @staticmethod
    def _bring(window) -> None:
        window.show()
        window.raise_()
        window.activateWindow()

    def quit(self) -> None:
        self.brain.stop()
        self.pet.hide()
        if self.tray:
            self.tray.hide()
        self.qt.quit()


def run() -> int:
    if not system.single_instance():
        import ctypes
        ctypes.windll.user32.MessageBoxW(None, "MacFriend już działa. Ikona smoczka jest w zasobniku obok zegara.",
                                         "MacFriend", 0x40)
        return 0
    qt = QApplication(sys.argv)
    qt.setApplicationName("MacFriend")
    qt.setQuitOnLastWindowClosed(False)  # zamknięcie edytora albo Ustawień nie kończy programu
    theme.apply(qt)
    qt.setWindowIcon(theme.app_icon())
    app = MacFriendApp(qt)
    app.start()
    return qt.exec()
