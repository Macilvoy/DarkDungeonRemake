"""Generate Defold Lua catalogs from Crowdin JSON files."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "localization"
source = json.loads((ROOT / "source/en.json").read_text(encoding="utf-8"))
def quote(value):
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t") + '"'
def placeholders(value):
    return sorted(re.findall(r"\{[A-Za-z0-9_]+\}", value))
def build(locale, data):
    if not re.fullmatch(r"[A-Za-z0-9_-]+", locale):
        raise ValueError("Invalid locale: " + locale)
    if not isinstance(data, dict):
        raise ValueError("Catalog must be an object")
    lines = ["-- Generated from JSON; do not edit.", "return {"]
    for key, value in sorted(data.items()):
        if key not in source:
            continue
        if not isinstance(value, str):
            raise ValueError(f"{locale}: invalid value for {key}")
        if not value:
            continue
        if placeholders(value) != placeholders(source[key]):
            raise ValueError(f"{locale}: placeholder mismatch for {key}")
        lines.append(f"    [{quote(key)}]={quote(value)},")
    lines.append("}")
    (ROOT / (locale.replace("-", "_") + ".lua")).write_text("\n".join(lines)+"\n", encoding="utf-8")
build("en", source)
locales = ["en"]
for path in sorted((ROOT / "translations").glob("*.json")):
    if path.stem.replace("-", "_") == "en":
        raise ValueError("Translation cannot replace source English")
    build(path.stem, json.loads(path.read_text(encoding="utf-8")))
    locales.append(path.stem)
if len({x.replace("-", "_") for x in locales}) != len(locales):
    raise ValueError("Locale filename collision")
(ROOT / "catalogs.lua").write_text("return {\n" + "".join(
    f"    [{quote(locale)}]=require({quote('localization.'+locale.replace('-', '_'))}),\n"
    for locale in locales) + "}\n", encoding="utf-8")
