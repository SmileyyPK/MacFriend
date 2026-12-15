"""Pełny opis wyglądu smoczka (odpowiednik DragonAppearance.swift).

Format JSON jest taki sam jak w wersji na Maca (klucze camelCase, kolory jako {r, g, b, a}),
więc smoczka wyeksportowanego na Macu da się wczytać na Windowsie i odwrotnie.
"""

from __future__ import annotations

import colorsys
import math
import random
from dataclasses import dataclass, field, fields, replace
from typing import Any


@dataclass(frozen=True)
class RGBA:
    r: float
    g: float
    b: float
    a: float = 1.0

    @classmethod
    def hex(cls, value: int) -> "RGBA":
        return cls(((value >> 16) & 0xFF) / 255, ((value >> 8) & 0xFF) / 255, (value & 0xFF) / 255)

    @classmethod
    def hsb(cls, hue: float, saturation: float, brightness: float) -> "RGBA":
        r, g, b = colorsys.hsv_to_rgb(hue % 1.0, saturation, brightness)
        return cls(r, g, b)

    def shaded(self, amount: float) -> "RGBA":
        """Rozjaśnia (wartości dodatnie) albo przyciemnia (ujemne)."""
        return self.mixed(WHITE, amount) if amount >= 0 else self.mixed(BLACK, -amount)

    def mixed(self, other: "RGBA", t: float) -> "RGBA":
        return RGBA(self.r + (other.r - self.r) * t, self.g + (other.g - self.g) * t,
                    self.b + (other.b - self.b) * t, self.a)

    def clamped(self) -> "RGBA":
        def c(x: float) -> float:
            return min(max(x, 0.0), 1.0) if isinstance(x, (int, float)) and math.isfinite(x) else 0.5
        return RGBA(c(self.r), c(self.g), c(self.b), c(self.a))

    def to_hex(self) -> str:
        def byte(x: float) -> int:
            return int(round(min(max(x, 0), 1) * 255))
        return f"#{byte(self.r):02X}{byte(self.g):02X}{byte(self.b):02X}"

    def to_json(self) -> dict:
        return {"r": self.r, "g": self.g, "b": self.b, "a": self.a}

    @classmethod
    def from_json(cls, data: Any) -> "RGBA":
        if not isinstance(data, dict):
            raise ValueError("kolor")
        return cls(float(data["r"]), float(data["g"]), float(data["b"]), float(data.get("a", 1)))


WHITE = RGBA(1, 1, 1)
BLACK = RGBA(0, 0, 0)

HORN_STYLES = {"none": ("Brak", "None"), "short": ("Krótkie", "Short"), "curled": ("Zakręcone", "Curled"),
               "unicorn": ("Jednorożec", "Unicorn")}  # tytuły (pl, en)
TAIL_TIPS = {"flame": ("Płomyk", "Flame"), "heart": ("Serduszko", "Heart"), "ball": ("Kulka", "Ball"),
             "arrow": ("Grot", "Arrow")}

# Dozwolone zakresy suwaków (używane też do „oczyszczania” importowanych plików).
RANGES = {
    "size": (0.7, 1.3),
    "plumpness": (0.8, 1.3),
    "headSize": (0.85, 1.2),
    "eyeSize": (0.7, 1.4),
    "wingSize": (0.6, 1.5),
    "tailLength": (0.6, 1.5),
    "hornLength": (0.6, 1.6),
}

COLOR_FIELDS = ("bodyColor", "bellyColor", "wingColor", "hornColor", "eyeColor", "flameColor",
                "scarfColor", "hatColor", "bowColor", "glassesColor", "crownColor")
BOOL_FIELDS = ("blush", "freckles", "bellyStripes", "fangs", "scarf", "hat", "bow", "glasses", "crown")


