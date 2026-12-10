"""Wygląd okien jak na stronie smileyy. i w wersji na Maca (ThemeControls.swift):
czarne tło, czerwony akcent, Space Grotesk w interfejsie i JetBrains Mono w drobnych etykietach."""

from __future__ import annotations

from pathlib import Path
from typing import Any, Callable, Optional, Sequence

from PySide6.QtCore import QRectF, QSize, Qt, Signal
from PySide6.QtGui import QColor, QFont, QFontDatabase, QIcon, QPainter, QPen
from PySide6.QtWidgets import (QAbstractButton, QButtonGroup, QComboBox, QFrame, QHBoxLayout, QLabel, QLineEdit,
                               QPushButton, QSizePolicy, QSlider, QSpinBox, QVBoxLayout, QWidget)

ASSETS = Path(__file__).resolve().parent / "assets"

BG = "#070708"
BG_2 = "#0c0c0e"
PANEL = "#101012"
PANEL_2 = "#151518"
LINE = "#1c1c1f"
LINE_2 = "#2e2e31"
TEXT = "#f5f5f6"
MUTED = "#a1a1aa"
DIM = "#63636c"
RED = "#ff2a3d"
RED_HOVER = "#ff4757"
RED_SOFT = "#26090c"
RED_LINE = "#7a1520"
ERROR_TEXT = "#fca5ad"
ON_RED = "#0a0a0a"
ICON_TILE = "#1a1a1d"

FONT_SANS = "Space Grotesk"
FONT_MONO = "JetBrains Mono"


def load_fonts() -> None:
    """Czcionki strony tylko dla tego programu (nic nie jest instalowane w systemie)."""
    global FONT_SANS, FONT_MONO
    families = set()
    for path in sorted((ASSETS / "fonts").glob("*.ttf")):
        font_id = QFontDatabase.addApplicationFont(str(path))
        if font_id >= 0:
            families.update(QFontDatabase.applicationFontFamilies(font_id))
    if "Space Grotesk" not in families:
        FONT_SANS = "Segoe UI"
    if "JetBrains Mono" not in families:
        FONT_MONO = "Consolas"


def sans(size: float, weight: QFont.Weight = QFont.Normal) -> QFont:
    font = QFont(FONT_SANS)
    font.setPixelSize(round(size))
    font.setWeight(weight)
    return font


def mono(size: float, weight: QFont.Weight = QFont.Normal) -> QFont:
    font = QFont(FONT_MONO)
    font.setPixelSize(round(size))
    font.setWeight(weight)
    return font


def apply(qt_app) -> None:
    """Czcionki, styl i domyślna czcionka całej aplikacji (rozmiary z setFont nie są nadpisywane)."""
    load_fonts()
    qt_app.setFont(sans(13))
    qt_app.setStyleSheet(stylesheet())


def app_icon() -> QIcon:
    return QIcon(str(ASSETS / "icon.png"))


def stylesheet() -> str:
    return f"""
    QWidget {{ background: {BG}; color: {TEXT}; }}
    QScrollArea, QScrollArea > QWidget > QWidget {{ background: transparent; border: none; }}
    QScrollBar:vertical {{ background: transparent; width: 10px; margin: 2px; }}
    QScrollBar::handle:vertical {{ background: {LINE_2}; border-radius: 3px; min-height: 30px; }}
    QScrollBar::handle:vertical:hover {{ background: {DIM}; }}
    QScrollBar::add-line, QScrollBar::sub-line, QScrollBar::add-page, QScrollBar::sub-page {{ height: 0; background: none; }}
    QToolTip {{ background: {PANEL_2}; color: {TEXT}; border: 1px solid {LINE_2}; padding: 4px 6px; }}
    QMenu {{ background: {PANEL}; color: {TEXT}; border: 1px solid {LINE_2}; padding: 4px; }}
    QMenu::item {{ padding: 6px 18px; border-radius: 6px; }}
    QMenu::item:selected {{ background: {RED_SOFT}; color: {TEXT}; }}
    QMenu::item:disabled {{ color: {DIM}; }}
    QMenu::separator {{ height: 1px; background: {LINE}; margin: 4px 8px; }}
    QLineEdit {{ background: {PANEL_2}; border: 1px solid {LINE_2}; border-radius: 9px; padding: 6px 10px;
                 selection-background-color: {RED}; selection-color: {ON_RED}; }}
    QLineEdit:focus {{ border-color: {RED}; }}
    QComboBox {{ background: {PANEL_2}; border: 1px solid {LINE_2}; border-radius: 8px; padding: 4px 10px;
                 font-family: "{FONT_MONO}"; font-size: 12px; min-width: 60px; }}
    QComboBox:hover {{ border-color: {DIM}; }}
    QComboBox::drop-down {{ border: none; width: 18px; }}
    QComboBox QAbstractItemView {{ background: {PANEL}; border: 1px solid {LINE_2}; selection-background-color: {RED_SOFT};
                                   outline: none; }}
    QSpinBox {{ background: {PANEL_2}; border: 1px solid {LINE_2}; border-radius: 8px; padding: 4px 8px;
                font-family: "{FONT_MONO}"; font-size: 12px; }}
    QSlider::groove:horizontal {{ height: 4px; background: {LINE_2}; border-radius: 2px; }}
    QSlider::sub-page:horizontal {{ background: {RED}; border-radius: 2px; }}
    QSlider::handle:horizontal {{ background: {TEXT}; width: 14px; height: 14px; margin: -6px 0; border-radius: 7px; }}
    QSlider::handle:horizontal:hover {{ background: #ffffff; }}
    """


