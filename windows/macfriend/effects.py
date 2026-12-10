"""Drobne efekty (iskierki, dym, serduszka, śnieg, obłoczek) i pikselowy dymek z tekstem
(odpowiednik Effects/Particles.swift i Effects/SpeechBubble.swift)."""

from __future__ import annotations

import math
import random
import time
from dataclasses import dataclass, field

from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QFont, QFontMetricsF, QPainter, QPainterPath, QPen, QTextLayout, QTextOption

from .drawing import Painter, rgb
from .theme import FONT_SANS, PANEL, RED, TEXT


@dataclass
class Particle:
    kind: str  # spark | smoke | heart | snow | puff | confetti
    x: float  # start w przestrzeni projektowej (0…100)
    y: float
    dx: float
    dy: float
    size: float
    duration: float
    color: QColor
    end_scale: float = 1.0
    spin: float = 0.0
    born: float = field(default_factory=time.monotonic)


def _ease_out(t: float) -> float:
    return 1 - (1 - t) ** 2


class ParticleEmitter:
    MAX = 40

    def __init__(self) -> None:
        self.particles: list[Particle] = []

    def clear(self) -> None:
        self.particles.clear()

    @property
    def active(self) -> bool:
        return bool(self.particles)

    def emit(self, new: list[Particle]) -> None:
        self.particles.extend(new)
        if len(self.particles) > self.MAX:
            del self.particles[: len(self.particles) - self.MAX]

    def sparks(self, cx: float, cy: float, count: int = 5) -> None:
        colors = [rgb(1, 0.85, 0.3), rgb(1, 0.6, 0.25), QColor(Qt.white)]
        out = []
        for _ in range(count):
            angle = random.uniform(0, 2 * math.pi)
            reach = random.uniform(16, 28)
            out.append(Particle("spark", cx + math.cos(angle) * 8, cy + math.sin(angle) * 8 - 4,
                                math.cos(angle) * reach, math.sin(angle) * reach - 8, random.uniform(5, 8),
                                random.uniform(0.7, 1.1), random.choice(colors), 0.3, random.uniform(-90, 90)))
        self.emit(out)

    def smoke(self, x: float, y: float, to_left: bool, count: int = 3) -> None:
        """Kółeczka dymu wypuszczane po kolei z nosa."""
        now = time.monotonic()
        self.emit([Particle("smoke", x, y, (-1 if to_left else 1) * random.uniform(8, 16), -random.uniform(18, 28),
                            5 + i, 1.4, QColor(140, 140, 140), 2.2, born=now + 0.25 * i) for i in range(count)])

    def hearts(self, x: float, y: float, count: int = 1) -> None:
        self.emit([Particle("heart", x + random.uniform(-8, 8), y, random.uniform(-8, 8), -random.uniform(22, 30),
                            random.uniform(6, 8.5), 1.3, rgb(1, 0.42, 0.6), 1.2, random.uniform(-20, 20))
                   for _ in range(count)])

    def snow(self, count: int = 6) -> None:
        self.emit([Particle("snow", random.uniform(22, 78), random.uniform(-45, -25), random.uniform(-8, 8),
                            random.uniform(50, 62), random.uniform(4, 6), random.uniform(3.5, 5), QColor(Qt.white),
                            0.9, random.uniform(-120, 120)) for _ in range(count)])

    def confetti(self, count: int = 14) -> None:
        """Kolorowe konfetti spadające na smoczka (urodziny)."""
        colors = [rgb(1, 0.16, 0.24), rgb(1, 0.85, 0.3), rgb(0.35, 0.8, 1), rgb(0.55, 0.9, 0.45),
                  rgb(1, 0.55, 0.8), QColor(Qt.white)]
        self.emit([Particle("confetti", random.uniform(10, 90), random.uniform(-50, -20), random.uniform(-14, 14),
                            random.uniform(70, 95), random.uniform(3.5, 5.5), random.uniform(2.2, 3.4),
                            random.choice(colors), 0.9, random.uniform(-400, 400)) for _ in range(count)])

    def puff(self, x: float, y: float) -> None:
        self.emit([Particle("puff", x, y, math.cos(i / 7 * 2 * math.pi) * 22, math.sin(i / 7 * 2 * math.pi) * 16,
                            9, 0.6, QColor(Qt.white), 1.8) for i in range(7)])

    def paint(self, qp: QPainter, origin: QPointF, unit: float, now: float | None = None) -> None:
        """Rysuje cząsteczki; `origin` to lewy górny róg pola 100×100, `unit` = piksele na jednostkę."""
        now = time.monotonic() if now is None else now
        self.particles = [p for p in self.particles if now - p.born < p.duration + 0.05]
        qp.save()
        qp.setRenderHint(QPainter.Antialiasing)
        for p in self.particles:
            t = (now - p.born) / p.duration
            if t < 0:
                continue
            t = min(t, 1.0)
            move = t if p.kind in ("snow", "confetti") else _ease_out(t)
            alpha = 1 - t * t  # easeIn wygaszania
            scale = 1 + (p.end_scale - 1) * move
            x = origin.x() + (p.x + p.dx * move) * unit
            y = origin.y() + (p.y + p.dy * move) * unit
            s = p.size * unit * scale
            qp.save()
            qp.translate(x, y)
            qp.rotate(p.spin * move)
            qp.setOpacity(max(0.0, alpha))
            self._shape(qp, p, s, unit)
            qp.restore()
        qp.restore()

    @staticmethod
    def _shape(qp: QPainter, p: Particle, s: float, unit: float) -> None:
        r = s / 2
        if p.kind == "spark":
            k = r * 0.18
            path = QPainterPath(QPointF(0, -r))
            path.quadTo(QPointF(k, -k), QPointF(r, 0))
            path.quadTo(QPointF(k, k), QPointF(0, r))
            path.quadTo(QPointF(-k, k), QPointF(-r, 0))
            path.quadTo(QPointF(-k, -k), QPointF(0, -r))
            qp.fillPath(path, p.color)
        elif p.kind == "smoke":
            c = QColor(p.color)
            c.setAlphaF(0.75)
            qp.setPen(QPen(c, max(1.0, p.size * unit * 0.2)))
            qp.setBrush(Qt.NoBrush)
            qp.drawEllipse(QPointF(0, 0), r, r)
        elif p.kind == "heart":
            qp.fillPath(Painter.heart(r), p.color)
        elif p.kind == "snow":
            path = QPainterPath()
            for i in range(6):
                a = i * math.pi / 3
                path.moveTo(0, 0)
                path.lineTo(math.cos(a) * r, math.sin(a) * r)
                mx, my = math.cos(a) * r * 0.6, math.sin(a) * r * 0.6
                for side in (-1, 1):
                    b = a + side * math.pi / 4
                    path.moveTo(mx, my)
                    path.lineTo(mx + math.cos(b) * r * 0.3, my + math.sin(b) * r * 0.3)
            pen = QPen(QColor(0, 0, 0, 64), max(1.0, p.size * unit * 0.14) + 1, Qt.SolidLine, Qt.RoundCap)
            qp.strokePath(path, pen)
            pen = QPen(p.color, max(1.0, p.size * unit * 0.14), Qt.SolidLine, Qt.RoundCap)
            qp.strokePath(path, pen)
        elif p.kind == "confetti":
            qp.fillRect(QRectF(-r, -r * 0.55, s, s * 0.55), p.color)
        else:  # puff
            c = QColor(p.color)
            c.setAlphaF(0.85)
            qp.setPen(Qt.NoPen)
            qp.setBrush(c)
            qp.drawEllipse(QPointF(0, 0), r, r)


