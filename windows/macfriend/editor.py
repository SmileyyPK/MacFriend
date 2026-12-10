"""Edytor wyglądu: po lewej żywy podgląd, po prawej panel z sekcjami (odpowiednik EditorView.swift)."""

from __future__ import annotations

import math
import random
import time
from pathlib import Path
from typing import TYPE_CHECKING, Callable, Optional

from PySide6.QtCore import QPointF, QRectF, Qt, QTimer
from PySide6.QtGui import QColor, QFont, QKeySequence, QPainter, QPen, QPixmap, QRadialGradient, QShortcut
from PySide6.QtWidgets import (QColorDialog, QFileDialog, QFrame, QGridLayout, QHBoxLayout, QLabel, QPushButton,
                               QScrollArea, QVBoxLayout, QWidget)

from . import theme
from .appearance import (BUILT_IN_PRESETS, HORN_STYLES, ISKRA, NO_EXTRAS, RANGES, RGBA, TAIL_TIPS,
                         DragonAppearance, SeasonalExtras)
from .drawing import Geometry, IdleMotion, Pose, draw_dragon
from .effects import ParticleEmitter
from .pixel import full_dragon
from .theme import (BG, BG_2, DIM, LINE, LINE_2, MUTED, PANEL, PANEL_2, RED, RED_LINE, RED_SOFT, TEXT, Section,
                    Segments, Switch)

if TYPE_CHECKING:
    from .app import MacFriendApp


class DragonWidget(QWidget):
    """Gładki smoczek (edytor, miniaturki presetów). `animated=False` = statyczna miniaturka."""

    def __init__(self, appearance: DragonAppearance, size: float, animated: bool = True,
                 extras: SeasonalExtras = NO_EXTRAS) -> None:
        super().__init__()
        self.appearance = appearance
        self.extras = extras
        self.size_ = size
        self.animated = animated
        self.pose = Pose()
        self.particles: Optional[ParticleEmitter] = None
        self.zzz = False
        self._blink_until = 0.0
        self._next_blink = time.monotonic() + random.uniform(2, 6)
        self.setFixedSize(round(size * 1.6), round(size * 1.5))
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.setStyleSheet("background: transparent;")
        self._timer = QTimer(self)
        self._timer.timeout.connect(self.update)
        if animated:
            self._timer.start(33)

    def set_appearance(self, appearance: DragonAppearance, extras: SeasonalExtras) -> None:
        self.appearance, self.extras = appearance, extras
        self.update()

    def paintEvent(self, _event) -> None:
        now = time.monotonic()
        if self.animated and now >= self._next_blink:
            self._blink_until = now + 0.14
            self._next_blink = now + random.uniform(2, 6)
        qp = QPainter(self)
        qp.setRenderHint(QPainter.Antialiasing)
        s = self.size_
        u = s / 100
        # Pole 100×100 leży na dole, pośrodku płótna.
        qp.translate(s * 0.3, s * 0.5)
        qp.save()
        qp.scale(u, u)
        pose = self.pose
        qp.translate(0, -pose.hop)
        if pose.sitting:
            qp.translate(50, 100)
            qp.scale(1.03, 0.95)
            qp.translate(-50, -100)
        if pose.facing_left:
            qp.translate(100, 0)
            qp.scale(-1, 1)
        motion = IdleMotion.at(now, pose, self.animated)
        draw_dragon(qp, self.appearance, pose, self.extras, motion, now < self._blink_until)
        qp.restore()
        if self.particles is not None:
            self.particles.paint(qp, QPointF(0, 0), u)
        if self.zzz:
            self._paint_zzz(qp, u, now)
        qp.end()

    def _paint_zzz(self, qp: QPainter, u: float, now: float) -> None:
        origin = Geometry(self.appearance).head(15, -18)
        for index in range(3):
            phase = ((now - index * 0.9) % 2.7) / 2.7
            eased = 1 - (1 - phase) ** 2
            alpha = 0.95 * (phase / 0.12 if phase < 0.12 else 1 - (phase - 0.12) / 0.88)
            font = QFont("Arial Rounded MT Bold")
            font.setPixelSize(max(9, round((8 + index * 2.5) * u)))
            font.setWeight(QFont.Black)
            qp.setFont(font)
            x = (origin.x() + 18 * eased) * u
            y = (origin.y() - 28 * eased) * u
            qp.setPen(QColor(255, 255, 255, int(200 * alpha)))
            qp.drawText(QPointF(x + 1, y + 1), "z")
            qp.setPen(QColor(77, 77, 77, int(255 * alpha)))
            qp.drawText(QPointF(x, y), "z")


