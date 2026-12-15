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

from . import APP_NAME, REPO, __version__, i18n, selfupdate, system, theme, updates
from .brain import PetBrain
from .hub import HubArgs
from .hub import parse as parse_hub_args
from .i18n import tr
from .pet import PetController
from .store import AppearanceStore, Settings


UPDATE_EVERY_MS = 24 * 60 * 60 * 1000  # smoczek mieszka na pulpicie całymi dniami — sprawdzamy raz na dobę


class _UpdateSignal(QObject):
    checked = Signal(object, object, bool)  # Release | None, błąd | None, ręcznie? (z wątku w tle)
    self_update = Signal(str, str)  # "status" / "failed" / "quit", tekst (z wątku aktualizacji)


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
        self._language = i18n.current()
        self.update_release: Optional[updates.Release] = None
        self._update_announced = ""
        self._update_signal = _UpdateSignal()
        self._update_signal.checked.connect(self._update_checked)
        self._update_signal.self_update.connect(self._self_update_event)
        self._update_busy = ""
        selfupdate.language = i18n.current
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
        if i18n.current() != self._language:
            self._language = i18n.current()
            self._language_changed()
        self._update_menu()

    def _language_changed(self) -> None:
        """Zamknięty edytor budujemy od nowa przy następnym otwarciu (otwarty zachowuje szkic)."""
        if self.editor is not None and not self.editor.isVisible():
            self.editor.deleteLater()
            self.editor = None

    # ---------- zasobnik ----------

    def _make_tray(self) -> None:
        self.tray = QSystemTrayIcon(theme.app_icon())
        self.tray.setToolTip("MacFriend")
        menu = QMenu()
        self.menu_title = menu.addAction("")
        self.menu_title.setEnabled(False)
        menu.addSeparator()
        self.menu_toggle = menu.addAction("", self.toggle_visibility)
        self.menu_hide_hour = menu.addAction("", self.hide_for_one_hour)
        self.menu_summon = menu.addAction("", self.summon_here)
        self.menu_fact = menu.addAction("", self.brain.tell_fun_fact)
        menu.addSeparator()
        self.menu_editor = menu.addAction("", self.show_editor)
        self.menu_settings = menu.addAction("", self.show_settings)
        self.menu_update = menu.addAction("", self.update_clicked)
        menu.addSeparator()
        self.menu_quit = menu.addAction("", self.quit)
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
        self.menu_toggle.setText(tr("Ukryj smoczka", "Hide dragon") if self.is_visible
                                 else tr("Pokaż smoczka", "Show dragon"))
        if self.hidden_until:
            self.menu_hide_hour.setText(tr(f"{name} wróci o {self.hidden_until:%H:%M}",
                                           f"{name} is back at {self.hidden_until:%H:%M}"))
            self.menu_hide_hour.setEnabled(False)
        else:
            self.menu_hide_hour.setText(tr("Schowaj na 1 godzinę", "Hide for 1 hour"))
            self.menu_hide_hour.setEnabled(True)
        self.menu_summon.setText(tr("Przywołaj tutaj", "Summon here"))
        self.menu_fact.setText(tr("Powiedz ciekawostkę 💡", "Tell a fun fact 💡"))
        self.menu_fact.setEnabled(self.is_visible)
        self.menu_editor.setText(tr("Edytor wyglądu…", "Appearance editor…"))
        self.menu_settings.setText(tr("Ustawienia…", "Settings…"))
        self.menu_quit.setText(tr("Zakończ", "Quit"))
        if self._update_busy:
            self.menu_update.setText(self._update_busy)
        elif self.update_release:
            self.menu_update.setText(selfupdate.t("install_version", version=self.update_release.version))
        else:
            self.menu_update.setText(tr(f"Sprawdź aktualizacje (v{__version__})…", f"Check for updates (v{__version__})…"))

    # ---------- aktualizacje ----------

    def check_updates(self, manual: bool = False) -> None:
        updates.check_in_background(REPO, APP_NAME, __version__,
                                    lambda found, error: self._update_signal.checked.emit(found, error, manual))

    def update_clicked(self) -> None:
        """Pobiera nową wersję, podmienia aplikację i uruchamia ją ponownie (bez możliwości: przeglądarka)."""
        if not self.update_release:
            self.check_updates(manual=True)
            return
        emit = self._update_signal.self_update.emit
        if selfupdate.update_or_open(self.update_release, lambda url: QDesktopServices.openUrl(QUrl(url)),
                                     lambda text: emit("status", text), lambda: emit("quit", ""),
                                     on_failed=lambda text: emit("failed", text)):
            self.menu_update.setEnabled(False)

    def _self_update_event(self, kind: str, text: str) -> None:
        if kind == "quit":
            self.quit()
            return
        self._update_busy = "" if kind == "failed" else text
        if kind == "failed":
            self.menu_update.setEnabled(True)
            self._notify("MacFriend", text)
        self._update_menu()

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
                    self.brain.say(tr(f"🔥 Jest nowa wersja {found.version}!\nPobierz ją z menu w zasobniku.",
                                      f"🔥 Version {found.version} is out!\nGet it from the tray menu."), duration=8)
                self._notify(tr(f"Nowa wersja MacFriend {found.version}", f"MacFriend {found.version} is available"),
                             tr("Kliknij, żeby pobrać.", "Click to download."))
        elif manual:
            self._notify("MacFriend", error or tr(f"Masz najnowszą wersję ({__version__}).",
                                                  f"You're up to date ({__version__})."))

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


HUB_LANGUAGES = {"en": "english", "pl": "polish"}


def apply_hub_args(args: list, directory: Path) -> HubArgs:
    """SmileyyHub uruchamia moduły z --language en|pl (zapisujemy jak wybór w Ustawieniach) i --settings."""
    hub = parse_hub_args(args)
    if hub.language:
        code = HUB_LANGUAGES[hub.language]  # MacFriend zapisuje „english” / „polish” (jak wersja na Maca)
        settings = Settings(directory)
        if settings.language != code:
            settings.set("language", code)
    return hub


def run() -> int:
    hub = apply_hub_args(sys.argv[1:], system.data_dir())
    if not system.single_instance():
        import ctypes
        Settings(system.data_dir())  # tylko odczyt: ustawia zapisany język
        text = tr("MacFriend już działa. Ikona smoczka jest w zasobniku obok zegara.",
                  "MacFriend is already running. The dragon icon is in the tray next to the clock.")
        ctypes.windll.user32.MessageBoxW(None, text, "MacFriend", 0x40)
        return 0
    qt = QApplication(sys.argv)
    qt.setApplicationName("MacFriend")
    qt.setQuitOnLastWindowClosed(False)  # zamknięcie edytora albo Ustawień nie kończy programu
    theme.apply(qt)
    qt.setWindowIcon(theme.app_icon())
    app = MacFriendApp(qt)
    app.start()
    if hub.settings:  # SmileyyHub: „Open full settings”
        QTimer.singleShot(300, app.show_settings)
    return qt.exec()
