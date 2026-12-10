"""Punkt startowy wersji .exe (PyInstaller)."""
import os
import sys

if os.environ.get("SMOKE_TEST"):  # CI: czy spakowany program ma wszystkie moduły, czcionki i rysuje smoczka
    os.environ["QT_QPA_PLATFORM"] = "offscreen"
    import numpy as np
    from PySide6.QtGui import QImage
    from PySide6.QtWidgets import QApplication

    import certifi

    from macfriend import __version__, theme, updates  # noqa: F401
    from macfriend.appearance import ISKRA, SeasonalExtras
    from macfriend.pixel import full_dragon

    if not os.path.exists(certifi.where()):
        sys.exit("Brak certyfikatów certifi (sprawdzanie aktualizacji)")
    app = QApplication([])
    theme.apply(app)
    image = full_dragon(ISKRA, SeasonalExtras(winter_outfit=True)).convertToFormat(QImage.Format_ARGB32)
    alpha = np.frombuffer(image.constBits(), dtype=np.uint8)[3::4]
    if (alpha > 0).sum() < 600:
        sys.exit("Smoczek się nie narysował")
    if theme.FONT_SANS != "Space Grotesk" or theme.FONT_MONO != "JetBrains Mono":
        sys.exit("Brak czcionek strony")
    print("MacFriend", __version__, "OK")
    sys.exit(0)

from macfriend.app import run

sys.exit(run())
