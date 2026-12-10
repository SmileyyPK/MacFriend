"""Integracja z Windowsem przez WinAPI (ctypes): okna do siadania, bezczynność, „ograniczenie ruchu”,
przepuszczanie kliknięć, autostart i jedna kopia programu.

Poza Windowsem (praca nad kodem na Macu) funkcje zwracają bezpieczne wartości zastępcze.
"""

from __future__ import annotations

import os
import sys
from typing import Optional

from .physics import Rect

IS_WINDOWS = sys.platform == "win32"

if IS_WINDOWS:
    import ctypes
    from ctypes import wintypes

    user32 = ctypes.WinDLL("user32", use_last_error=True)
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    dwmapi = ctypes.WinDLL("dwmapi")

    WNDENUMPROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    user32.EnumWindows.argtypes = [WNDENUMPROC, wintypes.LPARAM]
    user32.IsWindowVisible.argtypes = [wintypes.HWND]
    user32.IsIconic.argtypes = [wintypes.HWND]
    user32.GetClassNameW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
    user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
    user32.GetWindowLongPtrW.argtypes = [wintypes.HWND, ctypes.c_int]
    user32.GetWindowLongPtrW.restype = ctypes.c_ssize_t
    user32.SetWindowLongPtrW.argtypes = [wintypes.HWND, ctypes.c_int, ctypes.c_ssize_t]
    user32.SetWindowLongPtrW.restype = ctypes.c_ssize_t
    user32.MonitorFromRect.argtypes = [ctypes.POINTER(wintypes.RECT), wintypes.DWORD]
    user32.MonitorFromRect.restype = wintypes.HMONITOR
    user32.SystemParametersInfoW.argtypes = [wintypes.UINT, wintypes.UINT, ctypes.c_void_p, wintypes.UINT]
    dwmapi.DwmGetWindowAttribute.argtypes = [wintypes.HWND, wintypes.DWORD, ctypes.c_void_p, wintypes.DWORD]

    class MONITORINFOEXW(ctypes.Structure):
        _fields_ = [("cbSize", wintypes.DWORD), ("rcMonitor", wintypes.RECT), ("rcWork", wintypes.RECT),
                    ("dwFlags", wintypes.DWORD), ("szDevice", wintypes.WCHAR * 32)]

    class LASTINPUTINFO(ctypes.Structure):
        _fields_ = [("cbSize", wintypes.UINT), ("dwTime", wintypes.DWORD)]

    user32.GetMonitorInfoW.argtypes = [wintypes.HMONITOR, ctypes.POINTER(MONITORINFOEXW)]

GWL_EXSTYLE = -20
WS_EX_TRANSPARENT = 0x20
WS_EX_LAYERED = 0x80000
WS_EX_TOOLWINDOW = 0x80
WS_EX_TOPMOST = 0x8
WS_EX_NOACTIVATE = 0x08000000
DWMWA_EXTENDED_FRAME_BOUNDS = 9
DWMWA_CLOAKED = 14
SKIPPED_CLASSES = {"Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "NotifyIconOverflowWindow"}


# ---------- okna innych programów ----------

def window_rects(own_pid: Optional[int] = None) -> list[tuple[int, Rect]]:
    """Zwykłe okna programów od najwyższego w stosie: (uchwyt, prostokąt w pikselach logicznych Qt).

    Czytamy wyłącznie położenie i techniczne pola potrzebne do filtrowania (widoczność, klasa
    okna pulpitu i paska zadań) – nigdy tytułów ani zawartości okien.
    """
    if not IS_WINDOWS:
        return []
    from PySide6.QtGui import QGuiApplication

    own_pid = os.getpid() if own_pid is None else own_pid
    screens = {screen.name(): screen for screen in QGuiApplication.screens()}
    found: list[tuple[int, Rect]] = []

    def visit(hwnd, _lparam) -> bool:
        if not user32.IsWindowVisible(hwnd) or user32.IsIconic(hwnd):
            return True
        style = user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
        if style & (WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE):
            return True
        pid = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
        if pid.value == own_pid:
            return True
        name = ctypes.create_unicode_buffer(64)
        user32.GetClassNameW(hwnd, name, 64)
        if name.value in SKIPPED_CLASSES:
            return True
        cloaked = wintypes.DWORD()
        dwmapi.DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, ctypes.byref(cloaked), ctypes.sizeof(cloaked))
        if cloaked.value:  # np. okno na innym pulpicie wirtualnym
            return True
        r = wintypes.RECT()
        if dwmapi.DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, ctypes.byref(r), ctypes.sizeof(r)):
            return True
        rect = _to_logical(r, screens)
        if rect is not None:
            found.append((int(hwnd), rect))
        return True

    user32.EnumWindows(WNDENUMPROC(visit), 0)
    return found


