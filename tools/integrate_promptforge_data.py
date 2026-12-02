# -*- coding: utf-8 -*-
"""Merge Prompt Forge data into the workbench's native libraries.

This importer maps Prompt Forge's fine-grained categories onto the workbench's
existing top-level categories. Existing records always win, so rerunning it
does not change the behavior of tags or characters that were already present.
"""
import json
import os
import re


HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SOURCE = os.path.join(HERE, "promptforge_source.json")
TAGS_PATH = os.path.join(ROOT, "tags_cn.json")
CHARS_PATH = os.path.join(ROOT, "chars_extra.json")

_EXCLUDED_SOURCE_CATEGORIES = {"negative"}
_CATEGORY_MAP = {
    "style": ("外形", "质量与风格"),
    "artist": ("外形", "画师风格"),
    "base": ("外形", "人物基础"),
    "body": ("外形", "身材体型"),
    "hair": ("外形", "发型发色"),
    "face": ("外形", "面部特征"),
    "expression": ("外形", "表情情绪"),
    "monster": ("外形", "怪物与异种"),
    "moss": ("外形", "MOSS 画面词"),
    "nsfwbody": ("外形", "NSFW·身体"),
    "clothing": ("服装", "服饰"),
    "accessory": ("服装", "配饰"),
    "nsfwcloth": ("服装", "NSFW·服装"),
    "pose": ("动作", "姿势动作"),
    "text": ("动作", "文本提示词"),
    "nsfwact": ("动作", "NSFW·姿势动作"),
    "props": ("道具", "日常"),
    "nsfwplay": ("道具", "NSFW"),
    "composition": ("场景", "构图与取景"),
    "camera": ("场景", "镜头与渲染"),
    "lighting": ("场景", "光影与氛围"),
    "environment": ("场景", "场景环境"),
    "weather": ("场景", "天气"),
}

_NSFW_RX = re.compile(
    r"\b(?:nsfw|explicit|sensitive|nude|naked|topless|bottomless|nipples?|areola|"
    r"breasts?|cleavage|sideboob|underboob|panties|underwear|thong|pussy|vagina|"
    r"penis|sex|masturbat|cunnilingus|fellatio|handjob|paizuri|anal|cum|sperm|"
    r"dildo|vibrator|butt plug|cameltoe|pubic)\b|裸|乳头|乳房|性交|口交|肛交|"
    r"自慰|精液|内裤|胸部|阴部|阴道|阴茎",
    re.I,
)
_CLOTHING_RX = re.compile(
    r"dress|skirt|shirt|uniform|sailor|blouse|jacket|coat|suit|kimono|yukata|"
    r"qipao|cheongsam|robe|armor|swimsuit|bikini|leotard|bodysuit|pantyhose|"
    r"thighhighs|kneehighs|socks|boots|shoes|sandals|gloves|hat|cape|cloak|"
    r"necktie|bowtie|scarf|belt|hood|mask|jewelry|earrings?|necklace|bracelet|"
    r"hairpin|hair clip|ribbon|hairband",
    re.I,
)
_PROP_RX = re.compile(
    r"sword|blade|knife|gun|rifle|pistol|bow|arrow|axe|staff|wand|shield|"
    r"book|cup|glass|bottle|umbrella|bag|phone|guitar|microphone|fan|toy|"
    r"chain|rope|bamboo|brush|board|instrument|weapon",
    re.I,
)
_HAIR_RX = re.compile(
    r"(?:^|[ _])(?:.+ )?hair$|twintails|ponytail|braid|bangs|ahoge|sidelocks|hime cut",
    re.I,
)
_EYE_RX = re.compile(r"(?:^|[ _])eyes?$|heterochromia", re.I)
_CHEST_RX = re.compile(r"breasts?$", re.I)
_BODY_RX = re.compile(r"plump|slender|toned|muscular|abs$", re.I)
_HAIR_COLOR_RX = re.compile(
    r"(?:black|blonde|silver|white|red|blue|pink|purple|grey|gray|orange|green|"
    r"brown|aqua|teal|navy|multicolored|two-tone|streaked) hair",
    re.I,
)


def _norm_tag(value):
    text = str(value or "").strip().lower()
    text = re.sub(r"\s+", "_", text)
    text = re.sub(r"_+", "_", text)
    return text.strip("_")


def _is_nsfw(source_cat, tag):
    en = str(tag.get("en") or "")
    zh = str(tag.get("zh") or "")
    if source_cat.startswith("nsfw"):
        return True
    return bool(_NSFW_RX.search(en) or _NSFW_RX.search(zh))