# ---------- dymek ----------

TAIL_HEIGHT = 8
STEP = 3  # wielkość jednego „piksela” ramki


def bubble_path(rect: QRectF) -> QPainterPath:
    """Prostokąt ze ściętymi „schodkowo” rogami i schodkowym ogonkiem – jak w grach 8-bit."""
    s = STEP
    top, left, right = rect.top(), rect.left(), rect.right()
    bottom = rect.bottom() - TAIL_HEIGHT
    tail_x = round(rect.center().x() / s) * s
    pts = [
        (left + 2 * s, top), (right - 2 * s, top), (right - 2 * s, top + s), (right - s, top + s),
        (right - s, top + 2 * s), (right, top + 2 * s),
        (right, bottom - 2 * s), (right - s, bottom - 2 * s), (right - s, bottom - s), (right - 2 * s, bottom - s),
        (right - 2 * s, bottom),
        (tail_x + 2 * s, bottom), (tail_x + 2 * s, bottom + s), (tail_x + s, bottom + s), (tail_x + s, rect.bottom()),
        (tail_x - s, rect.bottom()), (tail_x - s, bottom), (left + 2 * s, bottom),
        (left + 2 * s, bottom - s), (left + s, bottom - s), (left + s, bottom - 2 * s), (left, bottom - 2 * s),
        (left, top + 2 * s), (left + s, top + 2 * s), (left + s, top + s), (left + 2 * s, top + s),
    ]
    path = QPainterPath(QPointF(*pts[0]))
    for x, y in pts[1:]:
        path.lineTo(QPointF(x, y))
    path.closeSubpath()
    return path