class Stage(QFrame):
    """Tło „sceny” podglądu: ciemna karta z czerwoną poświatą i delikatną siatką – jak na stronie."""

    def paintEvent(self, _event) -> None:
        qp = QPainter(self)
        qp.setRenderHint(QPainter.Antialiasing)
        rect = QRectF(self.rect()).adjusted(0.5, 0.5, -0.5, -0.5)
        qp.setPen(Qt.NoPen)
        qp.setBrush(QColor(PANEL))
        qp.drawRoundedRect(rect, 18, 18)
        glow = QRadialGradient(QPointF(rect.width() / 2, rect.height() * 0.38), 200)
        glow.setColorAt(0, QColor(255, 42, 61, 71))
        glow.setColorAt(1, QColor(255, 42, 61, 0))
        qp.setBrush(glow)
        qp.drawRoundedRect(rect, 18, 18)
        qp.setPen(QPen(QColor(255, 255, 255, 9), 1))
        for x in range(24, int(rect.width()), 24):
            qp.drawLine(x, 1, x, int(rect.height()) - 1)
        for y in range(24, int(rect.height()), 24):
            qp.drawLine(1, y, int(rect.width()) - 1, y)
        qp.setPen(QPen(QColor(LINE_2), 1))
        qp.drawLine(int(rect.width() * 0.15), int(rect.height()) - 30, int(rect.width() * 0.85), int(rect.height()) - 30)
        shadow = QRadialGradient(QPointF(rect.width() / 2, rect.height() - 31), rect.width() * 0.25)
        shadow.setColorAt(0, QColor(0, 0, 0, 170))
        shadow.setColorAt(1, QColor(0, 0, 0, 0))
        qp.setPen(Qt.NoPen)
        qp.setBrush(shadow)
        qp.drawEllipse(QPointF(rect.width() / 2, rect.height() - 31), rect.width() * 0.35, 9)
        qp.setPen(QPen(QColor(LINE), 1))
        qp.setBrush(Qt.NoBrush)
        qp.drawRoundedRect(rect, 18, 18)
        qp.end()


def pixel_pixmap(image, height: int) -> QPixmap:
    scaled = image.scaledToHeight(height * 2, Qt.FastTransformation)  # bez wygładzania
    pix = QPixmap.fromImage(scaled)
    pix.setDevicePixelRatio(2)
    return pix


class ColorButton(QPushButton):
    """Próbnik koloru: kwadracik w kolorze i okno wyboru po kliknięciu."""

    def __init__(self, value: RGBA, title: str, on_change: Callable[[RGBA], None]) -> None:
        super().__init__()
        self.title = title
        self.on_change = on_change
        self.setCursor(Qt.PointingHandCursor)
        self.setFixedSize(38, 24)
        self.clicked.connect(self._pick)
        self.set_value(value)

    def set_value(self, value: RGBA) -> None:
        self.value = value
        self.setStyleSheet(f"QPushButton {{ background: {value.to_hex()}; border: 1px solid {LINE_2}; border-radius: 6px; }}"
                           f"QPushButton:hover {{ border-color: {TEXT}; }}"
                           f"QPushButton:disabled {{ background: {PANEL_2}; border-color: {LINE}; }}")

    def _pick(self) -> None:
        start = QColor(self.value.to_hex())
        chosen = QColorDialog.getColor(start, self.window(), self.title)
        if chosen.isValid():
            rgba = RGBA(chosen.redF(), chosen.greenF(), chosen.blueF())
            self.set_value(rgba)
            self.on_change(rgba)