# ---------- przyciski ----------

def primary_button(text: str, on_click: Callable[[], None]) -> QPushButton:
    button = QPushButton(text)
    button.setCursor(Qt.PointingHandCursor)
    button.setStyleSheet(f"""
        QPushButton {{ background: {RED}; color: {ON_RED}; border: none; border-radius: 10px; padding: 8px 16px;
                       font-weight: 700; }}
        QPushButton:hover {{ background: {RED_HOVER}; }}
        QPushButton:disabled {{ background: {RED_SOFT}; color: {RED_LINE}; }}""")
    button.clicked.connect(on_click)
    return button


def ghost_button(text: str, on_click: Callable[[], None], compact: bool = False, danger: bool = False) -> QPushButton:
    button = QPushButton(text)
    button.setCursor(Qt.PointingHandCursor)
    pad = "4px 10px" if compact else "8px 14px"
    hover = RED if danger else DIM
    button.setStyleSheet(f"""
        QPushButton {{ background: {PANEL_2}; color: {ERROR_TEXT if danger else TEXT}; border: 1px solid {LINE_2};
                       border-radius: {8 if compact else 10}px; padding: {pad}; font-size: {12 if compact else 13}px; }}
        QPushButton:hover {{ border-color: {hover}; background: #1d1d21; }}
        QPushButton:disabled {{ color: {DIM}; }}""")
    button.clicked.connect(on_click)
    return button


# ---------- napisy ----------

def mono_label(text: str, color: str = MUTED, size: int = 11) -> QLabel:
    label = QLabel(text.upper())
    label.setFont(mono(size, QFont.Medium))
    label.setStyleSheet(f"color: {color}; background: transparent; letter-spacing: 1px;")
    return label


def note(text: str, color: str = DIM) -> QLabel:
    label = QLabel(text)
    label.setWordWrap(True)
    label.setFont(sans(12))
    label.setStyleSheet(f"color: {color}; background: transparent;")
    return label


def brand_bar(name: str, subtitle: str) -> QWidget:
    """Ikona, nazwa z czerwoną kropką i drobna etykieta po prawej (jak BrandBar w Swifcie)."""
    bar = QWidget()
    bar.setStyleSheet("background: transparent;")
    row = QHBoxLayout(bar)
    row.setContentsMargins(0, 0, 0, 0)
    row.setSpacing(10)
    icon = QLabel()
    icon.setPixmap(app_icon().pixmap(QSize(26, 26)))
    row.addWidget(icon)
    title = QLabel(f'{name}<span style="color:{RED}">.</span>')
    title.setFont(sans(16, QFont.Bold))
    row.addWidget(title)
    row.addStretch(1)
    row.addWidget(mono_label(subtitle, DIM))
    return bar


def page_title(title: str, subtitle: str) -> QWidget:
    box = QWidget()
    box.setStyleSheet("background: transparent;")
    col = QVBoxLayout(box)
    col.setContentsMargins(0, 0, 0, 0)
    col.setSpacing(4)
    head = QLabel(title)
    head.setFont(sans(34, QFont.Bold))
    col.addWidget(head)
    sub = QLabel(subtitle)
    sub.setWordWrap(True)
    sub.setFont(sans(13))
    sub.setStyleSheet(f"color: {MUTED};")
    col.addWidget(sub)
    return box


