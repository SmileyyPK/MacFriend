"""Ustawienia, wygląd i presety zapisywane w %APPDATA%\\MacFriend (odpowiednik SettingsStore.swift,
AppearanceStore.swift i Persistence.swift). Pliki wyglądu mają ten sam format co na Macu."""

from __future__ import annotations

import datetime as dt
import json
import uuid
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable, Optional

from .appearance import ISKRA, DragonAppearance, SeasonalExtras

BUBBLE_FREQUENCIES = {  # tytuł, odstęp między dymkami w sekundach
    "rare": ("Rzadko", (900, 1800)),
    "normal": ("Czasami", (240, 480)),
    "often": ("Często", (120, 240)),
}
SEASONS = {"winter": "Zima", "spring": "Wiosna", "summer": "Lato", "autumn": "Jesień"}
SEASON_MODES = {"automatic": "Automatycznie (z daty)", **SEASONS}

DEFAULTS: dict[str, Any] = {
    "walkSpeed": 1.0,  # mnożnik szybkości chodzenia (0,5–2)
    "activity": 1.0,  # jak często smoczek zmienia zajęcie (0,3–2)
    "petScale": 1.0,  # rozmiar smoczka na pulpicie (0,5–2)
    "sleepAfterMinutes": 5,
    "nightStartHour": 22,
    "nightEndHour": 6,
    "windowSitting": False,
    "cursorChasing": True,
    "bubblesEnabled": True,
    "bubbleFrequency": "normal",
    "funFactsEnabled": True,
    "seasonalWinter": True,
    "seasonalSpring": True,
    "seasonalSummer": True,
    "seasonalAutumn": True,
    "seasonMode": "automatic",
}
RANGES = {"walkSpeed": (0.5, 2.0), "activity": (0.3, 2.0), "petScale": (0.5, 2.0),
          "sleepAfterMinutes": (1, 120), "nightStartHour": (0, 23), "nightEndHour": (0, 23)}
CHOICES = {"bubbleFrequency": BUBBLE_FREQUENCIES, "seasonMode": SEASON_MODES}


def season_of(date: dt.date) -> str:
    """Pora roku z daty (półkula północna, miesiące meteorologiczne)."""
    return {12: "winter", 1: "winter", 2: "winter", 3: "spring", 4: "spring", 5: "spring",
            6: "summer", 7: "summer", 8: "summer"}.get(date.month, "autumn")


def _read_json(path: Path) -> Any:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def _write_json(path: Path, data: Any) -> None:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".tmp")
        tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False, sort_keys=True), encoding="utf-8")
        tmp.replace(path)
    except OSError:
        pass  # brak zapisu nie może wyłączyć smoczka


class Settings:
    """Ustawienia aplikacji. Każda zmiana od razu trafia do pliku i do obserwatorów."""

    def __init__(self, directory: Path) -> None:
        self.path = directory / "settings.json"
        self._values = dict(DEFAULTS)
        self.last_bedtime_evening: Optional[str] = None
        self._listeners: list[Callable[[], None]] = []
        data = _read_json(self.path)
        if isinstance(data, dict):
            for key, default in DEFAULTS.items():
                if key in data and self._valid(key, data[key], default):
                    self._values[key] = data[key]
            if isinstance(data.get("lastBedtimeEvening"), str):
                self.last_bedtime_evening = data["lastBedtimeEvening"]

    @staticmethod
    def _valid(key: str, value: Any, default: Any) -> bool:
        if isinstance(default, bool):
            return isinstance(value, bool)
        if isinstance(default, (int, float)):
            if isinstance(value, bool) or not isinstance(value, (int, float)):
                return False
            low, high = RANGES[key]
            return low <= value <= high
        return value in CHOICES.get(key, {})

    def __getattr__(self, key: str) -> Any:
        values = self.__dict__.get("_values", {})
        if key in values:
            return values[key]
        raise AttributeError(key)

    def set(self, key: str, value: Any) -> None:
        if key not in DEFAULTS:
            raise KeyError(key)
        if isinstance(DEFAULTS[key], int) and not isinstance(DEFAULTS[key], bool):
            value = int(round(value))
        self._values[key] = value
        self.save()
        self._notify()

    def reset_to_defaults(self) -> None:
        """Przywraca wartości domyślne (nie rusza autostartu)."""
        self._values = dict(DEFAULTS)
        self.save()
        self._notify()

    def save(self) -> None:
        data = dict(self._values)
        if self.last_bedtime_evening:
            data["lastBedtimeEvening"] = self.last_bedtime_evening
        _write_json(self.path, data)

    def on_change(self, listener: Callable[[], None]) -> None:
        self._listeners.append(listener)

    def _notify(self) -> None:
        for listener in list(self._listeners):
            listener()

    # ---------- pora roku i noc ----------

    def current_season(self, today: Optional[dt.date] = None) -> str:
        mode = self.seasonMode
        return mode if mode in SEASONS else season_of(today or dt.date.today())

    def seasonal_extras(self, today: Optional[dt.date] = None) -> SeasonalExtras:
        season = self.current_season(today)
        if season == "winter":
            return SeasonalExtras(winter_outfit=self.seasonalWinter)
        if season == "spring":
            return SeasonalExtras(flower=self.seasonalSpring)
        if season == "summer":
            return SeasonalExtras(sunglasses=self.seasonalSummer)
        return SeasonalExtras(leaf=self.seasonalAutumn)

    def is_night(self, now: Optional[dt.datetime] = None) -> bool:
        hour = (now or dt.datetime.now()).hour
        start, end = self.nightStartHour, self.nightEndHour
        if start == end:
            return False
        if start < end:
            return start <= hour < end
        return hour >= start or hour < end

    def evening_key(self, now: Optional[dt.datetime] = None) -> str:
        """Data dnia, w którym zaczęła się noc – dymek o spaniu najwyżej raz na wieczór, także po północy."""
        now = now or dt.datetime.now()
        day = now.date()
        if self.nightStartHour > self.nightEndHour and now.hour < self.nightEndHour:
            day -= dt.timedelta(days=1)
        return f"{day.year}-{day.month}-{day.day}"

    def mark_bedtime(self, key: str) -> None:
        self.last_bedtime_evening = key
        self.save()