def _to_logical(r, screens) -> Optional[Rect]:
    """Piksele fizyczne (WinAPI) → piksele logiczne Qt, według monitora, na którym leży okno."""
    monitor = user32.MonitorFromRect(ctypes.byref(r), 2)  # MONITOR_DEFAULTTONEAREST
    info = MONITORINFOEXW()
    info.cbSize = ctypes.sizeof(MONITORINFOEXW)
    if not monitor or not user32.GetMonitorInfoW(monitor, ctypes.byref(info)):
        return None
    screen = screens.get(info.szDevice)
    if screen is None:
        return None
    dpr = screen.devicePixelRatio() or 1.0
    origin = screen.geometry().topLeft()
    m = info.rcMonitor
    return Rect(origin.x() + (r.left - m.left) / dpr, origin.y() + (r.top - m.top) / dpr,
                (r.right - r.left) / dpr, (r.bottom - r.top) / dpr)


# ---------- bezczynność i ustawienia systemu ----------

def seconds_since_last_input() -> float:
    """Jak dawno użytkownik czegokolwiek dotknął (mysz, klawiatura)."""
    if not IS_WINDOWS:
        return 0.0
    info = LASTINPUTINFO()
    info.cbSize = ctypes.sizeof(LASTINPUTINFO)
    if not user32.GetLastInputInfo(ctypes.byref(info)):
        return 0.0
    return ((kernel32.GetTickCount() - info.dwTime) & 0xFFFFFFFF) / 1000.0


def reduce_motion() -> bool:
    """Windows: Ustawienia → Ułatwienia dostępu → Efekty wizualne → Efekty animacji (wyłączone = mniej ruchu)."""
    if not IS_WINDOWS:
        return False
    enabled = wintypes.BOOL(True)
    if user32.SystemParametersInfoW(0x1042, 0, ctypes.byref(enabled), 0):  # SPI_GETCLIENTAREAANIMATION
        return not enabled.value
    return False


def set_click_through(widget, enabled: bool) -> None:
    """Kliknięcia poza sylwetką smoczka trafiają do programu pod spodem."""
    if not IS_WINDOWS:
        return
    hwnd = int(widget.winId())
    style = user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
    wanted = (style | WS_EX_TRANSPARENT | WS_EX_LAYERED) if enabled else (style & ~WS_EX_TRANSPARENT)
    if wanted != style:
        user32.SetWindowLongPtrW(hwnd, GWL_EXSTYLE, wanted)


# ---------- bateria ----------

if IS_WINDOWS:
    class SYSTEM_POWER_STATUS(ctypes.Structure):
        _fields_ = [("ACLineStatus", ctypes.c_ubyte), ("BatteryFlag", ctypes.c_ubyte),
                    ("BatteryLifePercent", ctypes.c_ubyte), ("SystemStatusFlag", ctypes.c_ubyte),
                    ("BatteryLifeTime", wintypes.DWORD), ("BatteryFullLifeTime", wintypes.DWORD)]


def battery() -> Optional[tuple[int, bool]]:
    """(procent naładowania, czy działa z baterii) albo None, gdy komputer nie ma baterii."""
    if not IS_WINDOWS:
        return None
    status = SYSTEM_POWER_STATUS()
    if not kernel32.GetSystemPowerStatus(ctypes.byref(status)):
        return None
    if status.BatteryFlag & 128 or status.BatteryLifePercent == 255:  # brak baterii / stan nieznany
        return None
    return int(status.BatteryLifePercent), status.ACLineStatus == 0


LOW_BATTERY_ENTER = 20
LOW_BATTERY_LEAVE = 25


def is_low_battery(state: Optional[tuple[int, bool]], was_low: bool) -> bool:
    """Poniżej 20% na baterii; zmęczenie mija dopiero powyżej 25% albo po podłączeniu ładowarki."""
    if state is None or not state[1]:
        return False
    return state[0] <= (LOW_BATTERY_LEAVE if was_low else LOW_BATTERY_ENTER)


# ---------- autostart ----------

RUN_KEY = r"Software\Microsoft\Windows\CurrentVersion\Run"
RUN_VALUE = "MacFriend"


def autostart_available() -> bool:
    """Tylko wersja .exe (z Pythona nie ma czego wpisać do autostartu)."""
    return IS_WINDOWS and bool(getattr(sys, "frozen", False))


def autostart_enabled() -> bool:
    if not IS_WINDOWS:
        return False
    import winreg
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_KEY) as key:
            value, _ = winreg.QueryValueEx(key, RUN_VALUE)
            return bool(value)
    except OSError:
        return False


def set_autostart(enabled: bool) -> None:
    import winreg
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_KEY, 0, winreg.KEY_SET_VALUE) as key:
        if enabled:
            winreg.SetValueEx(key, RUN_VALUE, 0, winreg.REG_SZ, f'"{sys.executable}"')
        else:
            try:
                winreg.DeleteValue(key, RUN_VALUE)
            except FileNotFoundError:
                pass


# ---------- jedna kopia ----------

_mutex = None


def single_instance() -> bool:
    """False, gdy MacFriend już działa (dwa smoczki to o jeden za dużo)."""
    if not IS_WINDOWS:
        return True
    global _mutex
    kernel32.CreateMutexW.restype = wintypes.HANDLE
    _mutex = kernel32.CreateMutexW(None, False, "Local\\MacFriend-Iskra-SmileyyPK")
    return ctypes.get_last_error() != 183  # ERROR_ALREADY_EXISTS


def data_dir():
    from pathlib import Path
    appdata = os.environ.get("APPDATA")
    return Path(appdata) / "MacFriend" if appdata else Path.home() / ".macfriend"
