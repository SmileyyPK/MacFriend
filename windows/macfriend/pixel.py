"""Smoczek na pulpicie w stylu pixel art (odpowiednik PixelArt.swift i DragonPuppet.swift).

Każda część jest rysowana tym samym kodem co w edytorze, ale w bardzo małej rozdzielczości
(52 piksele na szerokość płótna), a potem „czyszczona”: piksel jest albo pełny, albo
przezroczysty, kolory są ograniczone do kilku poziomów, a wokół kształtu powstaje kontur.
Na ekranie obrazki są powiększane bez wygładzania, więc piksele są ostre i kwadratowe.
Animacje przeskakują o całe „piksele” (dwie klatki na zmianę), jak w starych grach.
"""

from __future__ import annotations

import math
import random
import time
from typing import Callable, Optional

import numpy as np

from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QFont, QImage, QPainter, QTransform

from .appearance import DragonAppearance, SeasonalExtras
from .drawing import Geometry, Painter, Pose, feet_centers

GRID_WIDTH = 52  # ile „pikseli” mieści się na szerokość płótna
ALPHA_THRESHOLD = 110  # od jakiej nieprzezroczystości (0–255) piksel uznajemy za pełny
COLOR_LEVELS = 7  # ile poziomów na kanał koloru
OUTLINE_DARKENING = 0.32  # jak mocno przyciemniamy kolor sąsiada, żeby dostać kontur

# Płótno części: pole projektowe 100×100 plus margines na rogi i ogon.
MARGIN_X = 15
MARGIN_TOP = 15
DESIGN_W = 100 + 2 * MARGIN_X
DESIGN_H = 100 + MARGIN_TOP
GRID_HEIGHT = round(DESIGN_H * GRID_WIDTH / DESIGN_W)
WIDTH_FACTOR = DESIGN_W / 100
HEIGHT_FACTOR = DESIGN_H / 100


def pixelate(image: QImage, outline: bool = True) -> QImage:
    """Twarde krawędzie, mniej kolorów i kontur grubości jednego piksela."""
    src = image.convertToFormat(QImage.Format_ARGB32)  # bez przemnożenia przez alfę
    w, h = src.width(), src.height()
    raw = np.frombuffer(src.constBits(), dtype=np.uint8, count=src.bytesPerLine() * h)
    pixels = raw.reshape(h, src.bytesPerLine())[:, : w * 4].reshape(h, w, 4)  # B, G, R, A

    solid = pixels[:, :, 3] >= ALPHA_THRESHOLD
    out = np.zeros((h, w, 4), dtype=np.uint8)
    levels = np.floor(pixels[:, :, :3].astype(np.float32) / 255 * COLOR_LEVELS + 0.5)  # jak .rounded() w Swifcie
    out[:, :, :3] = np.where(solid[:, :, None], (levels / COLOR_LEVELS * 255).astype(np.uint8), 0)
    out[:, :, 3] = np.where(solid, 255, 0)

    if outline:
        # Pusty piksel obok pełnego dostaje przyciemniony kolor pierwszego pełnego sąsiada
        # (kolejność jak w Swifcie: prawo, lewo, dół, góra).
        edge = np.zeros((h, w), dtype=bool)
        edge_color = np.zeros((h, w, 3), dtype=np.uint8)
        darker = (out[:, :, :3].astype(np.float32) * OUTLINE_DARKENING).astype(np.uint8)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            neighbour = np.zeros((h, w), dtype=bool)
            shade = np.zeros((h, w, 3), dtype=np.uint8)
            ys = slice(max(0, -dy), h - max(0, dy))
            xs = slice(max(0, -dx), w - max(0, dx))
            ys_n = slice(max(0, dy), h - max(0, -dy))
            xs_n = slice(max(0, dx), w - max(0, -dx))
            neighbour[ys, xs] = solid[ys_n, xs_n]
            shade[ys, xs] = darker[ys_n, xs_n]
            take = neighbour & ~solid & ~edge
            edge_color[take] = shade[take]
            edge |= take
        out[edge, :3] = edge_color[edge]
        out[edge, 3] = 255

    data = np.ascontiguousarray(out).tobytes()
    return QImage(data, w, h, w * 4, QImage.Format_ARGB32).copy()  # własna kopia pamięci


