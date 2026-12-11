import os
import sys

import pytest

if sys.platform != "darwin":
    os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")  # CI na Windowsie: okna bez ekranu


@pytest.fixture(scope="session")
def qapp():
    from PySide6.QtWidgets import QApplication

    from macfriend import theme
    app = QApplication.instance() or QApplication([])
    theme.apply(app)
    return app


def pump(qapp, seconds: float = 0.05):
    """Przepuszcza zdarzenia Qt (timery) przez podany czas."""
    import time
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        qapp.processEvents()
        time.sleep(0.005)


def wait_until(qapp, condition, timeout: float = 6.0) -> bool:
    """Przepuszcza zdarzenia Qt, aż warunek będzie spełniony (wolne maszyny CI potrzebują więcej czasu)."""
    import time
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if condition():
            return True
        pump(qapp, 0.02)
    return condition()


@pytest.fixture(autouse=True)
def polish_ui(monkeypatch):
    """Większość testów sprawdza polskie teksty, więc nowe ustawienia w testach są po polsku.
    Prawdziwy domyślny angielski sprawdza test_i18n.py."""
    from macfriend import i18n, store
    monkeypatch.setitem(store.DEFAULTS, "language", "polish")
    i18n.set_language("polish")
    yield
    i18n.set_language(i18n.DEFAULT_LANGUAGE)