# ---------- karty i wiersze ----------

class Section(QWidget):
    """Numer, tytuł i karta z zawartością (ThemedSection)."""

    def __init__(self, number: str, title: str) -> None:
        super().__init__()
        self.setStyleSheet("background: transparent;")
        col = QVBoxLayout(self)
        col.setContentsMargins(0, 0, 0, 0)
        col.setSpacing(10)
        head = QHBoxLayout()
        head.setSpacing(10)
        head.addWidget(mono_label(number, RED))
        label = QLabel(title)
        label.setFont(sans(17, QFont.Bold))
        head.addWidget(label)
        head.addStretch(1)
        col.addLayout(head)
        self.card = QFrame()
        self.card.setObjectName("card")
        self.card.setStyleSheet(f"QFrame#card {{ background: {PANEL}; border: 1px solid {LINE}; border-radius: 16px; }}"
                                f"QFrame#card QWidget {{ background: {PANEL}; }}")
        self.body = QVBoxLayout(self.card)
        self.body.setContentsMargins(16, 8, 16, 8)
        self.body.setSpacing(0)
        col.addWidget(self.card)
        self._items = 0

    def add(self, widget: QWidget) -> QWidget:
        if self._items:
            self.body.addWidget(divider())
        self.body.addWidget(widget)
        self._items += 1
        return widget

    def add_row(self, title: str, control: QWidget) -> QWidget:
        return self.add(row(title, control))


def divider() -> QFrame:
    line = QFrame()
    line.setFixedHeight(1)
    line.setStyleSheet(f"background: {LINE}; border: none;")
    return line


def row(title: str, control: Optional[QWidget] = None) -> QWidget:
    widget = QWidget()
    layout = QHBoxLayout(widget)
    layout.setContentsMargins(0, 10, 0, 10)
    layout.setSpacing(12)
    label = QLabel(title)
    label.setFont(sans(13.5))
    layout.addWidget(label)
    layout.addStretch(1)
    if control is not None:
        layout.addWidget(control)
    widget.title_label = label  # type: ignore[attr-defined]
    return widget


def padded(widget: QWidget, top: int = 10, bottom: int = 10) -> QWidget:
    box = QWidget()
    layout = QVBoxLayout(box)
    layout.setContentsMargins(0, top, 0, bottom)
    layout.addWidget(widget)
    return box


# ---------- przełącznik ----------

class Switch(QAbstractButton):
    """Przełącznik z czerwonym akcentem (AccentSwitch)."""

    def __init__(self, checked: bool = False) -> None:
        super().__init__()
        self.setCheckable(True)
        self.setChecked(checked)
        self.setCursor(Qt.PointingHandCursor)
        self.setFixedSize(40, 22)

    def paintEvent(self, _event) -> None:
        qp = QPainter(self)
        qp.setRenderHint(QPainter.Antialiasing)
        on = self.isChecked()
        enabled = self.isEnabled()
        track = QColor(RED if on else LINE_2)
        if not enabled:
            track.setAlphaF(0.35)
        qp.setPen(Qt.NoPen)
        qp.setBrush(track)
        qp.drawRoundedRect(QRectF(0, 1, 40, 20), 10, 10)
        knob = QColor(TEXT)
        if not enabled:
            knob.setAlphaF(0.5)
        qp.setBrush(knob)
        x = 22 if on else 2
        qp.drawEllipse(QRectF(x, 3, 16, 16))
        qp.end()


def switch_row(title: str, value: bool, on_change: Callable[[bool], None]) -> tuple[QWidget, Switch]:
    switch = Switch(value)
    switch.toggled.connect(on_change)
    widget = row(title, switch)
    widget.title_label.mousePressEvent = lambda _e: switch.isEnabled() and switch.toggle()  # type: ignore
    return widget, switch


# ---------- suwak z procentami ----------