def render_part(draw: Callable[[Painter], None]) -> QImage:
    """Jedna część jako pixel art (płótno GRID_WIDTH × GRID_HEIGHT)."""
    image = QImage(GRID_WIDTH, GRID_HEIGHT, QImage.Format_ARGB32_Premultiplied)
    image.fill(Qt.transparent)
    qp = QPainter(image)
    qp.setRenderHint(QPainter.Antialiasing)
    u = GRID_WIDTH / DESIGN_W
    qp.scale(u, u)
    qp.translate(MARGIN_X, MARGIN_TOP)
    draw(Painter(qp))
    qp.end()
    return pixelate(image)


def compose(layers: list[QImage]) -> QImage:
    out = QImage(GRID_WIDTH, GRID_HEIGHT, QImage.Format_ARGB32_Premultiplied)
    out.fill(Qt.transparent)
    qp = QPainter(out)
    for layer in layers:
        qp.drawImage(0, 0, layer)
    qp.end()
    return out


def full_dragon(a: DragonAppearance, extras: SeasonalExtras, mood: str = "normal") -> QImage:
    """Cały smoczek w spoczynku, złożony z części tak jak na pulpicie (podgląd w edytorze)."""
    g = Geometry(a)
    pose = Pose(mood=mood)
    left, right = feet_centers(pose)

    def front(p: Painter) -> None:
        p.draw_headwear(g, extras)
        if a.glasses or extras.sunglasses:
            p.draw_glasses(g, extras.sunglasses)

    def head(p: Painter) -> None:
        if a.scarf or extras.winter_outfit:
            p.draw_scarf(g, extras.winter_outfit and not a.scarf)
        p.draw_head(g, mood)

    parts = [
        lambda p: (p.draw_tail_body(g), p.draw_tail_tip(g)),
        lambda p: p.draw_wing(g, True),
        lambda p: p.draw_wing(g, False),
        lambda p: (p.draw_horns(g), p.draw_body(g, pose.arms_up)),
        lambda p: p.draw_foot(g, left, False),
        lambda p: p.draw_foot(g, right, False),
        head,
        lambda p: p.draw_eyes(g, mood, False),
        front,
    ]
    return compose([render_part(d) for d in parts])


def _ease_out(t: float) -> float:
    return 1 - (1 - t) * (1 - t)


def _ease_in(t: float) -> float:
    return t * t


def _ease_in_out(t: float) -> float:
    return 3 * t * t - 2 * t * t * t


