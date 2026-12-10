"""„Ciało” smoczka: przezroczyste okno na pulpicie, ruch, mysz i siadanie na oknach
(odpowiednik PetWindowController.swift). Decyzje podejmuje PetBrain.

Pozycja smoczka (`foot`) to punkt między stopami w globalnych współrzędnych Qt (oś Y w dół).
Okno jest tylko trochę większe od smoczka (z zapasem na dymek). Kliknięcia poza sylwetką
przechodzą do programów pod spodem.
"""

from __future__ import annotations

import math
import random
import time
from typing import Callable, Optional

from PySide6.QtCore import QPoint, QPointF, QRect, Qt, QTimer
from PySide6.QtGui import QCursor, QGuiApplication, QPainter
from PySide6.QtWidgets import QWidget

from . import physics, system
from .brain import PetBrain
from .effects import paint_bubble
from .physics import AirState, Bounds, Perch, Rect, clamp
from .pixel import DESIGN_H, DESIGN_W, PixelDragon
from .store import AppearanceStore, Settings


def _rect(r: QRect) -> Rect:
    return Rect(r.x(), r.y(), r.width(), r.height())


def screen_at(x: float, y: float):
    screens = QGuiApplication.screens()
    for screen in screens:
        if screen.geometry().contains(QPoint(int(x), int(y))):
            return screen

    def distance(screen) -> float:
        g = screen.geometry()
        dx = max(g.left() - x, 0, x - g.right())
        dy = max(g.top() - y, 0, y - g.bottom())
        return math.hypot(dx, dy)
    return min(screens, key=distance) if screens else QGuiApplication.primaryScreen()


def bounds_for(x: float, y: float, size: float) -> Bounds:
    screen = screen_at(x, y)
    return physics.bounds(_rect(screen.geometry()), _rect(screen.availableGeometry()), size)


class PetWindow(QWidget):
    """Przezroczyste okno smoczka, zawsze na wierzchu, bez ikony na pasku zadań."""

    def __init__(self, controller: "PetController") -> None:
        super().__init__(None, Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
                         | Qt.NoDropShadowWindowHint | Qt.WindowDoesNotAcceptFocus)
        self.controller = controller
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.setAttribute(Qt.WA_ShowWithoutActivating)
        self.setAttribute(Qt.WA_NoSystemBackground)
        self.setMouseTracking(True)
        self.setWindowTitle("MacFriend")

    def paintEvent(self, _event) -> None:
        self.controller.paint(QPainter(self))

    def mousePressEvent(self, event) -> None:
        if event.button() == Qt.LeftButton:
            self.controller.mouse_down(event.globalPosition())

    def mouseDoubleClickEvent(self, event) -> None:
        if event.button() == Qt.LeftButton:
            self.controller.double_click()

    def mouseMoveEvent(self, event) -> None:
        if event.buttons() & Qt.LeftButton:
            self.controller.mouse_dragged(event.globalPosition())

    def mouseReleaseEvent(self, event) -> None:
        if event.button() == Qt.LeftButton:
            self.controller.mouse_up(event.globalPosition())


