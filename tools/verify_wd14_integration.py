# -*- coding: utf-8 -*-
"""Check that the workbench can use the ComfyUI WD14 model directly."""
import os
import sys


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

import wd14_mod


def main():
    state = wd14_mod.status()
    print("model=%s" % state.get("model"))
    print("tags=%s" % state.get("tags"))
    if not state.get("available"):
        print("SKIP: model or tags are unavailable; configure wd14_config.json")
        return

    sample = os.path.join(ROOT, "styles", "anime_style.jpg")
    with open(sample, "rb") as f:
        tags = wd14_mod.tag_image(f.read(), max_tags=20)
    assert tags, "WD14 returned no tags for the bundled sample"
    assert all(entry.get("en") for entry in tags)
    assert any(entry.get("zh") for entry in tags), "Chinese tag mapping did not run"
    print(
        "PASS: tagged=%d first=%s"
        % (len(tags), ", ".join(entry["en"] for entry in tags[:5]))
    )


if __name__ == "__main__":
    main()