class PixelDragon:
    """Smoczek z warstw (część = mały obrazek). Przerysowuje części tylko po zmianie wyglądu
    albo nastroju; ruch to przesunięcia całych pikseli liczone z zegara."""

    def __init__(self) -> None:
        self._appearance: Optional[DragonAppearance] = None
        self._extras: Optional[SeasonalExtras] = None
        self._mood: Optional[str] = None
        self._arms_up: Optional[bool] = None
        self._sitting: Optional[bool] = None
        self.parts: dict[str, Optional[QImage]] = {}
        self._hop_start = -10.0
        self._hop_height = 14.0
        self._landing_start = -10.0
        self._landing_strength = 0.0
        self.eyes_closed = False
        self._next_blink = time.monotonic() + random.uniform(2, 6)
        self._blink_until = 0.0

    # ---------- części ----------

    def update(self, a: DragonAppearance, extras: SeasonalExtras, pose: Pose) -> None:
        g = Geometry(a)
        if a != self._appearance or extras != self._extras:
            self._appearance, self._extras = a, extras
            self._mood = self._arms_up = self._sitting = None
            tip_is_flame = a.tailTip == "flame"

            def tail(p: Painter) -> None:
                p.draw_tail_body(g)
                if not tip_is_flame:
                    p.draw_tail_tip(g)

            def front(p: Painter) -> None:
                p.draw_headwear(g, extras)
                if a.glasses or extras.sunglasses:
                    p.draw_glasses(g, extras.sunglasses)

            self.parts["tail"] = render_part(tail)
            self.parts["flame"] = render_part(lambda p: p.draw_tail_tip(g)) if tip_is_flame else None
            self.parts["left_wing"] = render_part(lambda p: p.draw_wing(g, True))
            self.parts["right_wing"] = render_part(lambda p: p.draw_wing(g, False))
            self.parts["front"] = render_part(front)

        if pose.arms_up != self._arms_up:
            self._arms_up = pose.arms_up
            self.parts["torso"] = render_part(lambda p: (p.draw_horns(g), p.draw_body(g, pose.arms_up)))

        if pose.sitting != self._sitting:
            self._sitting = pose.sitting
            base = Pose(sitting=pose.sitting)
            left, right = feet_centers(base)
            self.parts["left_foot"] = render_part(lambda p: p.draw_foot(g, left, pose.sitting))
            self.parts["right_foot"] = render_part(lambda p: p.draw_foot(g, right, pose.sitting))

        if pose.mood != self._mood:
            self._mood = pose.mood
            mood = pose.mood

            def head(p: Painter) -> None:
                if a.scarf or extras.winter_outfit:
                    p.draw_scarf(g, extras.winter_outfit and not a.scarf)
                p.draw_head(g, mood)
            self.parts["head"] = render_part(head)
            self.parts["eyes_open"] = render_part(lambda p: p.draw_eyes(g, mood, False))
            self.parts["eyes_closed"] = render_part(lambda p: p.draw_eyes(g, mood, True))
            self.eyes_closed = False

    # ---------- jednorazowe animacje ----------

    def play_hop(self, height: float = 14) -> None:
        self._hop_start = time.monotonic()
        self._hop_height = height

    def play_landing(self, strength: float) -> None:
        self._landing_start = time.monotonic()
        self._landing_strength = min(1.0, max(0.0, strength))

    def busy(self, now: float) -> bool:
        """Czy trwa animacja jednorazowa (wtedy okno odświeża się częściej)."""
        return now - self._hop_start < 0.4 or now - self._landing_start < 0.45 or now < self._blink_until

    def _hop_offset(self, now: float) -> float:
        t = (now - self._hop_start) / 0.38
        if not 0 <= t < 1:
            return 0.0
        return self._hop_height * (_ease_out(t / 0.53) if t < 0.53 else 1 - _ease_in((t - 0.53) / 0.47))

    def _landing_scale(self, now: float) -> tuple[float, float]:
        t = (now - self._landing_start) / 0.42
        if not 0 <= t < 1:
            return 1.0, 1.0
        s = 0.22 * self._landing_strength
        keys = [(0, 1.0, 1.0), (0.18, 1 + 0.7 * s, 1 - s), (0.55, 1 - 0.15 * s, 1 + 0.12 * s), (1, 1.0, 1.0)]
        for (t0, x0, y0), (t1, x1, y1) in zip(keys, keys[1:]):
            if t <= t1:
                k = (t - t0) / (t1 - t0)
                k = _ease_out(k) if t0 == 0 else _ease_in_out(k)
                return x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
        return 1.0, 1.0

    def _update_blink(self, now: float, mood: str) -> None:
        if now >= self._next_blink:
            if mood in ("normal", "sleepy", "surprised"):
                self._blink_until = now + 0.14
            self._next_blink = now + random.uniform(2, 6)
        self.eyes_closed = now < self._blink_until

    # ---------- rysowanie ----------

    def paint(self, qp: QPainter, origin: QPointF, size: float, pose: Pose, lively: bool,
              now: Optional[float] = None) -> None:
        """Rysuje smoczka; `origin` to lewy górny róg płótna (DESIGN_W × DESIGN_H × size/100)."""
        if not self.parts:
            return
        now = time.monotonic() if now is None else now
        self._update_blink(now, pose.mood)
        k = size / 100  # punkty ekranu na jednostkę projektową
        cw, ch = DESIGN_W * k, DESIGN_H * k
        pixel = cw / GRID_WIDTH

        def snap(v: float) -> float:
            return round(v / pixel) * pixel if pixel > 0 else v

        def at(x: float, y: float) -> QPointF:  # punkt projektowy → płótno
            return QPointF((MARGIN_X + x) * k, (MARGIN_TOP + y) * k)

        def steps(first: float, second: float, half: float) -> float:
            return first if (now % (half * 2)) < half else second

        sleeping = pose.mood == "sleeping"
        fast = pose.held or pose.airborne or pose.mood == "happy"
        calm = not pose.walking and not pose.airborne and not pose.held

        qp.save()
        qp.setRenderHint(QPainter.SmoothPixmapTransform, False)
        qp.translate(origin)

        bottom = at(50, 100)
        # poza: podskok kroku (całe piksele) → siedzenie → lustro
        t = QTransform()
        if pose.facing_left:
            t = QTransform().translate(bottom.x(), 0).scale(-1, 1).translate(-bottom.x(), 0) * t
        if pose.sitting:
            t = QTransform().translate(bottom.x(), bottom.y()).scale(1.03, 0.95).translate(-bottom.x(), -bottom.y()) * t
        bob = snap(abs(math.sin(pose.walk_phase)) * 2.4 * k) if pose.walking else 0
        t = QTransform().translate(0, -bob) * t
        # podskok i przysiad przy lądowaniu
        sx, sy = self._landing_scale(now)
        t = QTransform().translate(bottom.x(), bottom.y()).scale(sx, sy).translate(-bottom.x(), -bottom.y()) * t
        t = QTransform().translate(0, -self._hop_offset(now) * k) * t
        # oddech: jeden piksel w górę i w dół
        if lively and calm:
            t = QTransform().translate(0, -steps(0, pixel, 1.4 if sleeping else 0.9)) * t
        qp.setTransform(t, True)

        rect = QRectF(0, 0, cw, ch)

        def draw(name: str, dx: float = 0, dy: float = 0, scale_about: Optional[QPointF] = None,
                 factor: float = 1) -> None:
            image = self.parts.get(name)
            if image is None:
                return
            qp.save()
            if scale_about is not None and factor != 1:
                qp.translate(scale_about)
                qp.scale(factor, factor)
                qp.translate(-scale_about)
            qp.translate(dx, dy)
            qp.drawImage(rect, image)
            qp.restore()

        a = self._appearance
        g = Geometry(a) if a else None
        wing_dy = -steps(0, pixel, 0.12 if fast else 0.6) if lively and not sleeping else 0
        draw("tail")
        if g is not None:
            draw("flame", scale_about=at(g.tail_end.x(), g.tail_end.y()),
                 factor=steps(1, 1.15, 0.25) if lively else 1)
        draw("left_wing", dy=wing_dy)
        draw("right_wing", dy=wing_dy)
        draw("torso")

        lx = ly = rx = ry = 0.0
        if pose.walking and not pose.sitting:
            s, c = math.sin(pose.walk_phase), math.cos(pose.walk_phase)
            lx, ly = c * 1.5, -max(0, s) * 3.2
            rx, ry = -c * 1.5, -max(0, -s) * 3.2
        if pose.held:
            ly += 1.5
            ry += 1.5
        left_kick = right_kick = 0.0
        if pose.held and lively:
            left_kick = steps(0, pixel, 0.15)
            right_kick = steps(pixel, 0, 0.15)
        draw("left_foot", snap(lx * k), snap(ly * k) + left_kick)
        draw("right_foot", snap(rx * k), snap(ry * k) + right_kick)
        draw("head")
        draw("eyes_closed" if self.eyes_closed else "eyes_open")
        draw("front")
        qp.restore()

        if sleeping and g is not None:
            self._paint_zzz(qp, origin, k, g, pose.facing_left, lively, now)

    def _paint_zzz(self, qp: QPainter, origin: QPointF, k: float, g: Geometry, facing_left: bool,
                   lively: bool, now: float) -> None:
        """„z z z” nad głową – trzy litery unoszące się na zmianę."""
        start = g.head(15, -18)
        sx = 100 - start.x() if facing_left else start.x()
        base = QPointF(origin.x() + (MARGIN_X + sx) * k, origin.y() + (MARGIN_TOP + start.y()) * k)
        drift_x, drift_y = (-18 if facing_left else 18) * k, -28 * k
        cycle = 2.7
        qp.save()
        qp.setRenderHint(QPainter.TextAntialiasing)
        for index in range(3):
            if lively:
                phase = ((now - index * 0.9) % cycle) / cycle
                eased = _ease_out(phase)
                alpha = phase / 0.12 if phase < 0.12 else 1 - (phase - 0.12) / 0.88
                alpha *= 0.95
            else:
                eased, alpha = index / 3, 0.9
            font = QFont("Arial Black")
            font.setPixelSize(max(9, round((8 + index * 2.5) * k)))
            font.setWeight(QFont.Black)
            qp.setFont(font)
            x = base.x() + drift_x * eased
            y = base.y() + drift_y * eased
            white = QColor(255, 255, 255, int(255 * alpha))
            gray = QColor(77, 77, 77, int(255 * alpha))
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                qp.setPen(white)
                qp.drawText(QPointF(x + ox, y + oy), "z")
            qp.setPen(gray)
            qp.drawText(QPointF(x, y), "z")
        qp.restore()