class PetController:
    def __init__(self, brain: PetBrain, appearance: AppearanceStore, settings: Settings,
                 window_rects: Callable[[], list] = system.window_rects) -> None:
        self.brain = brain
        self.appearance = appearance
        self.settings = settings
        self.window_rects = window_rects
        self.puppet = PixelDragon()
        self.window = PetWindow(self)
        self.foot = (0.0, 0.0)
        self.size = 100.0
        self.win_w, self.win_h = 300, 262
        self.visible = False
        self.lively = not system.reduce_motion()
        self._opacity_target = 1.0

        # ruch
        self.motion: Optional[tuple] = None  # ("walk", x, speed) | ("chase", speed) | ("air", state, ignore, perches) | ("jump", dict)
        self._last_tick = 0.0
        self._chase_far_since: Optional[float] = None
        self._loop = QTimer()
        self._loop.setInterval(16)
        self._loop.timeout.connect(self.tick)

        # siedzenie na oknie
        self.perch: Optional[Perch] = None
        self._perch_timer = QTimer()
        self._perch_timer.setSingleShot(True)
        self._perch_timer.timeout.connect(self._check_perch)
        self._perch_fast_until = 0.0

        # mysz
        self._last_pointer = (0.0, 0.0)
        self._last_pointer_time = 0.0
        self._pet_distance = 0.0
        self._last_pet_sample = 0.0
        self._fast_path = 0.0
        self._fast_turning = 0.0
        self._last_fast_time = 0.0
        self._last_heading: Optional[float] = None
        self._press: Optional[tuple[float, float]] = None
        self._grab = (0.0, 0.0)
        self._drag_samples: list[tuple[float, float, float]] = []
        self.is_dragging = False
        self._click_through: Optional[bool] = None

        # odświeżanie i śledzenie kursora (globalnie – bez żadnych uprawnień)
        self._frame = QTimer()
        self._frame.timeout.connect(self._frame_tick)
        self._pointer = QTimer()
        self._pointer.setInterval(30)
        self._pointer.timeout.connect(self.pointer_moved)
        self._screens_timer = QTimer()
        self._screens_timer.setInterval(3000)
        self._screens_timer.timeout.connect(self.ensure_on_screen)

        brain.on_change = self.refresh
        brain.mover = self

    # ---------- okno ----------

    def update_size(self, size: float) -> None:
        """Okno ma zapas nad smoczkiem na dymek z ciekawostką (kilka linijek tekstu)."""
        self.size = size
        self.brain.dragon_size = size
        self.win_w = math.ceil(max(size * 1.6, 300))
        self.win_h = math.ceil(size * 1.12 + 150)
        self.window.resize(self.win_w, self.win_h)
        self._clamp_foot()
        self._apply_position()
        self.refresh()

    def show(self) -> None:
        """Smoczek na podłodze ekranu, na którym jest kursor."""
        cursor = QCursor.pos()
        b = bounds_for(cursor.x(), cursor.y(), self.size)
        self._set_perch(None)
        self.foot = (clamp(cursor.x() + random.uniform(-150, 150), b.min_x, b.max_x), b.floor)
        self._apply_position()
        self.visible = True
        self._fade_in()
        self._pointer.start()
        self._screens_timer.start()
        self.refresh()

    def hide(self) -> None:
        self.stop_motion()
        self._set_perch(None)
        self.is_dragging = False
        self.visible = False
        self._pointer.stop()
        self._screens_timer.stop()
        self._frame.stop()
        self.window.hide()

    def _fade_in(self) -> None:
        self.window.setWindowOpacity(0.0)
        self.window.show()
        self._click_through = None
        self._refresh_hover()
        start = time.monotonic()

        def step() -> None:
            t = min(1.0, (time.monotonic() - start) / 0.35)
            self.window.setWindowOpacity(t)
            if t < 1:
                QTimer.singleShot(16, step)
        step()

    def _apply_position(self) -> None:
        x, y = self.foot
        self.window.move(round(x - self.win_w / 2), round(y + self.size * 0.03 - self.win_h))

    def refresh(self) -> None:
        """Wygląd albo poza się zmieniły – przerysuj."""
        self.lively = not system.reduce_motion()
        self.puppet.update(self.appearance.current, self.settings.seasonal_extras().merged(self.brain.event_extras),
                           self.brain.pose)
        self._schedule_frames()
        self.window.update()

    def _schedule_frames(self) -> None:
        """Animacje w spoczynku są „klatkowe” (zmiany co ≥0,12 s), więc wystarczy ~12 kl./s;
        cząsteczki, dymek i „z z z” potrzebują płynniejszych 30 kl./s."""
        if not self.visible:
            self._frame.stop()
            return
        now = time.monotonic()
        busy = (self.brain.particles.active or self.puppet.busy(now) or self.brain.state == "sleeping"
                or (self.brain.bubble is not None and now - self.brain.bubble_since < 0.4))
        interval = 33 if busy else 80
        if self._frame.interval() != interval or not self._frame.isActive():
            self._frame.start(interval)

    def _frame_tick(self) -> None:
        self.window.update()
        self._schedule_frames()

    def paint(self, qp: QPainter) -> None:
        qp.setRenderHint(QPainter.Antialiasing)
        k = self.size / 100
        cw, ch = DESIGN_W * k, DESIGN_H * k
        origin = QPointF((self.win_w - cw) / 2, self.win_h - ch)
        self.puppet.paint(qp, origin, self.size, self.brain.pose, self.lively)
        field = QPointF((self.win_w - self.size) / 2, self.win_h - self.size)
        self.brain.particles.paint(qp, field, k)
        if self.brain.bubble:
            appear = min(1.0, (time.monotonic() - self.brain.bubble_since) / 0.3)
            appear = 1 - (1 - appear) ** 3
            center_x = self.win_w / 2 + self._bubble_offset()
            paint_bubble(qp, self.brain.bubble, QPointF(center_x, self.win_h - self.size), self.win_w - 16, appear)
        qp.end()

    def _bubble_offset(self) -> float:
        """Przy krawędzi ekranu przesuwa dymek tak, żeby cały tekst był widoczny."""
        visible = bounds_for(self.foot[0], self.foot[1] - 1, self.size).visible
        half = self.win_w / 2
        x = self.foot[0]
        if x - half < visible.left:
            return visible.left - (x - half)
        if x + half > visible.right:
            return visible.right - (x + half)
        return 0.0

    def dragon_contains(self, x: float, y: float) -> bool:
        """Elipsa obejmująca głowę i tułów – tylko tu smoczek „łapie” mysz."""
        cx, cy = self.foot[0], self.foot[1] - self.size * 0.45
        dx = (x - cx) / (self.size * 0.3)
        dy = (y - cy) / (self.size * 0.47)
        return dx * dx + dy * dy <= 1

    def _refresh_hover(self, x: Optional[float] = None, y: Optional[float] = None) -> None:
        if x is None:
            p = QCursor.pos()
            x, y = p.x(), p.y()
        through = not self.is_dragging and not self.dragon_contains(x, y)
        if through != self._click_through:
            self._click_through = through
            system.set_click_through(self.window, through)

    # ---------- pętla ruchu (tylko, gdy smoczek się porusza) ----------

    def _set_motion(self, motion: Optional[tuple]) -> None:
        self.motion = motion
        if motion is None:
            self._loop.stop()
            return
        if not self._loop.isActive():
            self._last_tick = time.monotonic()
            self._loop.start()

    def stop_motion(self) -> None:
        self._set_stepping(False)
        if self.motion is not None:
            self._set_motion(None)

    @property
    def is_perched(self) -> bool:
        return self.perch is not None

    def tick(self) -> None:
        now = time.monotonic()
        dt = min(1 / 20, max(0.0, now - self._last_tick))
        self._last_tick = now
        m = self.motion
        if m is None:
            self._set_motion(None)
            return
        x, y = self.foot
        kind = m[0]
        if kind == "walk":
            target, speed = m[1], m[2]
            dx = target - x
            step = speed * dt
            if abs(dx) <= step:
                self.foot = (target, y)
                self._apply_position()
                self._set_stepping(False)
                self._set_motion(None)
                self.brain.did_arrive()
                return
            self.foot = (x + (step if dx > 0 else -step), y)
            self._advance_walk(dt, speed)
            self._clamp_foot()
        elif kind == "chase":
            if not self._tick_chase(dt, m[1], now):
                return
        elif kind == "air":
            air, ignore, perches = m[1], m[2], m[3]
            b = bounds_for(air.x, air.y, self.size)
            result = physics.step(air, dt, b, perches, ignore, self.size)
            self.foot = (air.x, air.y)
            if result.kind == "bounced":
                self.brain.did_bounce(result.impact)
            elif result.kind in ("landed", "perch"):
                self._apply_position()
                self._set_motion(None)
                if result.kind == "perch":
                    self._set_perch(result.perch)
                self.brain.did_land(result.kind == "perch", result.impact)
                self._refresh_hover()
                return
        elif kind == "jump":
            j = m[1]
            j["t"] += dt
            if j["t"] >= j["duration"]:
                self.foot = j["to"]
                self._apply_position()
                self._set_motion(None)
                self._set_perch(j["perch"])
                end_speed = j["vy"] + physics.GRAVITY * j["duration"]
                self.brain.did_land(True, abs(end_speed))
                self._refresh_hover()
                return
            t = j["t"]
            fx = j["from"][0] + j["vx"] * t
            fy = j["from"][1] + j["vy"] * t + 0.5 * physics.GRAVITY * t * t
            fy = max(fy, bounds_for(fx, fy, self.size).ceiling)
            self.foot = (fx, fy)
        self._apply_position()
        self._refresh_hover()
        self.window.update()

    def _tick_chase(self, dt: float, speed: float, now: float) -> bool:
        """False, jeśli gonitwa się zakończyła."""
        mouse = QCursor.pos()
        mx, my = mouse.x(), mouse.y()
        b = bounds_for(self.foot[0], self.foot[1] - 1, self.size)
        if not b.screen.contains(mx, my) or abs(mx - self.foot[0]) > 650:
            since = self._chase_far_since if self._chase_far_since is not None else now
            self._chase_far_since = since
            if now - since > 2.5:
                self._chase_far_since = None
                self._set_stepping(False)
                self._set_motion(None)
                self.brain.chase_lost_cursor()
                return False
        else:
            self._chase_far_since = None
        target = clamp(mx, b.min_x, b.max_x)
        dx = target - self.foot[0]
        x = self.foot[0]
        if abs(dx) > 16:
            x += (1 if dx > 0 else -1) * min(speed * dt, abs(dx))
            self._set_facing(dx < 0)
            self._set_stepping(True)
            self._advance_walk(dt, speed)
        else:
            self._set_stepping(False)
            self._set_facing(mx < x)
        self.foot = (x, b.floor)
        return True

    def _advance_walk(self, dt: float, speed: float) -> None:
        self.brain.walk_phase += dt * (7 + speed * 0.08)
        self.refresh()

    def _set_stepping(self, stepping: bool) -> None:
        if self.brain.is_stepping != stepping:
            self.brain.is_stepping = stepping
            self.refresh()

    def _set_facing(self, left: bool) -> None:
        if self.brain.facing_left != left:
            self.brain.facing_left = left
            self.refresh()

    def play_hop(self) -> None:
        self.puppet.play_hop()
        self._schedule_frames()

    def play_landing(self, strength: float) -> None:
        self.puppet.play_landing(strength)
        self._schedule_frames()

    # ---------- polecenia od mózgu ----------

    def random_walk_target(self) -> float:
        b = bounds_for(self.foot[0], self.foot[1] - 1, self.size)
        room = max(81, b.max_x - b.min_x)
        # Spacery wzdłuż dolnej krawędzi ekranu: czasem krótkie, czasem przez pół ekranu.
        distance = random.uniform(80, max(80, min(room * 0.6, 900)))
        direction = random.choice((1, -1))
        candidate = self.foot[0] + direction * distance
        if candidate > b.max_x or candidate < b.min_x:
            direction = -direction
        return clamp(self.foot[0] + direction * distance, b.min_x, b.max_x)

    def reminder_walk_target(self) -> Optional[float]:
        """Cel spaceru z przypomnieniem: obok kursora (na tym samym ekranie), od strony smoczka.
        None, gdy kursor jest na innym ekranie albo smoczek siedzi na oknie."""
        if self.perch is not None:
            return None
        cursor = QCursor.pos()
        if QGuiApplication.screenAt(cursor) != screen_at(self.foot[0], self.foot[1] - 1):
            return None
        b = bounds_for(self.foot[0], self.foot[1] - 1, self.size)
        side = -1 if self.foot[0] < cursor.x() else 1
        return clamp(cursor.x() + side * self.size * 0.7, b.min_x, b.max_x)

    def walk(self, target_x: float, speed: float) -> None:
        if self.perch is not None:
            return
        self.foot = (self.foot[0], bounds_for(self.foot[0], self.foot[1] - 1, self.size).floor)
        self._set_facing(target_x < self.foot[0])
        self._set_stepping(True)
        self._set_motion(("walk", target_x, speed))

    def start_chase(self, speed: float) -> None:
        if self.perch is not None:
            return
        self._chase_far_since = None
        self._set_motion(("chase", speed))

    def _perches(self) -> list[Perch]:
        if not self.settings.windowSitting:
            return []
        return physics.perches_from_windows(self.window_rects())

    def fall(self, vx: float, vy: float, ignoring: Optional[int] = None) -> None:
        """Spadanie (po puszczeniu, po zniknięciu okna, po przywołaniu)."""
        self._set_perch(None)
        self._set_stepping(False)
        self._set_motion(("air", AirState(self.foot[0], self.foot[1], vx, vy), ignoring, self._perches()))

    def hop_off(self) -> None:
        """Zeskok z okna w stronę bliższej krawędzi."""
        current = self.perch
        if current is None:
            self.fall(0, 0)
            return
        direction = -1 if (self.foot[0] - current.min_x) < (current.max_x - self.foot[0]) else 1
        self._set_facing(direction < 0)
        self._set_perch(None)
        self._set_motion(("air", AirState(self.foot[0], self.foot[1], direction * 140, -420), current.window_id,
                          self._perches()))

    def choose_perch(self) -> Optional[Perch]:
        """Okno, na które da się wskoczyć na bieżącym ekranie."""
        if self.perch is not None:
            return None
        b = bounds_for(self.foot[0], self.foot[1] - 1, self.size)
        s = self.size
        candidates = [p for p in physics.perches_from_windows(self.window_rects())
                      if min(p.max_x - s * 0.3, b.max_x) - max(p.min_x + s * 0.3, b.min_x) >= s * 0.3
                      and p.top < b.floor - s * 0.7
                      and p.top - s * 0.98 >= b.visible.top
                      and b.floor - p.top < 900]
        return random.choice(candidates) if candidates else None

    def jump(self, target: Perch) -> None:
        b = bounds_for(self.foot[0], self.foot[1] - 1, self.size)
        low = max(target.min_x + self.size * 0.3, b.min_x)
        high = max(low, min(target.max_x - self.size * 0.3, b.max_x))
        dest = (clamp(self.foot[0] + random.uniform(-60, 60), low, high), target.top)
        distance = math.hypot(dest[0] - self.foot[0], dest[1] - self.foot[1])
        duration = min(1.0, max(0.5, 0.45 + distance / 1400))
        vx, vy = physics.jump_velocity(self.foot[0], self.foot[1], dest[0], dest[1], duration)
        self._set_facing(dest[0] < self.foot[0])
        self._set_stepping(False)
        self._set_motion(("jump", {"from": self.foot, "to": dest, "perch": target, "vx": vx, "vy": vy,
                                   "t": 0.0, "duration": duration}))

    def summon(self) -> None:
        """Smoczek przy kursorze (potem spada na podłogę)."""
        cursor = QCursor.pos()
        b = bounds_for(cursor.x(), cursor.y(), self.size)
        self._set_perch(None)
        self.stop_motion()
        self.foot = (clamp(cursor.x(), b.min_x, b.max_x), clamp(cursor.y() + self.size * 0.45, b.ceiling, b.floor))
        self._apply_position()
        if not self.visible or not self.window.isVisible():
            self.visible = True
            self._pointer.start()
            self._screens_timer.start()
            self._fade_in()
        self.refresh()

    def follow_cursor_screen_if_needed(self) -> bool:
        """Kursor na innym monitorze – smoczek „przenosi się” tam (zanika i pojawia się)."""
        if self.is_dragging:
            return False
        cursor = QCursor.pos()
        mine = screen_at(self.foot[0], self.foot[1] - 1)
        target = QGuiApplication.screenAt(cursor)
        if target is None or target == mine:
            return False
        self._set_perch(None)
        self.stop_motion()
        b = physics.bounds(_rect(target.geometry()), _rect(target.availableGeometry()), self.size)
        destination = (clamp(cursor.x(), b.min_x, b.max_x), b.floor)
        start = time.monotonic()

        def fade_out() -> None:
            t = min(1.0, (time.monotonic() - start) / 0.2)
            self.window.setWindowOpacity(1 - t)
            if t < 1:
                QTimer.singleShot(16, fade_out)
                return
            self.foot = destination
            self._apply_position()
            self.brain.particles.puff(50, 70)
            self._fade_in()
            self.refresh()
        fade_out()
        return True

    def ensure_on_screen(self) -> None:
        """Po zmianie monitorów albo wybudzeniu: smoczek wraca na widoczny ekran."""
        if not self.visible or self.is_dragging:
            return
        x, y = self.foot
        if not any(s.geometry().adjusted(-1, -1, 1, 1).contains(QPoint(int(x), int(y) - 1))
                   for s in QGuiApplication.screens()):
            self._set_perch(None)
            self.stop_motion()
            screen = QGuiApplication.primaryScreen()
            b = physics.bounds(_rect(screen.geometry()), _rect(screen.availableGeometry()), self.size)
            self.foot = (clamp((b.visible.left + b.visible.right) / 2, b.min_x, b.max_x), b.floor)
            self.brain.rest()
        self._clamp_foot()
        self._apply_position()

    def _clamp_foot(self) -> None:
        b = bounds_for(self.foot[0], self.foot[1] - 1, self.size)
        x = clamp(self.foot[0], b.min_x, b.max_x)
        airborne = self.motion is not None and self.motion[0] in ("air", "jump")
        if self.perch is None and not airborne and not self.is_dragging:
            y = b.floor
        else:
            y = clamp(self.foot[1], min(b.ceiling, b.floor), b.floor)
        self.foot = (x, y)

    # ---------- siedzenie na oknie ----------

    def _set_perch(self, perch: Optional[Perch]) -> None:
        self.perch = perch
        perched = perch is not None
        if self.brain.perched != perched:
            self.brain.perched = perched
        self._perch_timer.stop()
        if perched:
            self._perch_timer.start(1000)

    def _check_perch(self) -> None:
        """Okno się przesunęło – smoczek jedzie razem z nim; zniknęło – spada."""
        old = self.perch
        if old is None or self.is_dragging:
            return
        if self.motion is not None:
            self._perch_timer.start(1000)
            return
        current = next((p for p in physics.perches_from_windows(self.window_rects())
                        if p.window_id == old.window_id), None)
        if current is None:
            self._perch_vanished()
            return
        now = time.monotonic()
        dx = current.frame.left - old.frame.left
        dy = current.frame.top - old.frame.top
        x = self.foot[0]
        if abs(dx) > 0.5 or abs(dy) > 0.5:
            x += dx
            self._perch_fast_until = now + 1.5
        self.foot = (x, current.top)
        b = bounds_for(x, current.top - 1, self.size)
        margin = self.size * 0.15
        if (x < current.min_x + margin or x > current.max_x - margin
                or current.top - self.size * 0.98 < b.visible.top - 1 or current.top > b.floor):
            self._perch_vanished()
            return
        self.perch = current
        self._apply_position()
        self._perch_timer.start(50 if now < self._perch_fast_until else 1000)

    def _perch_vanished(self) -> None:
        self._set_perch(None)
        self.brain.perch_lost()

    # ---------- mysz ----------

    def pointer_moved(self) -> None:
        if not self.visible:
            return
        p = QCursor.pos()
        x, y = float(p.x()), float(p.y())
        if (x, y) == self._last_pointer:
            return
        now = time.monotonic()
        self._refresh_hover(x, y)
        dt = now - self._last_pointer_time
        px, py = self._last_pointer
        distance = math.hypot(x - px, y - py)
        self._last_pointer, self._last_pointer_time = (x, y), now
        if not 0.001 < dt < 0.3 or self.is_dragging:
            return
        speed = distance / dt
        self._detect_petting(x, y, distance, speed, now)
        self._detect_wiggle(x, y, px, py, distance, speed, now)

    def _detect_petting(self, x: float, y: float, distance: float, speed: float, now: float) -> None:
        """Głaskanie: powolne ruchy kursora nad smoczkiem."""
        if not self.dragon_contains(x, y):
            return
        if now - self._last_pet_sample > 0.7:
            self._pet_distance = 0
        self._last_pet_sample = now
        if not 15 < speed < 450:
            if speed >= 450:
                self._pet_distance = 0
            return
        self._pet_distance += distance
        if self._pet_distance > self.size * 1.3:
            self._pet_distance = self.size * 0.6
            self.brain.petting_detected()

    def _detect_wiggle(self, x: float, y: float, px: float, py: float, distance: float, speed: float,
                       now: float) -> None:
        """Szybkie kręcenie kursorem blisko smoczka (sumujemy drogę i skręty)."""
        if now - self._last_fast_time > 0.45:
            self._fast_path = self._fast_turning = 0.0
            self._last_heading = None
        cx, cy = self.foot[0], self.foot[1] - self.size * 0.45
        near = math.hypot(x - cx, y - cy) < max(170, self.size * 1.8)
        if not near or speed <= 900:
            return
        self._last_fast_time = now
        heading = math.atan2(y - py, x - px)
        if self._last_heading is not None:
            turn = abs(heading - self._last_heading)
            if turn > math.pi:
                turn = 2 * math.pi - turn
            self._fast_turning += turn
        self._last_heading = heading
        self._fast_path += distance
        if self._fast_path > 1200 and self._fast_turning > 2 * math.pi:
            self._fast_path = self._fast_turning = 0.0
            self.brain.cursor_wiggled()

    def mouse_down(self, p: QPointF) -> None:
        self._press = (p.x(), p.y())
        self._grab = (p.x() - self.foot[0], p.y() - self.foot[1])
        self._drag_samples = [(p.x(), p.y(), time.monotonic())]

    def double_click(self) -> None:
        self._press = None
        self.brain.double_clicked()

    def mouse_dragged(self, p: QPointF) -> None:
        if self._press is None:
            return
        x, y = p.x(), p.y()
        if not self.is_dragging:
            if math.hypot(x - self._press[0], y - self._press[1]) <= 4:
                return
            self.is_dragging = True
            self._set_perch(None)
            self._set_stepping(False)
            self._set_motion(None)
            self.brain.drag_began()
        b = bounds_for(x, y, self.size)
        self.foot = (clamp(x - self._grab[0], b.min_x, b.max_x),
                     clamp(y - self._grab[1], min(b.ceiling, b.floor), b.floor))
        now = time.monotonic()
        self._drag_samples.append((x, y, now))
        self._drag_samples = [s for s in self._drag_samples if now - s[2] <= 0.12]
        self._apply_position()

    def mouse_up(self, p: QPointF) -> None:
        press, self._press = self._press, None
        if not self.is_dragging:
            if press is not None:
                self.brain.clicked(p.x())
            return
        self.is_dragging = False
        vx = vy = 0.0
        if len(self._drag_samples) >= 2:
            (x0, y0, t0), (x1, y1, t1) = self._drag_samples[0], self._drag_samples[-1]
            if t1 - t0 > 0.01:
                vx, vy = (x1 - x0) / (t1 - t0), (y1 - y0) / (t1 - t0)
        self._drag_samples.clear()
        self.brain.drag_ended(clamp(vx, -1400, 1400), clamp(vy, -1400, 1400))
        self._refresh_hover()
