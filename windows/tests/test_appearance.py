import json
import random

from macfriend.appearance import (BUILT_IN_PRESETS, HORN_STYLES, SPARK, RANGES, RGBA, TAIL_TIPS,
                                  DragonAppearance)


def test_defaults_are_iskra():
    a = DragonAppearance()
    assert a.name == "Spark" and a.bodyColor.to_hex() == "#F4A259" and a.hornStyle == "short"
    assert [p.name for p in BUILT_IN_PRESETS] == ["Spark", "Mint", "Berry", "Ash"]


def test_sanitized_clamps_everything():
    wild = SPARK.with_(name="   " + "x" * 40, size=9.0, eyeSize=-3.0, wingSize=float("nan"),
                       bodyColor=RGBA(2, -1, 0.5), hornStyle="kosmiczne", tailTip="???")
    clean = wild.sanitized()
    assert clean.name == "x" * 24
    assert clean.size == RANGES["size"][1] and clean.eyeSize == RANGES["eyeSize"][0] and clean.wingSize == 1.0
    assert clean.bodyColor == RGBA(1, 0, 0.5)
    assert clean.hornStyle == "short" and clean.tailTip == "flame"
    assert SPARK.with_(name="  ").sanitized().name == "Dragon"


def test_json_round_trip():
    a = BUILT_IN_PRESETS[3]
    assert DragonAppearance.from_json(json.loads(json.dumps(a.to_json()))) == a


def test_reads_files_from_the_mac_version():
    """Plik z Maca (JSONEncoder ze Swifta): klucze camelCase, kolory {r,g,b,a}, brakujące pola."""
    mac_file = {
        "name": "Z Maca", "bodyColor": {"r": 0.5, "g": 0.25, "b": 1, "a": 1}, "hornStyle": "unicorn",
        "tailTip": "heart", "size": 1.2, "crown": True, "crownColor": {"r": 1, "g": 0.8, "b": 0.2, "a": 1},
        "nieznanePole": 123, "eyeSize": "zepsute",
    }
    a = DragonAppearance.from_json(mac_file)
    assert a.name == "Z Maca" and a.hornStyle == "unicorn" and a.tailTip == "heart" and a.crown
    assert a.bodyColor == RGBA(0.5, 0.25, 1) and a.size == 1.2
    assert a.eyeSize == 1.0  # zepsute pole -> wartość domyślna
    assert a.bellyColor == SPARK.bellyColor  # brakujące pole -> wartość domyślna


def test_random_dragons_are_valid():
    random.seed(7)
    for _ in range(200):
        a = DragonAppearance.random("Spark")
        assert a.name == "Spark" and a == a.sanitized().with_(name="Spark")
        assert a.hornStyle in HORN_STYLES and a.tailTip in TAIL_TIPS
        assert sum([a.scarf, a.hat, a.bow, a.glasses, a.crown]) <= 1  # najwyżej jeden dodatek


def test_colors():
    c = RGBA.hex(0x808080)
    assert c.shaded(1) == RGBA(1, 1, 1) and c.shaded(-1) == RGBA(0, 0, 0, 1)
    assert RGBA.hsb(0, 1, 1).to_hex() == "#FF0000"


def test_saved_dragon_with_old_polish_name_gets_english_name():
    from macfriend.appearance import with_english_name
    assert with_english_name(SPARK.with_(name="Iskra")).name == "Spark"
    assert with_english_name(SPARK.with_(name="Popiołek")).name == "Ash"
    assert with_english_name(SPARK.with_(name="Burek")).name == "Burek"
