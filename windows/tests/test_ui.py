"""Smoczek na pulpicie, edytor i Ustawienia dają się otworzyć i używać."""

import pytest

from macfriend.appearance import BUILT_IN_PRESETS, ISKRA
from tests.conftest import pump, wait_until


@pytest.fixture
def app(qapp, tmp_path):
    from macfriend.app import MacFriendApp
    application = MacFriendApp(qapp, tmp_path, tray=False)
    application.pet.window_rects = lambda: []
    application.start()
    yield application
    application.brain.stop()
    application.pet.hide()
    for window in (application.editor, application.settings_window):
        if window is not None:
            window.close()


def test_pet_walks_and_lands(app, qapp):
    pet = app.pet
    assert pet.window.isVisible()
    x0 = pet.foot[0]
    pet.walk(x0 + 60, 400)
    assert wait_until(qapp, lambda: pet.motion is None)
    assert pet.motion is None and abs(pet.foot[0] - (x0 + 60)) < 1
    floor = pet.foot[1]
    pet.foot = (pet.foot[0], floor - 300)
    pet.fall(0, 0)
    assert wait_until(qapp, lambda: pet.motion is None)
    assert pet.motion is None and pet.foot[1] == floor


def test_drag_and_throw(app, qapp):
    from PySide6.QtCore import QPointF
    pet = app.pet
    x, y = pet.foot
    pet.mouse_down(QPointF(x, y - 40))
    pet.mouse_dragged(QPointF(x + 40, y - 140))
    assert pet.is_dragging and app.brain.state == "held"
    pet.mouse_up(QPointF(x + 40, y - 140))
    assert app.brain.state == "falling"
    assert wait_until(qapp, lambda: app.brain.state != "falling")


def test_hide_show_and_summon(app):
    app.hide_for_one_hour()
    assert not app.is_visible and app.hidden_until is not None and not app.pet.window.isVisible()
    app.summon_here()
    assert app.is_visible and app.hidden_until is None and app.pet.window.isVisible()


def test_editor_changes_and_saves(app, qapp):
    app.show_editor()
    editor = app.editor
    editor._load(BUILT_IN_PRESETS[1])
    assert editor.save_button.isEnabled()
    editor._change(crown=True)
    for mode in ("walking", "sleeping", "joy", "idle"):
        editor._set_mode(mode)
        pump(qapp, 0.05)
    editor._save()
    assert app.appearance.current.name == "Mięta" and app.appearance.current.crown
    assert not editor.save_button.isEnabled()
    editor._add_preset()
    assert len(app.appearance.custom_presets) == 1
    editor._load(ISKRA)


def test_settings_window(app):
    app.show_settings()
    window = app.settings_window
    window._set_bubbles(False)
    assert not app.settings.bubblesEnabled and not window.frequency.isEnabled()
    app.settings.set("petScale", 1.5)
    assert app.pet.size == pytest.approx(150)
    window._reset()
    assert app.settings.bubblesEnabled and app.pet.size == pytest.approx(100)


def test_new_version_is_announced_by_dragon(app, qapp, monkeypatch):
    from macfriend import updates

    found = updates.Release("9.0.0", "https://p", "https://d")
    monkeypatch.setattr(updates, "check_in_background",
                        lambda repo, name, current, on_result, **kw: on_result(found, None))
    app.check_updates()
    assert wait_until(qapp, lambda: app.update_release is found)
    assert "9.0.0" in (app.brain.bubble or "")


def test_settings_language_birthday_and_custom_facts(app, qapp):
    from macfriend import i18n
    app.show_settings()
    window = app.settings_window
    assert window.windowTitle().startswith("Ustawienia")
    window._set_language("english")
    pump(qapp, 0.05)
    assert i18n.current() == "en" and window.windowTitle().startswith("Settings")
    window._set_birthday(True)
    pump(qapp, 0.05)
    assert app.settings.birthdayMonth != 0 and window.birthday_row.isVisible()
    window._set_birthday_month(2)
    window._set_birthday_day(31)
    assert app.settings.birthdayDay <= 29
    assert window.custom_count.text() == "0 facts" and not window.only_custom.isEnabled()
    app.brain.fun_facts.custom_path.write_text("Mine.\n", encoding="utf-8")
    window._refresh_custom_count()
    assert window.custom_count.text() == "1 fact" and window.only_custom.isEnabled()
    window._set_language("polish")
    pump(qapp, 0.05)
    assert window.custom_count.text() == "1 ciekawostka"