@dataclass(frozen=True)
class DragonAppearance:
    """Domyślne wartości = smoczek „Spark”."""
    name: str = "Spark"

    bodyColor: RGBA = RGBA.hex(0xF4A259)
    bellyColor: RGBA = RGBA.hex(0xFCE8C8)
    wingColor: RGBA = RGBA.hex(0xF9B58C)
    hornColor: RGBA = RGBA.hex(0xFFF4DC)
    eyeColor: RGBA = RGBA.hex(0x3A2316)
    flameColor: RGBA = RGBA.hex(0xFF7A2F)

    size: float = 1.0
    plumpness: float = 1.0
    headSize: float = 1.0
    eyeSize: float = 1.0
    wingSize: float = 1.0
    tailLength: float = 1.0

    hornStyle: str = "short"
    hornLength: float = 1.0
    tailTip: str = "flame"

    blush: bool = True
    freckles: bool = True
    bellyStripes: bool = True
    fangs: bool = False

    scarf: bool = False
    scarfColor: RGBA = RGBA.hex(0x4F8FD9)
    hat: bool = False
    hatColor: RGBA = RGBA.hex(0x6DBF7A)
    bow: bool = False
    bowColor: RGBA = RGBA.hex(0xFF7FB0)
    glasses: bool = False
    glassesColor: RGBA = RGBA.hex(0x3B3B46)
    crown: bool = False
    crownColor: RGBA = RGBA.hex(0xF5C542)

    def with_(self, **changes) -> "DragonAppearance":
        return replace(self, **changes)

    def sanitized(self) -> "DragonAppearance":
        """Kopia z wartościami w bezpiecznych zakresach (np. po imporcie z pliku)."""
        changes: dict[str, Any] = {}
        name = str(self.name).strip()[:24]
        changes["name"] = name or "Dragon"
        for key, (low, high) in RANGES.items():
            x = getattr(self, key)
            changes[key] = min(max(float(x), low), high) if isinstance(x, (int, float)) and math.isfinite(x) else 1.0
        for key in COLOR_FIELDS:
            changes[key] = getattr(self, key).clamped()
        if self.hornStyle not in HORN_STYLES:
            changes["hornStyle"] = "short"
        if self.tailTip not in TAIL_TIPS:
            changes["tailTip"] = "flame"
        return replace(self, **changes)

    # ---------- JSON ----------

    def to_json(self) -> dict:
        data: dict[str, Any] = {}
        for f in fields(self):
            value = getattr(self, f.name)
            data[f.name] = value.to_json() if isinstance(value, RGBA) else value
        return data

    @classmethod
    def from_json(cls, data: Any) -> "DragonAppearance":
        """Brakujące albo zepsute pola (np. w pliku ze starszej wersji) dostają wartości domyślne."""
        if not isinstance(data, dict):
            raise ValueError("To nie jest plik smoczka")
        base = cls()
        changes: dict[str, Any] = {}
        for f in fields(cls):
            if f.name not in data:
                continue
            raw = data[f.name]
            default = getattr(base, f.name)
            try:
                if isinstance(default, RGBA):
                    changes[f.name] = RGBA.from_json(raw)
                elif isinstance(default, bool):
                    if isinstance(raw, bool):
                        changes[f.name] = raw
                elif isinstance(default, float):
                    if isinstance(raw, (int, float)) and not isinstance(raw, bool):
                        changes[f.name] = float(raw)
                elif isinstance(default, str):
                    if isinstance(raw, str):
                        changes[f.name] = raw
            except (KeyError, TypeError, ValueError):
                pass
        return replace(base, **changes)

    # ---------- losowanie ----------

    @classmethod
    def random(cls, keeping_name: str) -> "DragonAppearance":
        """Ładna, spójna kolorystycznie kombinacja. Imię zostaje bez zmian."""
        u = random.uniform
        hue = random.random()
        saturation = u(0.35, 0.6)
        brightness = u(0.78, 0.95)
        changes: dict[str, Any] = dict(
            name=keeping_name,
            bodyColor=RGBA.hsb(hue, saturation, brightness),
            bellyColor=RGBA.hsb(hue + 0.03, u(0.08, 0.18), 0.99),
            wingColor=RGBA.hsb(hue + u(-0.07, 0.07), saturation * 0.7, min(1, brightness + 0.06)),
            hornColor=random.choice([RGBA.hex(0xFFF4DC), RGBA.hex(0xFFFBEA), RGBA.hex(0xFFEFF4), RGBA.hex(0xF6E7C1)]),
            eyeColor=random.choice([RGBA.hex(0x3A2316), RGBA.hex(0x1F2A44), RGBA.hex(0x2A1D3C), RGBA.hex(0x1F2329)]),
            flameColor=random.choice([RGBA.hex(0xFF7A2F), RGBA.hex(0xFF6FA8), RGBA.hex(0x5EC4F0),
                                      RGBA.hex(0xB07CFF), RGBA.hex(0xFFC93C)]),
            plumpness=u(0.9, 1.2), headSize=u(0.92, 1.12), eyeSize=u(0.9, 1.25),
            wingSize=u(0.8, 1.3), tailLength=u(0.8, 1.3), hornLength=u(0.7, 1.3),
            hornStyle=random.choices(["short", "curled", "unicorn", "none"], weights=[45, 25, 15, 15])[0],
            tailTip=random.choice(list(TAIL_TIPS)),
            blush=random.random() < 0.85, freckles=random.random() < 0.5,
            bellyStripes=random.random() < 0.7, fangs=random.random() < 0.25,
        )
        # Najwyżej jeden dodatek, w kolorze dopełniającym.
        accent = RGBA.hsb(hue + 0.5, 0.55, 0.85)
        pick = random.randrange(9)
        if pick == 0:
            changes.update(scarf=True, scarfColor=accent)
        elif pick == 1:
            changes.update(hat=True, hatColor=accent)
        elif pick == 2:
            changes.update(bow=True, bowColor=accent)
        elif pick == 3:
            changes.update(glasses=True)
        elif pick == 4:
            changes.update(crown=True)
        return replace(cls(), **changes)