class PercentSlider(QWidget):
    changed = Signal(float)

    def __init__(self, value: float, low: float, high: float) -> None:
        super().__init__()
        self.low, self.high = low, high
        layout = QHBoxLayout(self)
        layout.setContentsMargins(0, 0, 0, 0)
        layout.setSpacing(10)
        self.slider = QSlider(Qt.Horizontal)
        self.slider.setRange(round(low * 100), round(high * 100))
        self.slider.setFixedWidth(160)
        self.slider.setCursor(Qt.PointingHandCursor)
        self.value_label = QLabel()
        self.value_label.setFont(mono(12))
        self.value_label.setStyleSheet(f"color: {MUTED};")
        self.value_label.setFixedWidth(42)
        self.value_label.setAlignment(Qt.AlignRight | Qt.AlignVCenter)
        layout.addWidget(self.slider)
        layout.addWidget(self.value_label)
        self.set_value(value)
        self.slider.valueChanged.connect(self._moved)

    def set_value(self, value: float) -> None:
        self.slider.blockSignals(True)
        self.slider.setValue(round(value * 100))
        self.slider.blockSignals(False)
        self.value_label.setText(f"{round(value * 100)}%")

    def _moved(self, raw: int) -> None:
        self.value_label.setText(f"{raw}%")
        self.changed.emit(raw / 100)


def percent_row(title: str, value: float, low: float, high: float,
                on_change: Callable[[float], None]) -> tuple[QWidget, PercentSlider]:
    slider = PercentSlider(value, low, high)
    slider.changed.connect(on_change)
    return row(title, slider), slider


# ---------- segmenty ----------

class Segments(QWidget):
    """Kilka przycisków-pigułek, jeden wybrany (PillSegments)."""
    changed = Signal(str)

    def __init__(self, options: Sequence[tuple[str, str]], selected: str, fill: bool = False) -> None:
        super().__init__()
        self.setObjectName("segments")
        self.setStyleSheet(f"QWidget#segments {{ background: {PANEL_2}; border: 1px solid {LINE_2}; border-radius: 15px; }}")
        layout = QHBoxLayout(self)
        layout.setContentsMargins(3, 3, 3, 3)
        layout.setSpacing(2)
        self.group = QButtonGroup(self)
        self.buttons: dict[str, QPushButton] = {}
        for key, title in options:
            button = QPushButton(title)
            button.setCheckable(True)
            button.setCursor(Qt.PointingHandCursor)
            button.setFont(sans(12, QFont.Medium))
            button.setStyleSheet(f"""
                QPushButton {{ background: transparent; color: {MUTED}; border: none; border-radius: 12px;
                               padding: {"4px 4px" if fill else "4px 11px"}; }}
                QPushButton:hover {{ color: {TEXT}; }}
                QPushButton:checked {{ background: {RED}; color: {ON_RED}; font-weight: 700; }}
                QPushButton:disabled {{ color: {DIM}; }}""")
            if fill:
                button.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Fixed)
            self.group.addButton(button)
            self.buttons[key] = button
            layout.addWidget(button)
            button.clicked.connect(lambda _=False, k=key: self.changed.emit(k))
        self.select(selected)

    def select(self, key: str) -> None:
        if key in self.buttons:
            self.buttons[key].setChecked(True)


# ---------- lista i licznik ----------

def menu_field(options: Sequence[tuple[Any, str]], selected: Any, on_change: Callable[[Any], None]) -> QComboBox:
    box = QComboBox()
    box.setCursor(Qt.PointingHandCursor)
    for value, title in options:
        box.addItem(title, value)
    index = next((i for i, (v, _) in enumerate(options) if v == selected), 0)
    box.setCurrentIndex(index)
    box.currentIndexChanged.connect(lambda i: on_change(box.itemData(i)))
    return box


def stepper(value: int, low: int, high: int, unit: str, on_change: Callable[[int], None]) -> QSpinBox:
    box = QSpinBox()
    box.setRange(low, high)
    box.setValue(value)
    box.setSuffix(f" {unit}")
    box.valueChanged.connect(on_change)
    return box


def text_field(value: str, placeholder: str, on_change: Callable[[str], None]) -> QLineEdit:
    field = QLineEdit(value)
    field.setPlaceholderText(placeholder)
    field.textChanged.connect(on_change)
    return field


# ---------- stopka ----------

def footer_bar() -> tuple[QFrame, QHBoxLayout]:
    bar = QFrame()
    bar.setObjectName("footer")
    bar.setStyleSheet(f"QFrame#footer {{ background: {BG_2}; border-top: 1px solid {LINE}; }}"
                      f"QFrame#footer QWidget {{ background: {BG_2}; }}")
    layout = QHBoxLayout(bar)
    layout.setContentsMargins(24, 12, 24, 12)
    layout.setSpacing(10)
    return bar, layout


def dot(color: str = RED) -> QLabel:
    label = QLabel()
    label.setFixedSize(6, 6)
    label.setStyleSheet(f"background: {color}; border-radius: 3px;")
    return label