def _classify_extra(tag):
    en = str(tag.get("en") or "")
    if _CHEST_RX.search(en):
        return "外形", "胸部"
    if _HAIR_RX.search(en):
        return "外形", "发色" if _HAIR_COLOR_RX.search(en) else "发型"
    if _EYE_RX.search(en):
        return "外形", "眼睛"
    if _CLOTHING_RX.search(en):
        return "服装", "配饰"
    if _PROP_RX.search(en):
        return "道具", "日常"
    return "外形", "其他与题材"


def _classify(source_cat, tag):
    if source_cat == "extra":
        return _classify_extra(tag)
    en = str(tag.get("en") or "")
    if source_cat == "hair":
        return "外形", "发色" if _HAIR_COLOR_RX.search(en) else "发型"
    if source_cat == "face" and _EYE_RX.search(en):
        return "外形", "眼睛"
    if source_cat == "body":
        return "外形", "胸部" if _CHEST_RX.search(en) else "身材"
    return _CATEGORY_MAP[source_cat]


def _character_app(auto):
    fields = {"hair": [], "eyes": [], "outfit": [], "body": [], "chest": []}
    for item in auto or []:
        en = str(item.get("en") or "").strip()
        zh = str(item.get("zh") or "").strip()
        if not en or not zh:
            continue
        if _CHEST_RX.search(en):
            key = "chest"
        elif _HAIR_RX.search(en):
            key = "hair"
        elif _EYE_RX.search(en):
            key = "eyes"
        elif _CLOTHING_RX.search(en):
            key = "outfit"
        elif _BODY_RX.search(en):
            key = "body"
        else:
            continue
        if zh not in fields[key]:
            fields[key].append(zh)
    return {key: "，".join(values) for key, values in fields.items()}


def _load_payload():
    with open(SOURCE, encoding="utf-8") as f:
        return json.load(f)


def integrate():
    payload = _load_payload()
    with open(TAGS_PATH, encoding="utf-8") as f:
        tag_payload = json.load(f)
    tags = tag_payload.get("tags") or []
    with open(CHARS_PATH, encoding="utf-8") as f:
        chars = json.load(f)

    seen_tags = {_norm_tag(entry.get("en")) for entry in tags if isinstance(entry, dict)}
    tag_by_en = {
        _norm_tag(entry.get("en")): entry
        for entry in tags if isinstance(entry, dict)
    }
    seen_chars = {
        _norm_tag(entry.get("en"))
        for entry in tags + chars
        if isinstance(entry, dict) and entry.get("cat") == "角色"
    }
    seen_char_zh = {
        str(entry.get("zh") or "").strip()
        for entry in tags + chars
        if isinstance(entry, dict) and entry.get("cat") == "角色"
    }

    added_tags = 0
    for source_cat in payload.get("categories") or []:
        cat_id = str(source_cat.get("id") or "")
        if cat_id not in _CATEGORY_MAP and cat_id != "extra":
            continue
        if cat_id in _EXCLUDED_SOURCE_CATEGORIES:
            continue
        for tag in source_cat.get("tags") or []:
            en = _norm_tag(tag.get("en"))
            zh = str(tag.get("zh") or "").strip()
            if not en:
                continue
            main_cat, sub = _classify(cat_id, tag)
            record = {
                "zh": zh or en,
                "en": en,
                "cat": main_cat,
                "sub": sub,
                "nsfw": _is_nsfw(cat_id, tag),
                "app": {},
                "source": "promptforge",
                "source_category": cat_id,
            }
            if cat_id == "artist":
                record["anima_en"] = "@" + en.replace("_", " ")
            old = tag_by_en.get(en)
            if old is not None:
                if old.get("source") == "promptforge":
                    old.update(record)
                continue
            tags.append(record)
            tag_by_en[en] = record
            seen_tags.add(en)
            added_tags += 1

    added_chars = 0
    for char in payload.get("characters") or []:
        en = _norm_tag(char.get("tag"))
        zh = str(char.get("name") or "").strip()
        if not en or not zh or en in seen_chars or zh in seen_char_zh:
            continue
        record = {
            "zh": zh,
            "en": en,
            "cat": "角色",
            "sub": str(char.get("game") or "其他").strip() or "其他",
            "nsfw": False,
            "app": _character_app(char.get("auto")),
            "source": "promptforge",
        }
        chars.append(record)
        seen_chars.add(en)
        seen_char_zh.add(zh)
        added_chars += 1

    with open(TAGS_PATH, "w", encoding="utf-8") as f:
        json.dump(tag_payload, f, ensure_ascii=False, indent=1)
    with open(CHARS_PATH, "w", encoding="utf-8") as f:
        json.dump(chars, f, ensure_ascii=False, indent=1)
    print("integrated tags=%d characters=%d" % (added_tags, added_chars))


if __name__ == "__main__":
    integrate()