# ---------- presety ----------

SPARK = DragonAppearance()

MINT = DragonAppearance(
    name="Mint", bodyColor=RGBA.hex(0x8ED8B5), bellyColor=RGBA.hex(0xEAFBF2), wingColor=RGBA.hex(0xBDEBD6),
    hornColor=RGBA.hex(0xFFFBEA), eyeColor=RGBA.hex(0x23413A), flameColor=RGBA.hex(0x5EC4F0),
    hornStyle="short", hornLength=0.65, plumpness=1.12, freckles=False)

BERRY = DragonAppearance(
    name="Berry", bodyColor=RGBA.hex(0x9F86D6), bellyColor=RGBA.hex(0xF0E8FF), wingColor=RGBA.hex(0xC9B6F0),
    hornColor=RGBA.hex(0xFFF0F6), eyeColor=RGBA.hex(0x2A1D3C), flameColor=RGBA.hex(0xFF6FA8),
    tailTip="heart", hornLength=0.9, eyeSize=1.12, bow=True, bowColor=RGBA.hex(0xFF8DBF))

ASH = DragonAppearance(
    name="Ash", bodyColor=RGBA.hex(0x9EA3AB), bellyColor=RGBA.hex(0xE7E9EC), wingColor=RGBA.hex(0xC5C9CF),
    hornColor=RGBA.hex(0xEFE6D2), eyeColor=RGBA.hex(0x1F2329), flameColor=RGBA.hex(0xFFB13B),
    hornStyle="curled", tailTip="arrow", headSize=0.95, plumpness=0.95, freckles=False, fangs=True,
    scarf=True, scarfColor=RGBA.hex(0x5B7DB1))

BUILT_IN_PRESETS = [SPARK, MINT, BERRY, ASH]


@dataclass(frozen=True)
class SeasonalExtras:
    """Dodatki sezonowe nakładane na smoczka niezależnie od edytora wyglądu."""
    winter_outfit: bool = False  # szalik i czapka z pomponem (oraz czasem płatki śniegu)
    flower: bool = False  # kwiatek przy różku
    sunglasses: bool = False  # okularki przeciwsłoneczne
    leaf: bool = False  # listek na głowie
    nightcap: bool = False  # od północy do rana: szlafmyca w paski (piżamka)
    party_hat: bool = False  # urodziny użytkownika: czapeczka imprezowa

    def merged(self, other: "SeasonalExtras") -> "SeasonalExtras":
        """Dodatki sezonowe razem z dodatkami od zdarzeń (piżamka, urodziny)."""
        return replace(self, nightcap=self.nightcap or other.nightcap, party_hat=self.party_hat or other.party_hat)


NO_EXTRAS = SeasonalExtras()


# Polskie imiona wbudowanych smoczków sprzed wersji 1.8.0 i ich angielskie odpowiedniki.
LEGACY_NAMES = {"Iskra": "Spark", "Mięta": "Mint", "Jagódka": "Berry", "Popiołek": "Ash"}


def with_english_name(appearance: DragonAppearance) -> DragonAppearance:
    """Kopia z angielskim imieniem, gdy zapisany smoczek nosi jeszcze dawne imię wbudowanego presetu."""
    english = LEGACY_NAMES.get(appearance.name)
    return appearance.with_(name=english) if english else appearance