def bubble_font() -> QFont:
    font = QFont(FONT_SANS)
    font.setPixelSize(13)
    font.setWeight(QFont.Medium)
    return font


def bubble_size(text: str, max_width: float) -> tuple[float, float, list[tuple[str, float]]]:
    """Wymiary dymka i ułożone linie tekstu (wyśrodkowane)."""
    font = bubble_font()
    metrics = QFontMetricsF(font)
    inner = max(40.0, max_width - 24)
    lines: list[tuple[str, float]] = []
    for paragraph in text.split("\n"):
        layout = QTextLayout(paragraph, font)
        option = QTextOption()
        option.setWrapMode(QTextOption.WordWrap)
        layout.setTextOption(option)
        layout.beginLayout()
        while True:
            line = layout.createLine()
            if not line.isValid():
                break
            line.setLineWidth(inner)
            part = paragraph[line.textStart(): line.textStart() + line.textLength()].rstrip()
            lines.append((part, metrics.horizontalAdvance(part)))
        layout.endLayout()
    width = max((w for _, w in lines), default=0) + 24
    line_height = metrics.height() + 1.5
    height = len(lines) * line_height + 16 + TAIL_HEIGHT
    return min(width, max_width), height, lines


def paint_bubble(qp: QPainter, text: str, bottom_center: QPointF, max_width: float, appear: float = 1.0) -> None:
    """Rysuje dymek; `appear` (0…1) to postęp pojawiania się (skala od dołu i przezroczystość)."""
    width, height, lines = bubble_size(text, max_width)
    rect = QRectF(bottom_center.x() - width / 2, bottom_center.y() - height, width, height)
    rect = QRectF(round(rect.x()), round(rect.y()), round(rect.width()), round(rect.height()))
    qp.save()
    qp.setRenderHint(QPainter.Antialiasing, False)
    scale = 0.5 + 0.5 * appear
    qp.translate(bottom_center)
    qp.scale(scale, scale)
    qp.translate(-bottom_center)
    qp.setOpacity(appear)
    shape = bubble_path(rect)
    qp.fillPath(shape.translated(3, 3), QColor(0, 0, 0, 90))
    qp.fillPath(shape, QColor(PANEL))
    pen = QPen(QColor(RED), 2)
    pen.setJoinStyle(Qt.MiterJoin)
    pen.setCapStyle(Qt.SquareCap)
    qp.strokePath(shape, pen)
    qp.setRenderHint(QPainter.TextAntialiasing)
    qp.setFont(bubble_font())
    qp.setPen(QColor(TEXT))
    metrics = QFontMetricsF(bubble_font())
    line_height = metrics.height() + 1.5
    y = rect.top() + 8 + metrics.ascent()
    for line, w in lines:
        qp.drawText(QPointF(rect.center().x() - w / 2, y), line)
        y += line_height
    qp.restore()
