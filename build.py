"""Checks and packs the mod.

Usage: py -I build.py [--no-tests]

Needs lupa for the Lua compiler and the tests. The check against the schema of the game needs
lxml and the installed game, without them it is left out.
"""
import glob
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
import zipfile

NAME = "FS25_CoworkerHUD.zip"
DESC_VERSION = "117"
LANGUAGES = ("de", "en", "fr")
MAX_LINES = 450
SCHEMA = r"C:\Program Files (x86)\Farming Simulator 2025\shared\xml\schema\modDesc.xsd"
FORBIDDEN = ("pcall", "xpcall", "load", "loadstring", "collectgarbage", "print")
ICON_SIZE = 131200

FILES = [
    "modDesc.xml",
    "icon_mod.dds",
    "images/odometer.dds",
    "images/tractor.dds",
    "images/trailer.dds",
    "l10n/l10n_de.xml",
    "l10n/l10n_en.xml",
    "l10n/l10n_fr.xml",
    "scripts/CoworkerHUD.lua",
    "scripts/compat/DrivingFeelPressure.lua",
    "scripts/compat/FarmEconomyFuel.lua",
    "scripts/compat/TrailMeFollower.lua",
    "scripts/crew/CrewList.lua",
    "scripts/crew/FillForecast.lua",
    "scripts/hud/CrewBar.lua",
    "scripts/hud/CrewBarLayout.lua",
    "scripts/hud/HudBackground.lua",
    "scripts/hud/MeterBar.lua",
    "scripts/hud/MeterTexts.lua",
    "scripts/hud/SpeedMeterAnchor.lua",
    "scripts/settings/HudSettings.lua",
    "scripts/settings/SettingsRows.lua",
    "scripts/vehicle/CargoCollector.lua",
    "scripts/vehicle/FuelWarning.lua",
    "scripts/vehicle/OwnVehicle.lua",
    "scripts/vehicle/VehicleState.lua",
    "sounds/fuelWarning.ogg",
]

os.chdir(os.path.dirname(os.path.abspath(__file__)))


def find(pattern):
    return sorted(path.replace("\\", "/") for path in glob.glob(pattern, recursive=True))


def read(path):
    with open(path, encoding="utf-8") as file:
        return file.read()


def check_files():
    """The list above and the folders hold the same files."""
    found = [path for folder in ("images", "l10n", "scripts", "sounds") for path in find(folder + "/**/*.*")]
    listed = [path for path in FILES if "/" in path]
    return ["not in both the list and the folders: " + path for path in sorted(set(found) ^ set(listed))]


def check_scripts(scripts):
    """All scripts are loaded, compile, stay short and only use plain characters."""
    from lupa import lua51

    errors = []
    root = ET.parse("modDesc.xml").getroot()
    if root.get("descVersion") != DESC_VERSION:
        errors.append("descVersion is not " + DESC_VERSION)
    listed = [node.get("filename") for node in root.iter("sourceFile")]
    if sorted(listed) != scripts:
        errors.append("scripts differ from modDesc.xml: " + ", ".join(sorted(set(listed) ^ set(scripts))))
    compile_lua = lua51.LuaRuntime().eval("function(code, name) local f, message = loadstring(code, name) return message end")
    for path in scripts:
        code = read(path)
        message = compile_lua(code, "=" + path)
        if message is not None:
            errors.append(message)
        if code.count("\n") > MAX_LINES:
            errors.append("%s has %d lines" % (path, code.count("\n")))
        if not code.isascii():
            errors.append("%s has special characters" % path)
        for call in FORBIDDEN:
            if re.search(r"(?<![\w.:])%s\s*\(" % call, code):
                errors.append("%s uses %s()" % (path, call))
    return errors


def check_texts(scripts):
    """Every language has the same texts with the same placeholders, every used text exists."""
    errors, texts = [], {}
    for language in LANGUAGES:
        nodes = list(ET.parse("l10n/l10n_%s.xml" % language).getroot().iter("text"))
        texts[language] = {node.get("name"): node.get("text") for node in nodes}
        if len(texts[language]) != len(nodes):
            errors.append("a text is listed twice in " + language)
    first = texts[LANGUAGES[0]]
    for language in LANGUAGES[1:]:
        for name in sorted(set(first) ^ set(texts[language])):
            errors.append("%s is not in every language" % name)
        for name in set(first) & set(texts[language]):
            if re.findall(r"%[sd]", first[name]) != re.findall(r"%[sd]", texts[language][name]):
                errors.append("%s has other placeholders in %s" % (name, language))

    code = "\n".join(read(path) for path in scripts)
    used = set(re.findall(r"\$l10n_(\w+)", read("modDesc.xml"))) | set(re.findall(r'"(MHUD_\w*[a-zA-Z0-9])"', code))
    for setting in re.findall(r'\{ id = "(\w+)"', read("scripts/settings/HudSettings.lua")):
        used |= {"MHUD_%s_title" % setting, "MHUD_%s_tooltip" % setting}
    errors += ["missing text " + name for name in sorted(used - set(first))]
    errors += ["unused text " + name for name in sorted(set(first) - used)]
    return errors


def check_schema():
    if not os.path.exists(SCHEMA):
        return []
    try:
        from lxml import etree
    except ImportError:
        return []
    schema = etree.XMLSchema(etree.parse(SCHEMA))
    schema.validate(etree.parse("modDesc.xml"))
    return ["modDesc.xml:%d %s" % (error.line, error.message) for error in schema.error_log]


def run_tests():
    result = subprocess.run([sys.executable, "-I", "-B", "tests/run_tests.py"], capture_output=True, text=True,
                            encoding="utf-8", errors="replace")
    print(result.stdout.strip().split("\n")[-1])
    if result.returncode != 0:
        return [result.stdout, result.stderr[-1500:]]
    return []


def pack():
    with zipfile.ZipFile(NAME, "w", zipfile.ZIP_DEFLATED) as archive:
        for path in FILES:
            archive.write(path, path)
    print("ZIP: %s, %d files, %.0f KB" % (NAME, len(FILES), os.path.getsize(NAME) / 1024))


def main():
    scripts = sorted(path for path in FILES if path.endswith(".lua"))
    errors = check_files() or check_scripts(scripts) + check_texts(scripts) + check_schema()
    if os.path.getsize("icon_mod.dds") != ICON_SIZE:
        errors.append("icon_mod.dds has an unexpected size")
    if not errors and "--no-tests" not in sys.argv:
        errors = run_tests()
    if errors:
        raise SystemExit("Not packed:\n" + "\n".join(errors))
    pack()


if __name__ == "__main__":
    main()