class EditorWindow(QWidget):
    PREVIEW_SIZE = 230

    def __init__(self, app: "MacFriendApp") -> None:
        super().__init__()
        self.app = app
        self.store = app.appearance
        self.draft = self.store.current
        self.mode = "idle"
        self.show_seasonal = True
        self._building = False
        self.setWindowTitle("Edytor wyglądu – MacFriend")
        self.setWindowIcon(theme.app_icon())
        self.resize(940, 700)
        self.setMinimumSize(900, 640)

        root = QHBoxLayout(self)
        root.setContentsMargins(0, 0, 0, 0)
        root.setSpacing(0)
        root.addWidget(self._preview_pane())
        right = QVBoxLayout()
        right.setSpacing(0)
        self.scroll = QScrollArea()
        self.scroll.setWidgetResizable(True)
        self.scroll.setFrameShape(QFrame.NoFrame)
        right.addWidget(self.scroll, 1)
        right.addWidget(self._bottom_bar())
        root.addLayout(right, 1)
        self._build_form()

        QShortcut(QKeySequence.Save, self, activated=self._save)
        self._joy = QTimer(self)
        self._joy.timeout.connect(self._joy_tick)
        self.store.on_change(self._store_changed)
        self._refresh()

    # ---------- podgląd ----------

    def _preview_pane(self) -> QWidget:
        pane = QFrame()
        pane.setObjectName("pane")
        pane.setFixedWidth(340)
        pane.setStyleSheet(f"QFrame#pane {{ background: {BG_2}; border-right: 1px solid {LINE}; }}"
                           f"QFrame#pane QWidget {{ background: {BG_2}; }}")
        col = QVBoxLayout(pane)
        col.setContentsMargins(24, 14, 24, 20)
        col.setSpacing(16)
        head = QVBoxLayout()
        head.setSpacing(4)
        head.addWidget(theme.mono_label("Podgląd na żywo"))
        self.name_label = QLabel()
        self.name_label.setFont(theme.sans(28, QFont.Bold))
        head.addWidget(self.name_label)
        col.addLayout(head)

        self.stage = Stage()
        self.stage.setFixedSize(292, 316)
        self.dragon = DragonWidget(self.draft, self.PREVIEW_SIZE)
        self.dragon.particles = ParticleEmitter()
        self.dragon.setParent(self.stage)
        self.dragon.move((292 - self.dragon.width()) // 2, 316 - 26 - self.dragon.height())
        col.addWidget(self.stage)

        self.mode_segments = Segments([("idle", "Spoczynek"), ("walking", "Chodzenie"), ("sleeping", "Spanie"),
                                       ("joy", "Radość")], "idle", fill=True)
        self.mode_segments.setFixedWidth(292)
        self.mode_segments.changed.connect(self._set_mode)
        col.addWidget(self.mode_segments)

        seasonal, self.seasonal_switch = theme.switch_row("Pokaż dodatki sezonowe", True, self._set_seasonal)
        seasonal.setFixedWidth(292)
        col.addWidget(seasonal)

        card = QFrame()
        card.setObjectName("pixcard")
        card.setFixedWidth(292)
        card.setStyleSheet(f"QFrame#pixcard {{ background: {PANEL}; border: 1px solid {LINE}; border-radius: 14px; }}"
                           f"QFrame#pixcard QWidget {{ background: {PANEL}; }}")
        inner = QVBoxLayout(card)
        inner.setContentsMargins(14, 14, 14, 14)
        inner.setSpacing(8)
        inner.addWidget(theme.mono_label("Tak wygląda na pulpicie · pixel art", size=10))
        self.pixel_label = QLabel()
        self.pixel_label.setAlignment(Qt.AlignCenter)
        self.pixel_label.setFixedHeight(96)
        inner.addWidget(self.pixel_label)
        col.addWidget(card)
        col.addStretch(1)

        self._walk = QTimer(self)
        self._walk.timeout.connect(self._walk_tick)
        return pane

    def _extras(self) -> SeasonalExtras:
        return self.app.settings.seasonal_extras() if self.show_seasonal else NO_EXTRAS

    def _set_mode(self, mode: str) -> None:
        self.mode = mode
        pose = Pose()
        if mode == "walking":
            pose.walking = True
        elif mode == "sleeping":
            pose.mood, pose.sitting = "sleeping", True
        elif mode == "joy":
            pose.mood = "happy"
        self.dragon.pose = pose
        self.dragon.zzz = mode == "sleeping"
        self.dragon.particles.clear()
        if mode == "walking":
            self._walk.start(33)
        else:
            self._walk.stop()
        if mode == "joy":
            self._joy_tick()
            self._joy.start(1600)
        else:
            self._joy.stop()
        self.dragon.update()

    def _walk_tick(self) -> None:
        self.dragon.pose.walk_phase = time.monotonic() * 9

    def _joy_tick(self) -> None:
        """Radość: dym, iskierki i podskok (co 1,6 s)."""
        g = Geometry(self.draft)
        f = g.face(4, 6)
        self.dragon.particles.smoke(f.x(), f.y(), False)
        self.dragon.particles.sparks(g.head_center.x(), g.head_center.y(), 5)
        start = time.monotonic()

        def hop() -> None:
            t = time.monotonic() - start
            if self.mode != "joy":
                self.dragon.pose.hop = 0
                return
            if t < 0.2:
                self.dragon.pose.hop = 14 * (1 - (1 - t / 0.2) ** 2)
            elif t < 0.38:
                k = (t - 0.2) / 0.18
                self.dragon.pose.hop = 14 * (1 - k * k)
            else:
                self.dragon.pose.hop = 0
                return
            QTimer.singleShot(16, hop)
        hop()

    def _set_seasonal(self, value: bool) -> None:
        self.show_seasonal = value
        self._refresh()

    # ---------- formularz ----------

    def _build_form(self) -> None:
        self._building = True
        page = QWidget()
        col = QVBoxLayout(page)
        col.setContentsMargins(32, 14, 32, 32)
        col.setSpacing(30)
        col.addWidget(theme.brand_bar("MacFriend", "Edytor · Windows"))
        col.addWidget(theme.page_title("Edytor Iskry", "Kolory, kształt i dodatki. Podgląd zmienia się od razu, "
                                       "a po zapisaniu przebiera się też smoczek na pulpicie."))
        col.addWidget(self._presets_section())

        s = Section("02", "Imię smoczka")
        self.name_field = theme.text_field(self.draft.name, "np. Iskra", lambda v: self._change(name=v))
        self.name_field.setMaxLength(24)
        s.add(theme.padded(self.name_field))
        col.addWidget(s)

        s = Section("03", "Kolory")
        grid_box = QWidget()
        grid = QGridLayout(grid_box)
        grid.setContentsMargins(0, 4, 0, 4)
        grid.setHorizontalSpacing(28)
        grid.setVerticalSpacing(0)
        self.color_buttons: dict[str, ColorButton] = {}
        colors = [("Ciało", "bodyColor"), ("Brzuszek", "bellyColor"), ("Skrzydła", "wingColor"),
                  ("Różki", "hornColor"), ("Oczy", "eyeColor"), ("Płomyk ogona", "flameColor")]
        for i, (title, key) in enumerate(colors):
            grid.addWidget(self._color_row(title, key), (i // 2) * 2, i % 2)
            if i % 2 == 1 and i < len(colors) - 1:
                grid.addWidget(theme.divider(), (i // 2) * 2 + 1, 0, 1, 2)
        s.add(grid_box)
        col.addWidget(s)

        s = Section("04", "Kształt")
        self.sliders = {}
        for title, key in [("Rozmiar całości", "size"), ("Pulchność ciała", "plumpness"), ("Wielkość głowy", "headSize"),
                           ("Wielkość oczu", "eyeSize"), ("Rozmiar skrzydeł", "wingSize"), ("Długość ogona", "tailLength")]:
            low, high = RANGES[key]
            widget, slider = theme.percent_row(title, getattr(self.draft, key), low, high,
                                               lambda v, k=key: self._change(**{k: v}))
            self.sliders[key] = slider
            s.add(widget)
        col.addWidget(s)

        s = Section("05", "Różki")
        self.horn_segments = Segments(list(HORN_STYLES.items()), self.draft.hornStyle)
        self.horn_segments.changed.connect(lambda v: self._change(hornStyle=v))
        s.add_row("Rodzaj", self.horn_segments)
        low, high = RANGES["hornLength"]
        widget, self.sliders["hornLength"] = theme.percent_row("Długość", self.draft.hornLength, low, high,
                                                                lambda v: self._change(hornLength=v))
        s.add(widget)
        col.addWidget(s)

        s = Section("06", "Końcówka ogona")
        self.tail_segments = Segments(list(TAIL_TIPS.items()), self.draft.tailTip)
        self.tail_segments.changed.connect(lambda v: self._change(tailTip=v))
        s.add_row("Końcówka", self.tail_segments)
        col.addWidget(s)

        s = Section("07", "Detale")
        details = QWidget()
        grid = QGridLayout(details)
        grid.setContentsMargins(0, 0, 0, 0)
        grid.setHorizontalSpacing(28)
        self.switches: dict[str, Switch] = {}
        for i, (title, key) in enumerate([("Rumieńce", "blush"), ("Piegi", "freckles"),
                                          ("Paski na brzuszku", "bellyStripes"), ("Kiełki", "fangs")]):
            widget, switch = theme.switch_row(title, getattr(self.draft, key), lambda v, k=key: self._change(**{k: v}))
            self.switches[key] = switch
            grid.addWidget(widget, i // 2, i % 2)
        s.add(details)
        col.addWidget(s)

        s = Section("08", "Dodatki")
        for title, key, color_key in [("Szalik", "scarf", "scarfColor"), ("Czapka z pomponem", "hat", "hatColor"),
                                      ("Kokardka", "bow", "bowColor"), ("Okulary", "glasses", "glassesColor"),
                                      ("Korona", "crown", "crownColor")]:
            s.add(self._accessory_row(title, key, color_key))
        col.addWidget(s)
        col.addStretch(1)
        self.scroll.setWidget(page)
        self._building = False

    def _color_row(self, title: str, key: str) -> QWidget:
        widget = QWidget()
        row = QHBoxLayout(widget)
        row.setContentsMargins(0, 8, 0, 8)
        row.setSpacing(10)
        label = QLabel(title)
        label.setFont(theme.sans(13.5))
        row.addWidget(label)
        row.addStretch(1)
        hex_label = theme.mono_label(getattr(self.draft, key).to_hex(), DIM)
        row.addWidget(hex_label)
        button = ColorButton(getattr(self.draft, key), title, lambda c, k=key: self._change(**{k: c}))
        button.hex_label = hex_label  # type: ignore[attr-defined]
        self.color_buttons[key] = button
        row.addWidget(button)
        return widget

    def _accessory_row(self, title: str, key: str, color_key: str) -> QWidget:
        switch = Switch(getattr(self.draft, key))
        button = ColorButton(getattr(self.draft, color_key), f"Kolor: {title}",
                             lambda c, k=color_key: self._change(**{k: c}))
        button.hex_label = None  # type: ignore[attr-defined]
        self.color_buttons[color_key] = button
        self.switches[key] = switch
        switch.toggled.connect(lambda v, k=key: self._change(**{k: v}))
        box = QWidget()
        lay = QHBoxLayout(box)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(12)
        lay.addWidget(button)
        lay.addWidget(switch)
        widget = theme.row(title, box)
        widget.title_label.mousePressEvent = lambda _e: switch.toggle()  # type: ignore[attr-defined]
        return widget

    def _presets_section(self) -> Section:
        s = Section("01", "Presety")
        tiles = QWidget()
        row = QHBoxLayout(tiles)
        row.setContentsMargins(0, 12, 0, 12)
        row.setSpacing(10)
        self.preset_tiles: list[tuple[QPushButton, DragonAppearance]] = []
        for preset in BUILT_IN_PRESETS:
            tile = QPushButton()
            tile.setCursor(Qt.PointingHandCursor)
            tile.setFixedHeight(118)
            inner = QVBoxLayout(tile)
            inner.setContentsMargins(4, 6, 4, 10)
            inner.setSpacing(0)
            mini = DragonWidget(preset, 56, animated=False)
            mini.setAttribute(Qt.WA_TransparentForMouseEvents)
            inner.addWidget(mini, 0, Qt.AlignHCenter)
            name = QLabel(preset.name)
            name.setAlignment(Qt.AlignCenter)
            name.setFont(theme.sans(12.5, QFont.Medium))
            name.setAttribute(Qt.WA_TransparentForMouseEvents)
            inner.addWidget(name)
            tile.name_label = name  # type: ignore[attr-defined]
            tile.clicked.connect(lambda _=False, p=preset: self._load(p))
            tile.setToolTip(f"Wczytaj preset {preset.name}")
            row.addWidget(tile)
            self.preset_tiles.append((tile, preset))
        s.add(tiles)

        self.custom_box = QWidget()
        self.custom_layout = QVBoxLayout(self.custom_box)
        self.custom_layout.setContentsMargins(0, 0, 0, 0)
        self.custom_layout.setSpacing(0)
        s.body.addWidget(self.custom_box)

        save_row = QWidget()
        lay = QHBoxLayout(save_row)
        lay.setContentsMargins(0, 12, 0, 12)
        lay.setSpacing(10)
        self.preset_title = theme.text_field("", self.draft.name, lambda _v: None)
        lay.addWidget(self.preset_title, 1)
        lay.addWidget(theme.ghost_button("Zapisz jako preset", self._add_preset))
        s.add(save_row)

        files = QWidget()
        lay = QHBoxLayout(files)
        lay.setContentsMargins(0, 12, 0, 12)
        lay.setSpacing(10)
        lay.addWidget(theme.ghost_button("Eksportuj do pliku…", self._export))
        lay.addWidget(theme.ghost_button("Importuj z pliku…", self._import))
        lay.addStretch(1)
        lay.addWidget(theme.mono_label(".json", DIM))
        s.add(files)
        self._rebuild_custom()
        return s

    def _rebuild_custom(self) -> None:
        while self.custom_layout.count():
            item = self.custom_layout.takeAt(0)
            if item.widget():
                item.widget().deleteLater()
        for preset in self.store.custom_presets:
            self.custom_layout.addWidget(theme.divider())
            row = QWidget()
            lay = QHBoxLayout(row)
            lay.setContentsMargins(0, 9, 0, 9)
            lay.setSpacing(12)
            tile = QFrame()
            tile.setFixedSize(36, 36)
            tile.setStyleSheet(f"background: {theme.ICON_TILE}; border-radius: 9px;")
            mini = DragonWidget(preset.appearance, 22, animated=False)
            mini.setParent(tile)
            mini.move((36 - mini.width()) // 2, 36 - mini.height() - 1)
            lay.addWidget(tile)
            title = QLabel(preset.title)
            title.setFont(theme.sans(13.5, QFont.Medium))
            lay.addWidget(title, 1)
            lay.addWidget(theme.ghost_button("Wczytaj", lambda p=preset: self._load(p.appearance), compact=True))
            delete = theme.ghost_button("Usuń", lambda p=preset: self.store.delete_preset(p.id), compact=True,
                                        danger=True)
            delete.setToolTip("Usuń preset")
            lay.addWidget(delete)
            self.custom_layout.addWidget(row)

    # ---------- zmiany ----------

    def _change(self, **changes) -> None:
        if self._building:
            return
        self.draft = self.draft.with_(**changes)
        self._refresh(form=False)

    def _load(self, appearance: DragonAppearance) -> None:
        self.draft = appearance
        self._refresh()

    def _sync_form(self) -> None:
        d = self.draft
        self._building = True
        if self.name_field.text() != d.name:
            self.name_field.setText(d.name)
        for key, button in self.color_buttons.items():
            button.set_value(getattr(d, key))
        for key, slider in self.sliders.items():
            slider.set_value(getattr(d, key))
        for key, switch in self.switches.items():
            switch.blockSignals(True)
            switch.setChecked(getattr(d, key))
            switch.blockSignals(False)
            switch.update()
        self.horn_segments.select(d.hornStyle)
        self.tail_segments.select(d.tailTip)
        self._building = False

    def _refresh(self, form: bool = True) -> None:
        d = self.draft
        if form:
            self._sync_form()
        for key, button in self.color_buttons.items():
            if getattr(button, "hex_label", None) is not None:
                button.hex_label.setText(getattr(d, key).to_hex())
        for key, color_key in [("scarf", "scarfColor"), ("hat", "hatColor"), ("bow", "bowColor"),
                               ("glasses", "glassesColor"), ("crown", "crownColor")]:
            self.color_buttons[color_key].setEnabled(getattr(d, key))
        name = d.name.strip() or " "
        self.name_label.setText(f'{name}<span style="color:{RED}">.</span>' if d.name.strip() else " ")
        extras = self._extras()
        self.dragon.set_appearance(d, extras)
        self.pixel_label.setPixmap(pixel_pixmap(full_dragon(d, extras), 96))
        for tile, preset in self.preset_tiles:
            selected = d == preset
            tile.setStyleSheet(
                f"QPushButton {{ background: {RED_SOFT if selected else BG}; border: 1px solid "
                f"{RED_LINE if selected else LINE}; border-radius: 14px; }}"
                f"QPushButton:hover {{ background: {RED_SOFT if selected else PANEL_2}; border-color: "
                f"{RED_LINE if selected else LINE_2}; }} QPushButton QWidget {{ background: transparent; }}")
            tile.name_label.setStyleSheet(f"color: {RED if selected else TEXT}; background: transparent;")
        changed = d != self.store.current
        self.unsaved.setVisible(changed)
        self.save_button.setEnabled(changed)

    def _store_changed(self) -> None:
        self._rebuild_custom()
        self._refresh(form=False)

    # ---------- dolny pasek ----------

    def _bottom_bar(self) -> QWidget:
        bar, lay = theme.footer_bar()
        lay.addWidget(theme.ghost_button("🎲 Losuj", lambda: self._load(DragonAppearance.random(self.draft.name))))
        lay.addWidget(theme.ghost_button("Przywróć Iskrę", lambda: self._load(ISKRA)))
        self.message = QLabel()
        self.message.setFont(theme.sans(12.5))
        self.message.setStyleSheet(f"color: {MUTED};")
        lay.addWidget(self.message, 1)
        self.unsaved = QWidget()
        u = QHBoxLayout(self.unsaved)
        u.setContentsMargins(0, 0, 0, 0)
        u.setSpacing(6)
        u.addWidget(theme.dot())
        u.addWidget(theme.mono_label("Niezapisane zmiany", RED))
        lay.addWidget(self.unsaved)
        self.save_button = theme.primary_button("Zapisz", self._save)
        self.save_button.setToolTip("Ctrl+S")
        lay.addWidget(self.save_button)
        return bar

    def _say(self, text: str) -> None:
        self.message.setText(text)

    def _save(self) -> None:
        if self.draft == self.store.current:
            return
        self.store.save(self.draft)
        self.draft = self.store.current
        self._say(f"Zapisano – {self.draft.name} już jest na pulpicie.")
        self._refresh()

    def _add_preset(self) -> None:
        title = self.preset_title.text()
        self.store.add_preset(self.draft, title)
        self._say(f"Dodano preset „{title or self.draft.name}”.")
        self.preset_title.clear()

    def _export(self) -> None:
        path, _ = QFileDialog.getSaveFileName(self, "Eksportuj smoczka", f"{self.draft.name}.json", "Smoczek (*.json)")
        if not path:
            return
        try:
            self.store.export(self.draft, Path(path))
            self._say(f"Wyeksportowano plik {Path(path).name}.")
        except OSError as error:
            self._say(f"Nie udało się zapisać pliku: {error}")

    def _import(self) -> None:
        path, _ = QFileDialog.getOpenFileName(self, "Importuj smoczka", "", "Smoczek (*.json)")
        if not path:
            return
        try:
            imported = self.store.import_appearance(Path(path))
        except (OSError, ValueError):
            self._say("To nie jest poprawny plik smoczka (.json).")
            return
        self.draft = imported
        self.store.add_preset(imported, imported.name)
        self._say(f"Wczytano smoczka „{imported.name}” i dodano go do presetów.")
        self._refresh()

    def showEvent(self, event) -> None:
        super().showEvent(event)
        if self.draft == self.store.current:
            self._refresh()
