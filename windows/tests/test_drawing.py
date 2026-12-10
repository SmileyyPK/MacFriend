import numpy as np
import pytest
from PySide6.QtGui import QImage

from macfriend import pixel
from macfriend.appearance import BUILT_IN_PRESETS, HORN_STYLES, ISKRA, TAIL_TIPS, SeasonalExtras
from macfriend.drawing import Geometry, Painter, Pose, feet_centers


def pixels(image: QImage) -> np.ndarray:
    img = image.convertToFormat(QImage.Format_ARGB32)
    raw = np.frombuffer(img.constBits(), dtype=np.uint8, count=img.bytesPerLine() * img.height())
    rows = raw.reshape(img.height(), img.bytesPerLine())[:, : img.width() * 4]
    return rows.reshape(img.height(), img.width(), 4).copy()  # kopia: pamięć obrazka zaraz zniknie


def test_geometry_matches_swift():
    g = Geometry(ISKRA)
    assert g.hs == pytest.approx(1.08)
    assert (g.head_center.x(), g.head_center.y()) == pytest.approx((50, 55 - 21 * 1.08))
    assert (g.tail_end.x(), g.tail_end.y()) == pytest.approx((11, 71))
    left, right = feet_centers(Pose(sitting=True))
    assert (left.x(), right.x()) == (37.5, 62.5)


@pytest.mark.parametrize("horns", list(HORN_STYLES))
@pytest.mark.parametrize("tip", list(TAIL_TIPS))
def test_every_variant_draws(qapp, horns, tip):
    a = ISKRA.with_(hornStyle=horns, tailTip=tip, scarf=True, hat=True, bow=True, glasses=True, crown=True)
    image = pixel.full_dragon(a, SeasonalExtras(winter_outfit=True, flower=True, leaf=True, sunglasses=True))
    assert (pixels(image)[:, :, 3] > 0).sum() > 600


def test_pixel_art_is_crisp_and_limited(qapp):
    for preset in BUILT_IN_PRESETS:
        for mood in ("normal", "happy", "sleepy", "sleeping", "surprised", "yawning"):
            p = pixels(pixel.full_dragon(preset, SeasonalExtras(), mood))
            alpha = p[:, :, 3]
            assert set(np.unique(alpha)) <= {0, 255}  # piksel pełny albo przezroczysty
            assert p.shape[:2] == (pixel.GRID_HEIGHT, pixel.GRID_WIDTH)


def test_pixelate_quantizes_and_outlines(qapp):
    from PySide6.QtCore import Qt
    from PySide6.QtGui import QColor, QPainter
    img = QImage(10, 10, QImage.Format_ARGB32_Premultiplied)
    img.fill(Qt.transparent)
    qp = QPainter(img)
    qp.fillRect(3, 3, 4, 4, QColor(200, 100, 37))
    qp.end()
    p = pixels(pixel.pixelate(img))
    levels = {round(i / 7 * 255) for i in range(8)} | {int(i / 7 * 255) for i in range(8)}
    inside = p[4, 4]
    assert inside[3] == 255 and {int(v) for v in inside[:3]} <= levels
    outline = p[4, 2]  # sąsiad z lewej
    assert outline[3] == 255 and outline[2] == int(inside[2] * pixel.OUTLINE_DARKENING)
    assert p[0, 0, 3] == 0 and p[2, 2, 3] == 0  # rogi (po skosie) nie dostają konturu


def test_puppet_only_rerenders_what_changed(qapp):
    puppet = pixel.PixelDragon()
    puppet.update(ISKRA, SeasonalExtras(), Pose())
    head, wing = puppet.parts["head"], puppet.parts["left_wing"]
    puppet.update(ISKRA, SeasonalExtras(), Pose(mood="happy"))
    assert puppet.parts["head"] is not head and puppet.parts["left_wing"] is wing
    puppet.update(ISKRA.with_(wingSize=1.4), SeasonalExtras(), Pose(mood="happy"))
    assert puppet.parts["left_wing"] is not wing