@dataclass
class SavedPreset:
    title: str
    appearance: DragonAppearance
    id: str = field(default_factory=lambda: str(uuid.uuid4()).upper())


class AppearanceStore:
    """Aktualny wygląd smoczka i własne presety użytkownika."""

    def __init__(self, directory: Path) -> None:
        self.dir = directory
        self._listeners: list[Callable[[], None]] = []
        data = _read_json(directory / "appearance.json")
        try:
            self.current = DragonAppearance.from_json(data).sanitized() if data else ISKRA
        except ValueError:
            self.current = ISKRA
        self.custom_presets: list[SavedPreset] = []
        for item in _read_json(directory / "presets.json") or []:
            try:
                self.custom_presets.append(SavedPreset(
                    title=str(item["title"]), id=str(item.get("id") or uuid.uuid4()).upper(),
                    appearance=DragonAppearance.from_json(item["appearance"]).sanitized()))
            except (KeyError, TypeError, ValueError):
                continue

    def on_change(self, listener: Callable[[], None]) -> None:
        self._listeners.append(listener)

    def _notify(self) -> None:
        for listener in list(self._listeners):
            listener()

    def save(self, appearance: DragonAppearance) -> None:
        """Zapisuje wygląd – smoczek na pulpicie zmienia się od razu."""
        self.current = appearance.sanitized()
        _write_json(self.dir / "appearance.json", self.current.to_json())
        self._notify()

    def _save_presets(self) -> None:
        _write_json(self.dir / "presets.json", [
            {"id": p.id, "title": p.title, "appearance": p.appearance.to_json()} for p in self.custom_presets])
        self._notify()

    def add_preset(self, appearance: DragonAppearance, title: str) -> None:
        clean = title.strip()
        self.custom_presets.append(SavedPreset(title=clean[:30] if clean else appearance.name,
                                               appearance=appearance.sanitized()))
        self._save_presets()

    def delete_preset(self, preset_id: str) -> None:
        self.custom_presets = [p for p in self.custom_presets if p.id != preset_id]
        self._save_presets()

    @staticmethod
    def export(appearance: DragonAppearance, path: Path) -> None:
        """Eksport jednego smoczka do pliku .json (do wymiany z innymi, także z Makiem)."""
        path.write_text(json.dumps(appearance.sanitized().to_json(), indent=2, ensure_ascii=False, sort_keys=True),
                        encoding="utf-8")

    @staticmethod
    def import_appearance(path: Path) -> DragonAppearance:
        """Import smoczka z pliku .json. Wartości są przycinane do bezpiecznych zakresów."""
        data = json.loads(path.read_text(encoding="utf-8"))
        return DragonAppearance.from_json(data).sanitized()
