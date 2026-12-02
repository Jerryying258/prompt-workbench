# -*- coding: utf-8 -*-
"""Verify Prompt Forge records after they are merged into the native library."""
import json
import os
import sys


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

import app
import expand_mod
import gen_mod
import parse_mod


def _find(lib, en):
    return next(entry for entry in lib if entry.get("en") == en)


def main():
    lib = app.load_lib()
    imported = [entry for entry in lib if entry.get("source") == "promptforge"]
    imported_chars = [
        entry for entry in imported
        if entry.get("cat") == "角色"
    ]
    assert imported, "Prompt Forge records were not merged"
    assert imported_chars, "Prompt Forge characters were not merged"
    assert not any(entry.get("cat") == "Anima 扩展" for entry in lib), \
        "a standalone Anima category was created"

    artist = _find(lib, "wlop")
    assert artist["cat"] == "外形" and artist["sub"] == "画师风格"
    assert artist["anima_en"] == "@wlop"

    body = _find(lib, "partially_nude")
    clothes = _find(lib, "undressed")
    pose = _find(lib, "hand_on_breast")
    prop = _find(lib, "wand_vibrator")
    assert (body["cat"], body["nsfw"]) == ("外形", True)
    assert (clothes["cat"], clothes["nsfw"]) == ("服装", True)
    assert (pose["cat"], pose["nsfw"]) == ("动作", True)
    assert (prop["cat"], prop["sub"], prop["nsfw"]) == ("道具", "NSFW", True)

    parsed = parse_mod.parse_text("一个女孩，WLOP画风，银色双马尾，微笑")
    parsed_tags = {entry.get("en"): entry for entry in parsed.get("tags") or []}
    assert "wlop" in parsed_tags, "Chinese library matching missed the imported artist"
    assert parsed_tags["wlop"].get("cat") == "外形"

    prompt = expand_mod._ask(
        "WLOP画风，银色双马尾",
        "",
        [],
        "WLOP=wlop（外形/画师风格）",
    )
    assert "WLOP=wlop" in prompt and "不得泛化" in prompt

    result = gen_mod.generate({
        "tags": [
            {"tag": "wlop", "weight": 1},
            {"tag": "rainy_night", "weight": 1},
        ],
        "chars": [],
        "libTags": lib,
        "nsfw": False,
        "neg": "simple",
    })
    assert "@wlop" in result["anima"], "Anima output did not use @artist syntax"
    assert "@wlop" not in result["wai"] and "wlop" in result["wai"]
    assert "@wlop" not in result["pony"] and "wlop" in result["pony"]
    assert "WLOP" not in result["moss"]
    assert "style of wlop" in result["krea"]

    explicit, soft = app.nsfw_words()
    assert "乳交" in explicit
    assert "手放胸口" in explicit
    assert "已脱衣" in soft or "已脱衣" in explicit

    with open(os.path.join(ROOT, "chars_extra.json"), encoding="utf-8") as f:
        chars = json.load(f)
    missing_role = next(entry for entry in chars if entry.get("en") == "provence_(arknights)")
    assert missing_role.get("sub") == "明日方舟"
    assert missing_role.get("app", {}).get("hair")

    print(
        "PASS: library=%d imported=%d characters=%d artists=%d "
        "nsfw_explicit=%d nsfw_soft=%d"
        % (
            len(lib), len(imported), len(imported_chars),
            len([entry for entry in lib if entry.get("anima_en")]),
            len(explicit), len(soft),
        )
    )


if __name__ == "__main__":
    main()
