import pytest

from macfriend import physics
from macfriend.physics import AirState, Perch, Rect

SCREEN = Rect(0, 0, 1920, 1080)
VISIBLE = Rect(0, 0, 1920, 1040)  # pasek zadań 40 px na dole


def run(state, perches=(), ignore=None, size=100, limit=600):
    b = physics.bounds(SCREEN, VISIBLE, size)
    events = []
    for _ in range(limit):
        r = physics.step(state, 1 / 60, b, list(perches), ignore, size)
        if r.kind != "flying":
            events.append(r)
        if r.kind in ("landed", "perch"):
            return events
    return events


def test_bounds():
    b = physics.bounds(SCREEN, VISIBLE, 100)
    assert b.floor == 1040 and b.min_x == 32 and b.max_x == 1888 and b.ceiling == 98


def test_falls_bounces_once_and_lands_on_floor():
    s = AirState(500, 200, 0, 0)
    events = run(s)
    assert [e.kind for e in events] == ["bounced", "landed"]
    assert s.y == 1040


def test_gentle_drop_lands_without_bounce():
    s = AirState(500, 1000, 0, 0)
    assert [e.kind for e in run(s)] == ["landed"]


def test_walls_bounce_softly():
    s = AirState(1880, 900, 1400, -300)
    run(s)
    assert 32 <= s.x <= 1888


def test_lands_on_window_top():
    perch = Perch(7, Rect(300, 600, 800, 400), 300, 1100)
    s = AirState(600, 300, 0, 0)
    events = run(s, [perch])
    assert events[-1].kind == "perch" and events[-1].perch == perch and s.y == 600
    s = AirState(600, 300, 0, 0)
    assert run(s, [perch], ignore=7)[-1].kind == "landed"  # okno pominięte przy zeskoku


def test_jump_reaches_target():
    vx, vy = physics.jump_velocity(100, 1040, 600, 500, 0.8)
    s = AirState(100, 1040, vx, vy)
    t = 0.8
    x = 100 + vx * t
    y = 1040 + vy * t + 0.5 * physics.GRAVITY * t * t
    assert (x, y) == pytest.approx((600, 500))


def test_perches_skip_covered_parts():
    back = (1, Rect(100, 300, 1000, 500))
    front = (2, Rect(400, 200, 300, 400))  # zasłania środek górnej krawędzi okna 1
    perches = physics.perches_from_windows([front, back])
    by_id = {p.window_id: p for p in perches}
    assert by_id[2].min_x == 400 and by_id[2].max_x == 700
    assert (by_id[1].min_x, by_id[1].max_x) == (700, 1100)  # najszerszy widoczny odcinek
    tiny = (3, Rect(0, 0, 100, 40))
    assert physics.perches_from_windows([tiny]) == []
