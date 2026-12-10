"""Rysunek smoczka: kształty części i malowanie (odpowiednik Dragon/Parts/*.swift).

Wszystkie części są rysowane w przestrzeni projektowej 100×100 (oś Y w dół, smoczek patrzy
w prawo, stopy na wysokości ~97) – dokładnie te same liczby co w wersji na Maca.
Nie ma żadnych plików graficznych: smoczek powstaje z kształtów (QPainterPath).
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Optional

from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QPainter, QPainterPath, QPainterPathStroker, QPen, QTransform

from .appearance import RGBA, DragonAppearance, SeasonalExtras

MOODS = ("normal", "happy", "sleepy", "sleeping", "surprised", "yawning")


def P(x: float, y: float) -> QPointF:
    return QPointF(x, y)


def color(c: RGBA, opacity: float = 1.0) -> QColor:
    q = QColor.fromRgbF(min(max(c.r, 0), 1), min(max(c.g, 0), 1), min(max(c.b, 0), 1))
    q.setAlphaF(min(max(c.a * opacity, 0), 1))
    return q


def rgb(r: float, g: float, b: float, a: float = 1.0) -> QColor:
    q = QColor.fromRgbF(r, g, b)
    q.setAlphaF(a)
    return q


# ---------- ścieżki ----------

def oval(c: QPointF, rx: float, ry: float) -> QPainterPath:
    p = QPainterPath()
    p.addEllipse(QRectF(c.x() - rx, c.y() - ry, rx * 2, ry * 2))
    return p


def dot(c: QPointF, r: float) -> QPainterPath:
    return oval(c, r, r)


def rounded_rect(x: float, y: float, w: float, h: float, r: float) -> QPainterPath:
    p = QPainterPath()
    p.addRoundedRect(QRectF(x, y, w, h), r, r)
    return p


def mirrored(path: QPainterPath) -> QPainterPath:
    """Odbicie lustrzane względem pionowej osi x = 50."""
    return QTransform(-1, 0, 0, 1, 100, 0).map(path)


def rotated(path: QPainterPath, degrees: float, c: QPointF) -> QPainterPath:
    return QTransform().translate(c.x(), c.y()).rotate(degrees).translate(-c.x(), -c.y()).map(path)


def placed(path: QPainterPath, c: QPointF, rotation: float = 0) -> QPainterPath:
    """Przenosi ścieżkę narysowaną wokół (0,0) w punkt `c`, z obrotem."""
    return QTransform().translate(c.x(), c.y()).rotate(rotation).map(path)


def scaled(path: QPainterPath, factor: float, c: QPointF) -> QPainterPath:
    return QTransform().translate(c.x(), c.y()).scale(factor, factor).translate(-c.x(), -c.y()).map(path)


def combined(*paths: QPainterPath) -> QPainterPath:
    out = QPainterPath()
    for p in paths:
        out.addPath(p)
    return out


def stroked(path: QPainterPath, width: float) -> QPainterPath:
    stroker = QPainterPathStroker()
    stroker.setWidth(width)
    stroker.setCapStyle(Qt.RoundCap)
    stroker.setJoinStyle(Qt.RoundJoin)
    return stroker.createStroke(path)


# ---------- geometria ----------

class Geometry:
    """Położenie najważniejszych punktów smoczka wynikające z jego proporcji."""

    face_shift = 1.6  # przesunięcie rysów twarzy w prawo (lekki widok 3/4)

    def __init__(self, a: DragonAppearance) -> None:
        self.a = a
        self.hs = a.headSize * 1.08  # „duża głowa” to 108% bazowego rozmiaru × suwak
        self.plump = a.plumpness

    @property
    def head_center(self) -> QPointF:
        return P(50, 55 - 21 * self.hs)

    @property
    def head_rx(self) -> float:
        return 25 * self.hs

    @property
    def head_ry(self) -> float:
        return 21.5 * self.hs

    def head(self, dx: float, dy: float) -> QPointF:
        c = self.head_center
        return P(c.x() + dx * self.hs, c.y() + dy * self.hs)

    def face(self, dx: float, dy: float) -> QPointF:
        return self.head(dx + self.face_shift, dy)

    @property
    def eye_radius(self) -> float:
        return 5.4 * self.a.eyeSize * self.hs

    @property
    def left_eye(self) -> QPointF:
        return self.face(-9.5, -1)

    @property
    def right_eye(self) -> QPointF:
        return self.face(9.5, -1)

    body_top = 50.0

    @property
    def neck_y(self) -> float:
        return self.head_center.y() + 19.5 * self.hs

    @property
    def wing_attach(self) -> QPointF:
        return P(50 + 12 * math.sqrt(self.plump), 61)

    @property
    def tail_end(self) -> QPointF:
        length = self.a.tailLength
        return P(34 - 23 * length, 79 - 8 * length)


# ---------- poza ----------

@dataclass
class Pose:
    mood: str = "normal"
    facing_left: bool = False
    sitting: bool = False
    walking: bool = False
    walk_phase: float = 0.0  # faza kroku (radiany)
    held: bool = False
    airborne: bool = False
    hop: float = 0.0  # wysokość podskoku w jednostkach projektowych

    @property
    def arms_up(self) -> bool:
        return self.held or self.airborne or self.mood == "happy"


def feet_centers(pose: Pose) -> tuple[QPointF, QPointF]:
    if pose.sitting:
        return P(37.5, 94.6), P(62.5, 94.6)
    lx, ly, rx, ry = 42.0, 93.6, 58.0, 93.6
    if pose.walking:
        s, c = math.sin(pose.walk_phase), math.cos(pose.walk_phase)
        ly -= max(0, s) * 3.2
        ry -= max(0, -s) * 3.2
        lx += c * 1.5
        rx -= c * 1.5
    if pose.held:
        ly += 1.5
        ry += 1.5
    return P(lx, ly), P(rx, ry)


# ---------- malarz ----------

WINTER_RED = RGBA.hex(0xD64545)
WINTER_CREAM = RGBA.hex(0xFFF6E8)


class Painter:
    """Maluje części smoczka. QPainter jest już przeskalowany do jednostek projektowych,
    więc grubości linii też są w tych jednostkach."""

    def __init__(self, qp: QPainter) -> None:
        self.qp = qp

    def _pen(self, c: QColor, width: float) -> QPen:
        pen = QPen(c, width)
        pen.setCapStyle(Qt.RoundCap)
        pen.setJoinStyle(Qt.RoundJoin)
        return pen

    def fill(self, path: QPainterPath, c: QColor, outline: Optional[QColor] = None, width: float = 1.2) -> None:
        self.qp.fillPath(path, c)
        if outline is not None:
            self.line(path, outline, width)

    def line(self, path: QPainterPath, c: QColor, width: float = 1.2, clip: Optional[QPainterPath] = None) -> None:
        if clip is not None:
            self.qp.save()
            self.qp.setClipPath(clip, Qt.IntersectClip)
        self.qp.strokePath(path, self._pen(c, width))
        if clip is not None:
            self.qp.restore()

    # ---------- ciało ----------

    def body_path(self, g: Geometry) -> QPainterPath:
        p_ = g.plump
        top, bottom = g.body_top, 94.5
        wb = 21.5 * p_  # połowa szerokości na dole
        wt = 13 * math.sqrt(p_)  # połowa szerokości u góry
        p = QPainterPath(P(50, top))
        p.cubicTo(P(50 + wt + 4, top), P(50 + wb, top + 15), P(50 + wb, 81))
        p.cubicTo(P(50 + wb, 91), P(50 + wb * 0.55, bottom), P(50, bottom))
        p.cubicTo(P(50 - wb * 0.55, bottom), P(50 - wb, 91), P(50 - wb, 81))
        p.cubicTo(P(50 - wb, top + 15), P(50 - wt - 4, top), P(50, top))
        p.closeSubpath()
        return p

    @staticmethod
    def belly_path(g: Geometry) -> QPainterPath:
        return oval(P(50, 79), 13.5 * g.plump, 13.8)

    @staticmethod
    def arm_path(g: Geometry, raised: bool) -> QPainterPath:
        x = 50 + 13.5 * g.plump
        c = P(x + 3, 63) if raised else P(x, 69.5)
        return rotated(oval(c, 3.4, 5.6), -35 if raised else 28, c)

    def draw_body(self, g: Geometry, arms_up: bool) -> None:
        a = g.a
        outline = color(a.bodyColor.shaded(-0.32))
        arm = self.arm_path(g, arms_up)
        self.fill(self.body_path(g), color(a.bodyColor), outline)
        belly = self.belly_path(g)
        self.fill(belly, color(a.bellyColor))
        if a.bellyStripes:
            stripes = QPainterPath()
            y = 70.0
            while y <= 90.0001:
                stripes.moveTo(P(28, y))
                stripes.quadTo(P(50, y + 2.6), P(72, y))
                y += 4.6
            self.line(stripes, color(a.bellyColor.shaded(-0.16)), 1.1, clip=belly)
        self.fill(arm, color(a.bodyColor), outline)
        self.fill(mirrored(arm), color(a.bodyColor), outline)

    def draw_foot(self, g: Geometry, center: QPointF, sitting: bool, rotation: float = 0) -> None:
        foot = oval(center, 7.2 if sitting else 6.6, 4.1 if sitting else 3.9)
        foot = rotated(foot, rotation, P(center.x(), center.y() - 6))
        self.fill(foot, color(g.a.bodyColor.shaded(-0.06)), color(g.a.bodyColor.shaded(-0.32)))

    def draw_feet(self, g: Geometry, pose: Pose, swing: float) -> None:
        left, right = feet_centers(pose)
        self.draw_foot(g, left, pose.sitting, 12 * swing)
        self.draw_foot(g, right, pose.sitting, -12 * swing)

    # ---------- głowa ----------

    @staticmethod
    def mouth_path(g: Geometry, mood: str) -> tuple[QPainterPath, bool]:
        """Buzia zależna od nastroju. Drugi element: True = otwarta (wypełniona)."""
        p = QPainterPath()
        if mood == "happy":
            p.moveTo(g.face(-4.6, 10.4))
            p.quadTo(g.face(0, 17.5), g.face(4.6, 10.4))
            p.closeSubpath()
            return p, True
        if mood == "yawning":
            return oval(g.face(0, 12.6), 3.4 * g.hs, 4.6 * g.hs), True
        if mood == "surprised":
            return dot(g.face(0, 12.2), 1.9 * g.hs), True
        if mood == "sleeping":
            p.moveTo(g.face(-2, 12))
            p.quadTo(g.face(0, 12.9), g.face(2, 12))
        elif mood == "sleepy":
            p.moveTo(g.face(-3.2, 11.3))
            p.quadTo(g.face(0, 13), g.face(3.2, 11.3))
        else:
            p.moveTo(g.face(-4, 10.8))
            p.quadTo(g.face(0, 14.5), g.face(4, 10.8))
        return p, False

    def draw_head(self, g: Geometry, mood: str) -> None:
        a, hs = g.a, g.hs
        outline = color(a.bodyColor.shaded(-0.32))
        self.fill(oval(g.head_center, g.head_rx, g.head_ry), color(a.bodyColor), outline)
        self.fill(oval(g.face(0, 9), 12 * hs, 7.4 * hs), color(a.bodyColor.shaded(0.22)))
        if a.blush:
            self.fill(combined(oval(g.face(-15, 5.5), 4.3 * hs, 2.6 * hs), oval(g.face(15, 5.5), 4.3 * hs, 2.6 * hs)),
                      rgb(1, 0.47, 0.55, 0.5))
        if a.freckles:
            spots = QPainterPath()
            for dx, dy in [(-17, 2.4), (-14.4, 1.6), (-12.6, 3.2)]:
                spots.addPath(dot(g.face(dx, dy), 0.6 * hs))
                spots.addPath(dot(g.face(-dx, dy), 0.6 * hs))
            self.fill(spots, color(a.bodyColor.shaded(-0.4), 0.7))
        self.fill(combined(oval(g.face(-3.4, 7), 0.95 * hs, 0.75 * hs), oval(g.face(3.4, 7), 0.95 * hs, 0.75 * hs)),
                  outline)
        mouth, filled = self.mouth_path(g, mood)
        if filled:
            self.fill(mouth, rgb(0.45, 0.16, 0.18), outline, 0.9)
        else:
            self.line(mouth, outline, 1.3)
        if a.fangs and mood in ("normal", "happy", "sleepy"):
            y = 10.5 if mood == "happy" else 11.6
            fangs = QPainterPath()
            for dx in (-2.6, 2.6):
                fangs.moveTo(g.face(dx - 1.1, y - 0.5))
                fangs.lineTo(g.face(dx + 1.1, y - 0.5))
                fangs.lineTo(g.face(dx, y + 1.9))
                fangs.closeSubpath()
            self.fill(fangs, QColor(Qt.white), outline, 0.5)

    # ---------- oczy ----------

    def draw_eyes(self, g: Geometry, mood: str, blinking: bool) -> None:
        for c in (g.left_eye, g.right_eye):
            self._eye(g, c, mood, blinking)

    def _eye(self, g: Geometry, c: QPointF, mood: str, blinking: bool) -> None:
        r = g.eye_radius
        eye = color(g.a.eyeColor)
        if mood in ("happy", "yawning"):  # zamknięte, uśmiechnięte „^”
            p = QPainterPath(P(c.x() - r * 0.8, c.y() + r * 0.25))
            p.quadTo(P(c.x(), c.y() - r * 0.9), P(c.x() + r * 0.8, c.y() + r * 0.25))
            self.line(p, eye, 1.8)
            return
        if mood == "sleeping" or blinking:  # zamknięte „◡”
            p = QPainterPath(P(c.x() - r * 0.8, c.y()))
            p.quadTo(P(c.x(), c.y() + r * 0.75), P(c.x() + r * 0.8, c.y()))
            self.line(p, eye, 1.7)
            return
        rr = r * 1.12 if mood == "surprised" else r
        self.fill(dot(c, rr), eye)
        self.fill(dot(P(c.x() - rr * 0.3, c.y() - rr * 0.34), rr * 0.34), QColor(Qt.white))
        self.fill(dot(P(c.x() + rr * 0.36, c.y() + rr * 0.3), rr * 0.16), QColor(Qt.white))
        if mood == "sleepy":  # opadająca powieka
            lid_y = c.y() - rr + 2 * rr * 0.48
            rect = QPainterPath()
            rect.addRect(QRectF(c.x() - rr - 1, c.y() - rr - 1, 2 * rr + 2, lid_y - (c.y() - rr - 1)))
            lid = rect.intersected(dot(c, rr + 0.25))
            self.fill(lid, color(g.a.bodyColor), color(g.a.bodyColor.shaded(-0.32)), 0.8)

    # ---------- różki ----------

    @staticmethod
    def _rounded_horn(length: float, width: float) -> QPainterPath:
        l, w = length, width
        p = QPainterPath(P(-w, 0))
        p.cubicTo(P(-w, -l * 0.55), P(-w * 0.65, -l + w * 0.25), P(-w * 0.3, -l + w * 0.35))
        p.quadTo(P(0, -l - w * 0.25), P(w * 0.3, -l + w * 0.35))
        p.cubicTo(P(w * 0.65, -l + w * 0.25), P(w, -l * 0.55), P(w, 0))
        p.quadTo(P(0, w * 0.6), P(-w, 0))
        p.closeSubpath()
        return p

    def right_horn(self, g: Geometry) -> QPainterPath:
        k = g.a.hornLength * g.hs
        style = g.a.hornStyle
        if style == "short":
            return placed(self._rounded_horn(9 * k, 3.8 * g.hs), g.head(10.5, -18.5), 22)
        if style == "curled":
            b = g.head(9.5, -18)

            def q(dx: float, dy: float) -> QPointF:
                return P(b.x() + dx * k, b.y() + dy * k)
            p = QPainterPath(b)
            p.cubicTo(q(0.5, -6.5), q(2.5, -9.5), q(6.5, -9))
            p.cubicTo(q(10.5, -8.5), q(11, -4), q(8.5, -2.5))
            p.cubicTo(q(7, -1.4), q(5, -2.6), q(5.2, -4.2))
            return stroked(p, 4.2 * g.hs)
        if style == "unicorn":
            l, w = 15 * k, 4 * g.hs
            p = QPainterPath(P(-w, 0))
            p.quadTo(P(-w * 0.55, -l * 0.5), P(-0.8, -l + 1.2))
            p.quadTo(P(0, -l - 0.6), P(0.8, -l + 1.2))
            p.quadTo(P(w * 0.55, -l * 0.5), P(w, 0))
            p.quadTo(P(0, w * 0.6), P(-w, 0))
            p.closeSubpath()
            return placed(p, g.head(0, -20.5))
        return QPainterPath()

    def draw_horns(self, g: Geometry) -> None:
        a = g.a
        if a.hornStyle == "none":
            return
        c, outline = color(a.hornColor), color(a.hornColor.shaded(-0.35))
        horn = self.right_horn(g)
        self.fill(horn, c, outline)
        if a.hornStyle == "unicorn":
            k = a.hornLength * g.hs
            l, w = 15 * k, 4 * g.hs
            stripes = QPainterPath()
            for t in (0.22, 0.45, 0.67):
                half = w * (1 - t) * 0.85
                stripes.moveTo(P(-half, -l * t + 1.2))
                stripes.lineTo(P(half, -l * t - 1.4))
            self.line(placed(stripes, g.head(0, -20.5)), color(a.hornColor.shaded(-0.22)), 0.9)
        else:
            self.fill(mirrored(horn), c, outline)

    # ---------- skrzydła ----------

    @staticmethod
    def _wing_paths(g: Geometry) -> tuple[QPainterPath, QPainterPath]:
        at = g.wing_attach
        w = g.a.wingSize * 0.88  # skrzydełka „za małe, by latać”

        def q(dx: float, dy: float) -> QPointF:
            return P(at.x() + dx * w, at.y() + dy * w)
        wing = QPainterPath(q(-1, 2))
        wing.cubicTo(q(3, -14), q(13, -20), q(21, -17))
        wing.quadTo(q(16.5, -10), q(19.5, -4))
        wing.quadTo(q(13, -4), q(11, 1.5))
        wing.quadTo(q(5, 1), q(1, 7))
        wing.closeSubpath()
        ribs = QPainterPath(q(1, 1.5))
        ribs.quadTo(q(10, -6), q(18.5, -5))
        ribs.moveTo(q(1, 2.5))
        ribs.lineTo(q(10.5, 0.8))
        return wing, ribs

    def draw_wing(self, g: Geometry, left: bool, lift: float = 0) -> None:
        a = g.a
        at = g.wing_attach
        attach = P(100 - at.x(), at.y()) if left else at
        angle = (9 if left else -9) * lift
        wing, ribs = self._wing_paths(g)
        if left:
            wing, ribs = mirrored(wing), mirrored(ribs)
        self.fill(rotated(wing, angle, attach), color(a.wingColor), color(a.wingColor.shaded(-0.32)))
        self.line(rotated(ribs, angle, attach), color(a.wingColor.shaded(-0.18)), 0.9)

    def draw_wings(self, g: Geometry, lift: float) -> None:
        self.draw_wing(g, True, lift)
        self.draw_wing(g, False, lift)

    # ---------- ogon ----------

    @staticmethod
    def flame_drop(s: float) -> QPainterPath:
        p = QPainterPath(P(0, -10 * s))
        p.cubicTo(P(7 * s, -3 * s), P(5.5 * s, 3 * s), P(0, 3 * s))
        p.cubicTo(P(-5.5 * s, 3 * s), P(-7 * s, -3 * s), P(0, -10 * s))
        p.closeSubpath()
        return p

    @staticmethod
    def heart(s: float) -> QPainterPath:
        p = QPainterPath(P(0, s * 0.9))
        p.cubicTo(P(-s * 0.55, s * 0.55), P(-s, s * 0.2), P(-s, -s * 0.2))
        p.cubicTo(P(-s, -s * 0.85), P(-s * 0.15, -s * 0.9), P(0, -s * 0.45))
        p.cubicTo(P(s * 0.15, -s * 0.9), P(s, -s * 0.85), P(s, -s * 0.2))
        p.cubicTo(P(s, s * 0.2), P(s * 0.55, s * 0.55), P(0, s * 0.9))
        p.closeSubpath()
        return p

    def tail_tip_path(self, g: Geometry) -> QPainterPath:
        e = g.tail_end
        tip = g.a.tailTip
        if tip == "heart":
            return placed(self.heart(4.8), P(e.x() - 2.6, e.y() - 2.2), -25)
        if tip == "ball":
            return dot(P(e.x() - 1.6, e.y() - 1.6), 4.2)
        if tip == "arrow":
            p = QPainterPath(P(0, -9))
            p.lineTo(P(5.5, 1.5))
            p.quadTo(P(0, -2.5), P(-5.5, 1.5))
            p.closeSubpath()
            return placed(p, P(e.x() - 0.8, e.y() - 1.2), -40)
        return placed(self.flame_drop(0.95), P(e.x() - 1.2, e.y() - 1.6), -35)

    def draw_tail_body(self, g: Geometry) -> None:
        e = g.tail_end
        p = QPainterPath(P(35, 82))
        p.cubicTo(P(27, 82.5), P(e.x() + 5, e.y() + 6), P(e.x(), e.y() - 1.2))
        p.lineTo(P(e.x() + 1, e.y() + 1.4))
        p.cubicTo(P(e.x() + 9, e.y() + 13), P(27, 95), P(39, 93.5))
        p.closeSubpath()
        self.fill(p, color(g.a.bodyColor), color(g.a.bodyColor.shaded(-0.32)))

    def draw_tail_tip(self, g: Geometry, flame_scale: float = 1) -> None:
        a, e = g.a, g.tail_end
        if a.tailTip == "flame":
            self.fill(scaled(self.tail_tip_path(g), flame_scale, e), color(a.flameColor),
                      color(a.flameColor.shaded(-0.25)), 0.8)
            inner = placed(self.flame_drop(0.5), P(e.x() - 1.0, e.y() - 0.6), -35)
            self.fill(scaled(inner, flame_scale, e), rgb(1, 0.9, 0.5))
        else:
            self.fill(self.tail_tip_path(g), color(a.flameColor), color(a.flameColor.shaded(-0.3)), 0.9)

    def draw_tail(self, g: Geometry, flame_scale: float) -> None:
        self.draw_tail_body(g)
        self.draw_tail_tip(g, flame_scale)

    # ---------- dodatki ----------

    def draw_scarf(self, g: Geometry, winter: bool) -> None:
        c = WINTER_RED if winter else g.a.scarfColor
        stripe = WINTER_CREAM if winter else g.a.scarfColor.shaded(0.35)
        outline = color(c.shaded(-0.3))
        y = g.neck_y
        end = rotated(rounded_rect(55, y, 6.4, 13, 2.4), -10, P(58, y))
        stripes = QPainterPath()
        for dy in (5.5, 9.5):
            stripes.moveTo(P(55.8, y + dy))
            stripes.lineTo(P(60.6, y + dy))
        self.fill(end, color(c), outline, 0.9)
        self.line(rotated(stripes, -10, P(58, y)), color(stripe), 1.3)
        hw = 13 * math.sqrt(g.plump) + 4.5
        self.fill(rounded_rect(50 - hw, y - 3.4, hw * 2, 6.8, 3.4), color(c), outline, 0.9)

    def draw_headwear(self, g: Geometry, extras: SeasonalExtras) -> None:
        """Wszystko, co nosi się na głowie: czapka, korona, kokardka, kwiatek, listek."""
        a, hs = g.a, g.hs
        # Jedna czapka naraz: urodzinowa > szlafmyca > czapka z edytora albo zimowa.
        if extras.party_hat or extras.nightcap:
            self.draw_event_hat(g, party=extras.party_hat)
            if extras.flower:
                self._flower(g)
            return
        show_hat = a.hat or extras.winter_outfit
        hat_color = a.hatColor if a.hat else WINTER_RED
        band_color = a.hatColor.shaded(0.4) if a.hat else WINTER_CREAM
        if extras.leaf:
            vein = rgb(0.6, 0.32, 0.1)
            leaf = QPainterPath(P(0, -6.5))
            leaf.quadTo(P(6.5, 0), P(0, 6.5))
            leaf.quadTo(P(-6.5, 0), P(0, -6.5))
            leaf.closeSubpath()
            line = QPainterPath(P(0, -5))
            line.lineTo(P(0, 8))
            self.fill(placed(leaf, g.head(-5, -22), 35), rgb(0.86, 0.5, 0.17), vein, 0.8)
            self.line(placed(line, g.head(-5, -22), 35), vein, 0.7)
        if show_hat:
            dome = QPainterPath(g.head(-18, -12))
            dome.cubicTo(g.head(-17, -24), g.head(-9, -29), g.head(0, -29))
            dome.cubicTo(g.head(9, -29), g.head(17, -24), g.head(18, -12))
            dome.closeSubpath()
            self.fill(dome, color(hat_color), color(hat_color.shaded(-0.3)))
            ta, tb = g.head(-19, -15.5), g.head(19, -9.5)
            self.fill(rounded_rect(ta.x(), ta.y(), tb.x() - ta.x(), tb.y() - ta.y(), 2.6 * hs),
                      color(band_color), color(band_color.shaded(-0.25)), 0.9)
            self.fill(dot(g.head(0, -29.5), 4.4 * hs), color(WINTER_CREAM), color(WINTER_CREAM.shaded(-0.25)), 0.9)
        if a.crown:
            base = g.head(0, -30 if show_hat else -20)
            w = h = 9 * hs
            bx, by = base.x(), base.y()
            crown = QPainterPath(P(bx - w, by))
            for x, y in [(bx - w, by - h * 0.65), (bx - w * 0.5, by - h * 0.3), (bx, by - h),
                         (bx + w * 0.5, by - h * 0.3), (bx + w, by - h * 0.65), (bx + w, by)]:
                crown.lineTo(P(x, y))
            crown.closeSubpath()
            self.fill(crown, color(a.crownColor), color(a.crownColor.shaded(-0.35)), 0.9)
            gems = combined(dot(P(bx, by - 2.6 * hs), 1.3 * hs), dot(P(bx - 5.2 * hs, by - 2.2 * hs), 0.9 * hs),
                            dot(P(bx + 5.2 * hs, by - 2.2 * hs), 0.9 * hs))
            self.fill(gems, rgb(0.9, 0.25, 0.35))
        if a.bow:
            k = g.head(16, -18)
            loops = combined(rotated(oval(P(k.x() - 4.4, k.y()), 4.8, 3.3), -22, P(k.x() - 4.4, k.y())),
                             rotated(oval(P(k.x() + 4.4, k.y()), 4.8, 3.3), 22, P(k.x() + 4.4, k.y())))
            out = color(a.bowColor.shaded(-0.3))
            self.fill(loops, color(a.bowColor), out, 0.9)
            self.fill(dot(k, 2.1), color(a.bowColor.shaded(-0.1)), out, 0.9)
        if extras.flower:
            self._flower(g)

    def _flower(self, g: Geometry) -> None:
        c = g.head(15, -21)
        petals = QPainterPath()
        for i in range(5):
            angle = i / 5 * 2 * math.pi - math.pi / 2
            petals.addPath(dot(P(c.x() + math.cos(angle) * 2.9, c.y() + math.sin(angle) * 2.9), 2.5))
        self.fill(petals, rgb(1, 0.62, 0.78), rgb(0.85, 0.4, 0.58), 0.6)
        self.fill(dot(c, 1.8), rgb(1, 0.85, 0.3))

    def draw_event_hat(self, g: Geometry, party: bool) -> None:
        """Szlafmyca (granatowa w jasne paski) albo czapeczka urodzinowa (czerwona w złote kropki)."""
        hs = g.hs
        if party:
            red, gold = RGBA.hex(0xFF2A3D), RGBA.hex(0xFFD54A)
            pivot = g.head(0, -18)
            cone = QPainterPath(g.head(-12.5, -17))
            cone.lineTo(g.head(1, -44))
            cone.lineTo(g.head(12.5, -17))
            cone.quadTo(g.head(0, -14), g.head(-12.5, -17))
            cone.closeSubpath()
            self.fill(rotated(cone, 12, pivot), color(red), color(red.shaded(-0.35)), 0.9)
            dots = combined(dot(g.head(-4, -22), 1.6 * hs), dot(g.head(4, -26), 1.6 * hs), dot(g.head(-1, -33), 1.5 * hs))
            self.fill(rotated(dots, 12, pivot), color(gold))
            self.fill(rotated(dot(g.head(1, -44), 3.4 * hs), 12, pivot), color(gold), color(gold.shaded(-0.3)), 0.8)
            return
        navy, stripe = RGBA.hex(0x3B4A8C), RGBA.hex(0xC9D3FF)
        cap = QPainterPath(g.head(-19, -12))
        cap.cubicTo(g.head(-18, -25), g.head(-8, -31), g.head(4, -30))
        cap.cubicTo(g.head(14, -30), g.head(23, -25), g.head(27, -17))
        cap.cubicTo(g.head(24, -19), g.head(20, -21), g.head(17, -17))
        cap.cubicTo(g.head(15, -15), g.head(17, -13), g.head(18, -12))
        cap.closeSubpath()
        self.fill(cap, color(navy), color(navy.shaded(-0.35)), 0.9)
        stripes = QPainterPath()
        for (ax, ay), (bx, by), (cx, cy) in [((-13.5, -23.5), (-6, -19), (-1, -27.5)),
                                             ((2, -29.5), (8, -24), (12, -28.5))]:
            stripes.moveTo(g.head(ax, ay))
            stripes.quadTo(g.head(bx, by), g.head(cx, cy))
        self.line(stripes, color(stripe), 1.6)
        ta, tb = g.head(-20, -15), g.head(19, -10)
        self.fill(rounded_rect(ta.x(), ta.y(), tb.x() - ta.x(), tb.y() - ta.y(), 2.5 * hs),
                  color(stripe), color(stripe.shaded(-0.3)), 0.9)
        self.fill(dot(g.head(26, -14.5), 3.8 * hs), color(WINTER_CREAM), color(WINTER_CREAM.shaded(-0.25)), 0.9)

    def draw_glasses(self, g: Geometry, sun: bool) -> None:
        frame = color(g.a.glassesColor) if g.a.glasses else rgb(0.17, 0.17, 0.2)
        lens = rgb(0.12, 0.12, 0.16, 0.88) if sun else rgb(1, 1, 1, 0.18)
        r = g.eye_radius * 1.3 + 0.8
        l, rt = g.left_eye, g.right_eye
        self.fill(combined(dot(l, r), dot(rt, r)), lens, frame, 1.4)
        bridge = QPainterPath(P(l.x() + r, l.y() - 0.5))
        bridge.quadTo(P((l.x() + rt.x()) / 2, l.y() - 3), P(rt.x() - r, rt.y() - 0.5))
        bridge.moveTo(P(l.x() - r, l.y() - 1))
        bridge.lineTo(P(l.x() - r - 3.5, l.y() - 2.5))
        bridge.moveTo(P(rt.x() + r, rt.y() - 1))
        bridge.lineTo(P(rt.x() + r + 3.5, rt.y() - 2.5))
        self.line(bridge, frame, 1.3)


# ---------- animacje spoczynkowe (gładki smoczek w edytorze) ----------

@dataclass
class IdleMotion:
    breath: float = 0.0  # 0…1
    wing_lift: float = 0.0  # 0…1
    flame_scale: float = 1.0
    feet_swing: float = 0.0  # -1…1, tylko gdy trzymany

    @classmethod
    def at(cls, t: float, pose: Pose, active: bool) -> "IdleMotion":
        m = cls()
        if not active:
            return m

        def wave(period: float) -> float:
            return (1 - math.cos(2 * math.pi * t / period)) / 2
        calm = not pose.walking and not pose.airborne and not pose.held
        if calm:
            m.breath = wave(5.2 if pose.mood == "sleeping" else 3.4)
        if pose.mood != "sleeping":
            fast = pose.held or pose.airborne or pose.mood == "happy"
            m.wing_lift = wave(0.3 if fast else 1.9)
        m.flame_scale = 0.92 + 0.2 * wave(1.1)
        if pose.held:
            m.feet_swing = math.sin(2 * math.pi * t / 0.6)
        return m


def draw_dragon(qp: QPainter, a: DragonAppearance, pose: Pose, extras: SeasonalExtras,
                motion: IdleMotion, blinking: bool) -> None:
    """Cały smoczek od tyłu do przodu (QPainter ustawiony na pole projektowe 100×100)."""
    sway = math.sin(pose.walk_phase) * 3 if pose.walking else 0
    bob = abs(math.sin(pose.walk_phase)) * 1.6 if pose.walking else 0
    qp.translate(0, -bob)
    if sway:
        qp.translate(50, 100)
        qp.rotate(sway)
        qp.translate(-50, -100)
    if motion.breath:
        qp.translate(50, 100)
        qp.scale(1 + 0.012 * motion.breath, 1 + 0.028 * motion.breath)
        qp.translate(-50, -100)
    g = Geometry(a)
    p = Painter(qp)
    p.draw_tail(g, motion.flame_scale)
    p.draw_wings(g, motion.wing_lift)
    p.draw_horns(g)
    p.draw_body(g, pose.arms_up)
    p.draw_feet(g, pose, motion.feet_swing)
    if a.scarf or extras.winter_outfit:
        p.draw_scarf(g, extras.winter_outfit and not a.scarf)
    p.draw_head(g, pose.mood)
    p.draw_eyes(g, pose.mood, blinking)
    p.draw_headwear(g, extras)
    if a.glasses or extras.sunglasses:
        p.draw_glasses(g, extras.sunglasses)
