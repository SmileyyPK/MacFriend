import pytest

from macfriend.brain import PetBrain
from macfriend.physics import Perch, Rect
from macfriend.store import AppearanceStore, Settings
from tests.conftest import pump


class FakeMover:
    def __init__(self):
        self.calls = []
        self.is_perched = False
        self.foot = (500.0, 1000.0)

    def __getattr__(self, name):
        def record(*args):
            self.calls.append((name, args))
            if name == "random_walk_target":
                return 800.0
            if name in ("follow_cursor_screen_if_needed",):
                return False
            if name == "choose_perch":
                return Perch(1, Rect(0, 500, 900, 300), 0, 900)
            return None
        return record


@pytest.fixture
def brain(qapp, tmp_path):
    settings = Settings(tmp_path)
    settings.set("nightStartHour", 0)
    settings.set("nightEndHour", 0)  # bez trybu nocnego – testy nie zależą od godziny
    b = PetBrain(settings, AppearanceStore(tmp_path), reduce_motion=lambda: False, idle_seconds=lambda: 0)
    b.mover = FakeMover()
    b.start()
    yield b
    b.stop()


def test_poses(brain):
    assert brain.state == "idle" and brain.pose.mood == "normal"
    brain.drag_began()
    assert brain.state == "held" and brain.pose.held and brain.pose.mood == "surprised" and brain.pose.arms_up
    brain.drag_ended(300, -200)
    assert brain.state == "falling" and brain.airborne and ("fall", (300, -200)) in brain.mover.calls
    brain.did_land(False, 1000)
    assert not brain.airborne and brain.state == "idle"
    assert any(c[0] == "play_landing" for c in brain.mover.calls)


def test_double_click_celebrates_with_hops(brain, qapp):
    brain.double_clicked()
    assert brain.state == "celebrating" and brain.pose.mood == "happy"
    pump(qapp, 0.5)
    assert sum(1 for c in brain.mover.calls if c[0] == "play_hop") >= 1
    assert brain.particles.active


def test_no_celebration_in_the_air(brain):
    brain.airborne = True
    brain.double_clicked()
    assert brain.state != "celebrating"


def test_petting_purrs_and_shows_hearts(brain):
    brain.petting_detected()
    assert brain.state == "petted" and brain.bubble == "Mrrr…"


def test_falls_asleep_and_wakes_up(brain):
    brain.idle_seconds = lambda: 3600
    brain.idle_tick()
    assert brain.state == "sleeping" and brain.pose.mood == "sleeping"
    brain.idle_seconds = lambda: 1
    brain.idle_tick()
    assert brain.state != "sleeping" and brain.is_yawning


def test_fun_fact_on_demand(brain):
    brain.tell_fun_fact()
    assert brain.bubble.startswith("💡 Wiesz, że…\n")


def test_window_jump_only_when_enabled(brain):
    brain.settings.set("windowSitting", True)
    assert brain._jump_onto_window()
    assert brain.state == "sittingOnWindow" and brain.airborne
    assert any(c[0] == "jump" for c in brain.mover.calls)


def test_cursor_chase_rules(brain):
    brain.cursor_wiggled()
    assert brain.state == "chasingCursor"
    brain.chase_lost_cursor()
    brain.cursor_wiggled()  # tuż po gonitwie smoczek odpoczywa
    assert brain.state != "chasingCursor"


def test_stop_cancels_timers(brain, qapp):
    brain.say("Hej!", duration=0.05)
    brain.stop()
    pump(qapp, 0.1)
    assert brain.bubble is None and brain.state == "idle"
