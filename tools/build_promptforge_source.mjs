/**
 * Build the Prompt Forge import source from a handoff HTML file.
 *
 * Usage:
 *   node tools/build_promptforge_source.mjs \
 *     ../PromptForge-交接包/提示词生成器.html \
 *     tools/promptforge_source.json
 *
 * Prompt Forge stores its built-in data in a series of plain JavaScript
 * assignments on `window`. We evaluate only those data scripts, then emit a
 * stable JSON shape consumed by app.py.
 */
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

const input = path.resolve(process.argv[2] || "../PromptForge-交接包/提示词生成器.html");
const output = path.resolve(process.argv[3] || "tools/promptforge_source.json");
const html = fs.readFileSync(input, "utf8");
const dataOnly = html.split("/* ===== js/ai.js ===== */")[0];

const scripts = [...dataOnly.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/gi)]
  .map(match => match[1])
  .filter(source => /window\.PG_(?:TAGS|CHARACTERS|PRESETS|PRESET_CATS|PRESET_CAT_MAP)\b/.test(source));

if (!scripts.length) {
  throw new Error(`No Prompt Forge data scripts found in ${input}`);
}

const window = {};
const context = vm.createContext({
  window,
  console,
  setTimeout,
  clearTimeout,
});
context.globalThis = context;
context.window = window;

for (const source of scripts) {
  vm.runInContext(source, context, { filename: `${input}#data` });
}

const normalizeTag = value => String(value || "").trim().replace(/\s+/g, " ");
const parsePair = value => {
  const text = String(value || "");
  const separator = text.indexOf("|");
  if (separator < 0) return { en: normalizeTag(text), zh: "" };
  return {
    en: normalizeTag(text.slice(0, separator)),
    zh: normalizeTag(text.slice(separator + 1)),
  };
};
const parseList = value => String(value || "")
  .split(";")
  .map(parsePair)
  .filter(item => item.en);

const seen = new Set();
const categories = [];
for (const raw of window.PG_TAGS || []) {
  const tags = [];
  for (const line of String(raw.tags || "").split("\n")) {
    const parsed = parsePair(line);
    if (!parsed.en) continue;
    const key = parsed.en.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    tags.push(parsed);
  }
  if (tags.length) {
    categories.push({
      id: String(raw.id || "").trim(),
      name: String(raw.name || raw.id || "").trim(),
      icon: String(raw.icon || "").trim(),
      tags,
    });
  }
}

const chars = (window.PG_CHARACTERS || [])
  .map(raw => ({
    game: normalizeTag(raw.game),
    gameTag: normalizeTag(raw.gameTag),
    name: normalizeTag(raw.name),
    tag: normalizeTag(raw.tag),
    charZh: normalizeTag(raw.charZh || raw.name),
    auto: parseList(raw.auto),
  }))
  .filter(raw => raw.tag);

const presets = (window.PG_PRESETS || [])
  .map(raw => ({
    name: normalizeTag(raw.name || "预设"),
    desc: normalizeTag(raw.desc),
    cat: normalizeTag(raw.cat || (window.PG_PRESET_CAT_MAP || {})[raw.name] || "场景"),
    tags: parseList(raw.tags),
  }))
  .filter(raw => raw.name && raw.tags.length);

const result = {
  version: 1,
  source: "Prompt Forge handoff",
  categories,
  preset_categories: Array.from(new Set((window.PG_PRESET_CATS || []).map(normalizeTag).filter(Boolean))),
  characters: chars,
  presets,
  stats: {
    tags: categories.reduce((total, category) => total + category.tags.length, 0),
    categories: categories.length,
    characters: chars.length,
    presets: presets.length,
    preset_categories: new Set(presets.map(preset => preset.cat)).size,
  },
};

fs.mkdirSync(path.dirname(output), { recursive: true });
fs.writeFileSync(output, `${JSON.stringify(result, null, 2)}\n`, "utf8");
console.log(JSON.stringify({ output, ...result.stats }, null, 2));
