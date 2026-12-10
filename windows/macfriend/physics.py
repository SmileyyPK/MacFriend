"""Grawitacja, podłoga, ściany ekranu i lądowanie na oknach (odpowiednik PetPhysics.swift).

Współrzędne jak w Qt: początek w lewym GÓRNYM rogu, oś Y w dół. Pozycja smoczka (`foot`)
to punkt między stopami. Podłoga = dolna krawędź obszaru roboczego (nad paskiem zadań).
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

GRAVITY = 2300.0  # px/s² (kreskówkowo „miękkie”)


@dataclass(frozen=True)
class Rect:
    left: float
    top: float
    width: float
    height: float

    @property
    def right(self) -> float:
        return self.left + self.width

    @property
    def bottom(self) -> float:
        return self.top + self.height

    def contains(self, x: float, y: float) -> bool:
        return self.left <= x < self.right and self.top <= y < self.bottom


@dataclass(frozen=True)
class Bounds:
    screen: Rect
    visible: Rect  # bez paska zadań
    min_x: float
    max_x: float
    floor: float  # największe Y stóp (dół obszaru roboczego)
    ceiling: float  # najmniejsze Y stóp, przy którym cały smoczek mieści się na ekranie


def bounds(screen: Rect, visible: Rect, size: float) -> Bounds:
    half = size * 0.32
    return Bounds(screen=screen, visible=visible,
                  min_x=visible.left + half,
                  max_x=max(visible.left + half, visible.right - half),
                  floor=visible.bottom,
                  ceiling=min(visible.bottom, visible.top + size * 0.98))


@dataclass(frozen=True)
class Perch:
    """Górna krawędź okna, na której smoczek może usiąść."""
    window_id: int
    frame: Rect
    min_x: float  # widoczny (niezasłonięty) odcinek górnej krawędzi
    max_x: float

    @property
    def top(self) -> float:
        return self.frame.top


@dataclass
class AirState:
    x: float
    y: float
    vx: float
    vy: float  # dodatnia = w dół
    bounced: bool = False


@dataclass
class StepResult:
    kind: str  # "flying" | "bounced" | "landed" | "perch"
    impact: float = 0.0
    perch: Optional[Perch] = None


def clamp(value: float, low: float, high: float) -> float:
    return min(max(value, low), high)


def step(s: AirState, dt: float, b: Bounds, perches: list[Perch], ignoring: Optional[int], size: float) -> StepResult:
    """Jeden krok symulacji spadania albo rzutu."""
    previous_y = s.y
    s.vy += GRAVITY * dt
    s.vx *= 0.6 ** dt  # lekki opór powietrza
    s.x += s.vx * dt
    s.y += s.vy * dt

    # Ściany ekranu – miękkie odbicie.
    if s.x < b.min_x:
        s.x, s.vx = b.min_x, abs(s.vx) * 0.4
    if s.x > b.max_x:
        s.x, s.vx = b.max_x, -abs(s.vx) * 0.4
    if s.y < b.ceiling:
        s.y, s.vy = b.ceiling, max(0.0, s.vy)

    # Lądowanie na górnej krawędzi okna (tylko gdy spada i przecina krawędź).
    if s.vy > 0:
        for perch in perches:
            if perch.window_id == ignoring:
                continue
            if (previous_y <= perch.top + 0.5 and s.y >= perch.top
                    and perch.min_x + size * 0.2 <= s.x <= perch.max_x - size * 0.2
                    and perch.top - size * 0.98 >= b.visible.top):
                impact = s.vy
                s.y = perch.top
                return StepResult("perch", impact, perch)

    # Podłoga: jedno miękkie odbicie przy mocnym uderzeniu, potem lądowanie.
    if s.y >= b.floor:
        s.y = b.floor
        impact = s.vy
        if not s.bounced and impact > 650:
            s.bounced = True
            s.vy = -impact * 0.28
            s.vx *= 0.6
            return StepResult("bounced", impact)
        return StepResult("landed", impact)
    return StepResult("flying")


def jump_velocity(ax: float, ay: float, bx: float, by: float, duration: float) -> tuple[float, float]:
    """Prędkość początkowa skoku po paraboli z A do B w czasie `duration`."""
    t = duration
    return (bx - ax) / t, (by - ay - 0.5 * GRAVITY * t * t) / t


def subtract(cut: tuple[float, float], segment: tuple[float, float]) -> list[tuple[float, float]]:
    """Odcinek `segment` bez części zasłoniętej przez `cut`."""
    if cut[1] < segment[0] or cut[0] > segment[1]:
        return [segment]
    out = []
    if cut[0] > segment[0]:
        out.append((segment[0], cut[0]))
    if cut[1] < segment[1]:
        out.append((cut[1], segment[1]))
    return out


def perches_from_windows(windows: list[tuple[int, Rect]], minimum_width: float = 80) -> list[Perch]:
    """Okna od najbliższego użytkownikowi; zwraca widoczne fragmenty ich górnych krawędzi."""
    covering: list[Rect] = []
    result: list[Perch] = []
    for window_id, frame in windows:
        edge = frame.top
        if frame.width >= 120 and frame.height >= 60:
            segments = [(frame.left, frame.right)]
            for cover in covering:
                if cover.top < edge - 1 and cover.bottom > edge + 1:
                    segments = [part for seg in segments for part in subtract((cover.left, cover.right), seg)]
            if segments:
                widest = max(segments, key=lambda s: s[1] - s[0])
                if widest[1] - widest[0] >= minimum_width:
                    result.append(Perch(window_id, frame, widest[0], widest[1]))
        covering.append(frame)
    return result
