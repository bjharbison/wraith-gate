#!/usr/bin/env python3
"""Static checks that need no Godot install.

- required files exist
- every res:// path referenced in .gd/.tscn/project.godot resolves
- .gd files indent with tabs only
- autoload names never collide with a class_name
- no global randi()/randf()/randomize() in gameplay code (determinism)
- story roster (story/data/cast.json) is complete and matches docs/story/BIBLE.md
- every backlog item marked as specced has its spec file
- every shop sign name is in the bible
- shaders (M1-5): only under assets/materials/shaders, each listed in MaterialLibrary.SHADERS,
  includes resolve, globals are declared in project.godot, nothing reads the screen or depth
- difficulty (M1-13): combat_system.gd never reads CombatData.ATTACK_TOKENS (the per-level number wins)
- sprint (M1-14): SPRINT["speed_mult"] and SPRINT["drain"] are read only inside combat/combat_data.gd
- repository size (M4-9): docs/screenshots files over 400 KB only if grandfathered; tracked tree under 300 MB
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REQUIRED = [
    "project.godot", "engine/main.tscn", "engine/main.gd", "engine/iso.gd",
    "engine/world_grid.gd", "engine/save_system.gd", "engine/camera_rig.gd",
    "engine/world_view_3d.gd", "combat/combat_system.gd", "combat/combat_data.gd",
    "story/story_director.gd", "simulation/living_city.gd", "ai/narrative_provider.gd",
    "ui/hud.gd", "ui/screen_fit.gd", "tests/headless_tests.gd", "docs/3D_MIGRATION.md",
    "docs/story/BIBLE.md", "story/data/cast.json", "docs/specs/README.md",
    "assets/asset_table.gd", "assets/materials/material_library.gd", "assets/primitives/primitive_kit.gd",
    "tools/bot_player.gd", "tools/bot_runner.gd", "tools/replay_codec.gd",
    "engine/quality.gd", "engine/settings_store.gd", "ui/pause_menu.gd", "tools/export_smoke.gd",
    "engine/audio/sound_data.gd", "engine/audio/sound_synth.gd", "engine/audio/sound_mix.gd", "engine/audio/audio_director.gd",
    "engine/region.gd", "engine/region_view.gd", "engine/zone_view.gd", "engine/building_kit.gd",
    "engine/zones/downtown_region.gd", "docs/REGION.md", "docs/maps/downtown.txt",
    "engine/zone_dressing.gd", "engine/zones/sign_names.gd",
    "engine/actor_view.gd", "assets/characters/character_kit.gd",
    "engine/facade_kit.gd", "docs/FACADES.md",
    "engine/interior.gd", "engine/world_spaces.gd", "engine/interior_view.gd",
    "engine/zones/interior_clay_office.gd", "engine/zones/interior_sublevel_seven.gd", "engine/zones/interior_paper_lantern.gd", "assets/primitives/boss_kit.gd",
    "story/case_data.gd", "story/beat_sheet.gd", "story/case_generator.gd", "story/case_state.gd",
    "story/case_validator.gd", "docs/STORY.md", "story/dialogue.gd", "story/dialogue/varga.json",
    "story/case_world.gd", "story/case_text.gd", "ui/case_panel.gd",
    "story/dialogue_session.gd", "story/dialogue_templates.gd", "story/case_people.gd",
    "ui/dialogue_screen.gd", "engine/people_view.gd",
    "story/interview.gd", "story/interview_templates.gd",
    "story/canon_case.json", "story/text/canon_clues.json", "story/text/beats.json",
    "story/text/epilogues.json", "story/text/hints.json", "story/text/journal.json", "tools/freeze_canon.gd",
    "story/text/clues.json",
    "story/dialogue/pim.json", "story/dialogue/dragan.json", "story/dialogue/ruk.json",
    "story/dialogue/amparo.json",
    "story/board_logic.gd", "ui/board_screen.gd",
    "story/case_flow.gd", "engine/beat_gate.gd", "ui/accusation_screen.gd", "ui/beat_card.gd",
    "docs/specs/M2-8.md", "story/text/epilogues.json",
    "story/case_hints.gd",
    "story/new_game.gd", "ui/title_screen.gd",
    "assets/materials/shaders/glitch.gdshader",
    "ui/level_up_menu.gd", "ui/character_sheet.gd",
    "simulation/city_data.gd",
    "story/quests.gd", "ui/notebook_screen.gd", "story/text/quests.json", "tests/fixtures/quests/quests.json",
    "story/text/promises.json",
    "story/text/city.json",
    "ui/tutorial_data.gd", "ui/tutorial.gd", "engine/sprint_toggle.gd", "ui/tutorial_probe.gd", "ui/settings_menu.gd",
    "engine/input_bindings.gd", "ui/controls_screen.gd",
    "engine/checkpoint.gd", "ui/downed_screen.gd", "story/text/system.json",
    "story/text/finale.json",
    "engine/city_map.gd", "ui/map_screen.gd", "story/text/map.json",
    "story/case_file.gd", "story/text/casefile.json",
    "story/text/vendors.json",
    "engine/version.gd", "ui/credits_screen.gd", "story/text/credits.json", "tools/build_licenses.gd",
    "tests/screenshots_grandfathered.txt",
]
GLOBAL_RNG = re.compile(r"(?<![\w.])(randi|randf|randi_range|randf_range|randomize)\s*\(")

errors = []

for rel in REQUIRED:
    if not (ROOT / rel).exists():
        errors.append(f"missing required file: {rel}")

sources = list(ROOT.rglob("*.gd")) + list(ROOT.rglob("*.tscn")) + [ROOT / "project.godot"]
sources = [p for p in sources if ".godot" not in p.parts]

# Data files a later backlog item writes; code reads them with a fallback until then.
PENDING_FILES = {}  # story/text/clues.json landed with M3-1 (2026-12-10)
class_names = {}
for p in sources:
    text = p.read_text(encoding="utf-8")
    for ref in re.findall(r'res://[\w/.\-]+', text):
        if ref in PENDING_FILES:
            continue
        if not (ROOT / ref[len("res://"):]).exists():
            errors.append(f"{p.relative_to(ROOT)}: unresolved {ref}")
    if p.suffix == ".gd":
        for n, line in enumerate(text.splitlines(), 1):
            indent = line[: len(line) - len(line.lstrip())]
            if " " in indent:
                errors.append(f"{p.relative_to(ROOT)}:{n}: space indentation")
            if GLOBAL_RNG.search(line.split("#")[0]):
                errors.append(f"{p.relative_to(ROOT)}:{n}: global RNG call")
        m = re.search(r"^class_name\s+(\w+)", text, re.M)
        if m:
            class_names[m.group(1)] = p.relative_to(ROOT)

autoloads = re.findall(r"^(\w+)=\"\*res://", (ROOT / "project.godot").read_text(), re.M)
for a in autoloads:
    if a in class_names:
        errors.append(f"autoload {a} collides with class_name in {class_names[a]}")

# Export presets (M0-7): Windows and Linux x86_64, exported outside git, no keys.
presets_path = ROOT / "export_presets.cfg"
if not presets_path.exists():
    errors.append("missing export_presets.cfg")
else:
    cfg = presets_path.read_text(encoding="utf-8")
    platforms = re.findall(r'^platform="([^"]+)"', cfg, re.M)
    for want in ("Windows Desktop", "Linux"):
        if want not in platforms:
            errors.append(f"export_presets.cfg: no {want} preset")
    for path in re.findall(r'^export_path="([^"]*)"', cfg, re.M):
        if not path.startswith("build/"):
            errors.append(f"export_presets.cfg: export_path {path!r} must be under build/ (gitignored)")
    arches = re.findall(r'^binary_format/architecture="([^"]+)"', cfg, re.M)
    if len(arches) < 2 or any(a != "x86_64" for a in arches):
        errors.append("export_presets.cfg: every preset must target x86_64")
    if re.search(r'^script_encryption_key="[^"]+"', cfg, re.M):
        errors.append("export_presets.cfg: an encryption key is committed")
    for excl in re.findall(r'^exclude_filter="([^"]*)"', cfg, re.M):
        if "tools/" in excl:
            errors.append("export_presets.cfg: tools/ is needed at runtime (DemoPilot); do not exclude it")
    # M0-9: every preset must carry the story data files (cast roster and later case JSON).
    from fnmatch import fnmatchcase
    def _patterns(v):
        return [x.strip() for x in v.split(",") if x.strip()]
    sections = re.split(r'^\[preset\.\d+\]\s*$', cfg, flags=re.M)[1:]
    for sec in sections:
        name = (re.search(r'^name="([^"]*)"', sec, re.M) or [None, "?"])[1]
        inc = re.search(r'^include_filter="([^"]*)"', sec, re.M)
        exc = re.search(r'^exclude_filter="([^"]*)"', sec, re.M)
        for data in ("story/data/cast.json", "story/canon_case.json", "story/dialogue/varga.json",
                     "story/text/canon_clues.json", "story/text/clues.json", "story/text/beats.json",
                     "story/text/epilogues.json", "story/text/hints.json", "story/text/promises.json", "story/text/vendors.json",
                     "story/text/journal.json", "story/text/city.json", "story/text/system.json",
                     "story/text/finale.json", "story/text/map.json", "story/text/casefile.json", "story/text/credits.json"):
            if not inc or not any(fnmatchcase(data, pat) for pat in _patterns(inc.group(1))):
                errors.append(f"export_presets.cfg: preset {name} does not include {data} (add story/*.json to include_filter)")
            if exc and any(fnmatchcase(data, pat) for pat in _patterns(exc.group(1))):
                errors.append(f"export_presets.cfg: preset {name} excludes {data}")
    if len(sections) < 2:
        errors.append("export_presets.cfg: expected a preset section per platform")
if not (ROOT / "docs/INSTALL.md").exists():
    errors.append("missing docs/INSTALL.md")

# Story roster (M0-2): data and bible must agree, and the design's cast sizes hold.
cast_path = ROOT / "story/data/cast.json"
bible_path = ROOT / "docs/story/BIBLE.md"
if cast_path.exists() and bible_path.exists():
    try:
        cast = json.loads(cast_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        cast = None
        errors.append(f"story/data/cast.json: not valid JSON ({exc})")
    if cast is not None:
        bible = bible_path.read_text(encoding="utf-8")
        zones, parts = set(cast["zones"]), cast["day_parts"]
        core, side = cast["core"], cast["side"]
        ids = [c["id"] for c in core + side]
        if len(ids) != len(set(ids)):
            errors.append("cast.json: duplicate character id")
        if len(core) != 6:
            errors.append(f"cast.json: core cast must be 6, found {len(core)}")
        if len(side) < 12:
            errors.append(f"cast.json: side cast must be 12 or more, found {len(side)}")
        if len(parts) != 4:
            errors.append("cast.json: exactly 4 day-parts expected")
        # M3-4: the beat sheet's clock names the same day-parts, in the same order.
        sheet = (ROOT / "story/beat_sheet.gd").read_text(encoding="utf-8")
        m = re.search(r"^const PARTS := (\[.*?\])", sheet, re.M)
        if not m or json.loads(m.group(1)) != parts:
            errors.append("story/beat_sheet.gd: PARTS must equal cast.json day_parts")
        for c in core:
            for key in ("name", "role", "voice", "secret", "lie", "want"):
                if not str(c.get(key, "")).strip():
                    errors.append(f"cast.json: core '{c['id']}' has no {key}")
            if c["culprit_capable"]:
                if len(c["motives"]) < 2 or not set(c["motives"]) <= set(cast["motives"]):
                    errors.append(f"cast.json: core '{c['id']}' needs 2+ known motives")
                if len(c["methods"]) < 2 or not set(c["methods"]) <= set(cast["methods"]):
                    errors.append(f"cast.json: core '{c['id']}' needs 2+ known methods")
            elif c["motives"] or c["methods"] or c.get("accomplice_capable"):
                errors.append(f"cast.json: '{c['id']}' cannot be culprit but has motives, methods or accomplice flag")
            if c.get("keystone") and c["keystone"] not in cast["keystones"]:
                errors.append(f"cast.json: core '{c['id']}' has unknown keystone")
        capable = [c for c in core if c["culprit_capable"]]
        if len(capable) < 4:
            errors.append("cast.json: at least 4 culprit-capable core characters expected")
        for name in cast["motives"]:
            if not any(name in c["motives"] for c in capable):
                errors.append(f"cast.json: motive '{name}' has no possible culprit")
        for name in cast["methods"]:
            if not any(name in c["methods"] for c in capable):
                errors.append(f"cast.json: method '{name}' has no possible culprit")
        for name in cast["keystones"]:
            if sum(1 for c in core if c.get("keystone") == name) != 1:
                errors.append(f"cast.json: keystone '{name}' must have exactly one holder")
        for c in side:
            for key in ("name", "role", "want", "case_role"):
                if not str(c.get(key, "")).strip():
                    errors.append(f"cast.json: side '{c['id']}' has no {key}")
            for key in ("home", "work", "haunt"):
                if c.get(key) not in zones:
                    errors.append(f"cast.json: side '{c['id']}' {key} is not a zone")
            sched = c.get("schedule", {})
            if list(sched.keys()) != parts or not set(sched.values()) <= zones:
                errors.append(f"cast.json: side '{c['id']}' schedule must cover the 4 day-parts with zones")
            # M3-2: the routine (day-part -> place and slot) agrees with the schedule,
            # and every side character has a dialogue file.
            routine = c.get("routine", {})
            if list(routine.keys()) != parts:
                errors.append(f"cast.json: side '{c['id']}' routine must cover the 4 day-parts in order")
            else:
                for part in parts:
                    r = routine[part]
                    if r.get("zone") != sched.get(part):
                        errors.append(f"cast.json: side '{c['id']}' routine and schedule disagree at {part}")
                    if r.get("as") not in ("home", "work", "haunt") or not str(r.get("place", "")).strip():
                        errors.append(f"cast.json: side '{c['id']}' routine at {part} needs a place and as: home, work or haunt")
                    if "inside" in r and r["inside"].get("room") not in cast["interiors"]:
                        errors.append(f"cast.json: side '{c['id']}' routine at {part} names an unknown interior")
            if c.get("home_at", {}).get("zone") != c.get("home"):
                errors.append(f"cast.json: side '{c['id']}' home_at must be in the home zone")
            if not (ROOT / f"story/dialogue/{c['id']}.json").exists():
                errors.append(f"story/dialogue/{c['id']}.json is missing (every side character has a tree, M3-2)")
        canon = cast["canon"]
        by_id = {c["id"]: c for c in core}
        culprit = by_id.get(canon["culprit"])
        if culprit is None or not culprit["culprit_capable"]:
            errors.append("cast.json: canon culprit is not a culprit-capable core character")
        else:
            if canon["motive"] not in culprit["motives"] or canon["method"] not in culprit["methods"]:
                errors.append("cast.json: canon motive or method is not allowed for the canon culprit")
            holder = [c["id"] for c in core if c.get("keystone") == canon["keystone"]]
            if holder == [canon["culprit"]]:
                errors.append("cast.json: canon keystone is held by the culprit")
            theories = {canon["first_theory"], canon["second_theory"]}
            if canon["culprit"] in theories or len(theories) != 2 or holder and holder[0] == canon["first_theory"]:
                errors.append("cast.json: canon leading theories must be two different innocents, the first not the keystone holder")
        # The bible must name every id, name, zone, motive, method and keystone in the data.
        needles = [f"`{i}`" for i in ids + cast["zones"] + cast["interiors"] + cast["motives"]
                   + cast["methods"] + cast["keystones"] + cast["day_parts"] + cast["evidence_kinds"]]
        needles += [c["name"] for c in core + side] + [cast["city"], canon["seed"]]
        for needle in needles:
            if needle not in bible:
                errors.append(f"docs/story/BIBLE.md does not mention {needle} (cast.json and the bible disagree)")
        # Suspects the running game already uses must keep their ids and names.
        director = (ROOT / "story/story_director.gd").read_text(encoding="utf-8")
        for sid, sname in re.findall(r'\{"id": "(\w+)", "name": "([^"]+)"', director):
            if sid not in by_id or by_id[sid]["name"] != sname:
                errors.append(f"cast.json: suspect '{sid}' ({sname}) in story_director.gd is missing or renamed")

# Asset layer (M0-3): asset paths only in the table, materials only in the library.
ASSET_EXT = re.compile(r'"[^"\n]*\.(?:glb|gltf|png|jpg|jpeg|webp|hdr|ogg|wav|mp3|ttf|otf)"', re.I)
MATERIAL_NEW = re.compile(r"\b(?:StandardMaterial3D|ShaderMaterial|ORMMaterial3D)\.new\(|\.gdshader\b")
TABLE = ROOT / "assets/asset_table.gd"
MATERIALS_DIR = ROOT / "assets/materials"
asset_sources = [p for ext in ("*.gd", "*.tscn", "*.tres", "*.gdshader") for p in ROOT.rglob(ext)]
for p in asset_sources:
    rel = p.relative_to(ROOT)
    if ".godot" in p.parts or rel.parts[0] == "tests" or p == TABLE or MATERIALS_DIR in p.parents:
        continue
    for n, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
        if ASSET_EXT.search(line) and "save_png(" not in line:
            errors.append(f"{rel}:{n}: asset path outside assets/asset_table.gd")
        if MATERIAL_NEW.search(line):
            errors.append(f"{rel}:{n}: material or shader made outside assets/materials/")
# Shader set (M1-5).
SHADER_DIR = MATERIALS_DIR / "shaders"
lib_text = (MATERIALS_DIR / "material_library.gd").read_text(encoding="utf-8")
m = re.search(r"^const SHADERS := \[(.*?)\]", lib_text, re.M | re.S)
listed = re.findall(r'"(\w+)"', m.group(1)) if m else []
if not listed:
    errors.append("material_library.gd: SHADERS list not found")
project_text = (ROOT / "project.godot").read_text(encoding="utf-8")
gm = re.search(r"^\[shader_globals\]\n(.*?)(?=^\[|\Z)", project_text, re.M | re.S)
declared_globals = set(re.findall(r"^(\w+)=\{", gm.group(1), re.M)) if gm else set()
for name in listed:
    if not (SHADER_DIR / f"{name}.gdshader").exists():
        errors.append(f"MaterialLibrary.SHADERS: {name}.gdshader is missing")
# M1-16: facade clutter is presentation. It may not name an RNG, the grid or
# the simulation, and it never builds a physics body (a prop that blocks is a layout row).
facade = ROOT / "engine/facade_kit.gd"
if facade.exists():
    ftext = facade.read_text(encoding="utf-8")
    code = "\n".join(line.split("#")[0] for line in ftext.splitlines())
    for word in ("RandomNumberGenerator", "WorldGrid", "CombatSystem", "StaticBody3D", "CollisionShape3D", "Story.", "City."):
        if word in code:
            errors.append(f"engine/facade_kit.gd: names {word}; facade clutter is view-only and never blocks")

for p in list(ROOT.rglob("*.gdshader")) + list(ROOT.rglob("*.gdshaderinc")):
    if ".godot" in p.parts:
        continue
    rel = p.relative_to(ROOT)
    if p.parent != SHADER_DIR:
        errors.append(f"{rel}: shaders live in assets/materials/shaders/")
        continue
    if p.suffix == ".gdshader" and p.stem not in listed:
        errors.append(f"{rel}: not listed in MaterialLibrary.SHADERS")
    text = p.read_text(encoding="utf-8")
    for inc in re.findall(r'#include "res://([^"]+)"', text):
        if not (ROOT / inc).exists():
            errors.append(f"{rel}: unresolved include {inc}")
    for inc in re.findall(r'#include "(?!res://)([^"]+)"', text):
        errors.append(f"{rel}: include {inc} must be a res:// path")
    for g in re.findall(r"^global uniform \w+ (\w+)", text, re.M):
        if g not in declared_globals:
            errors.append(f"{rel}: global uniform {g} is not declared under [shader_globals] in project.godot")
    # Deck rule: no screen-space reads (they force an extra full-screen copy and differ per renderer).
    for hint in ("hint_screen_texture", "hint_depth_texture", "hint_normal_roughness_texture"):
        if hint in text:
            errors.append(f"{rel}: {hint} is not allowed (Deck preset has no screen-space passes)")

if TABLE.exists():
    licenses = (ROOT / "assets/LICENSES.md").read_text(encoding="utf-8")
    table_text = TABLE.read_text(encoding="utf-8")
    for block in re.findall(r"^const (?:MODELS|TEXTURES|AUDIO) := \{(.*?)\}", table_text, re.M | re.S):
        for ref in re.findall(r'"res://([^"]+)"', block):
            if not ref.startswith("assets/"):
                errors.append(f"asset_table.gd: {ref} is not under assets/")
            if not (ROOT / ref).exists():
                errors.append(f"asset_table.gd: {ref} does not exist")
            m = re.match(r"assets/kits/([^/]+)/", ref)
            if m and m.group(1) not in licenses:
                errors.append(f"asset_table.gd: pack {m.group(1)} is not listed in assets/LICENSES.md")
# Kits (M0-4): licensed, no source formats, size limits, textures at most 2K.
kits_dir = ROOT / "assets/kits"
licenses_md = (ROOT / "assets/LICENSES.md").read_text(encoding="utf-8")
if kits_dir.exists():
    for pack in sorted(d for d in kits_dir.iterdir() if d.is_dir()):
        if not ((pack / "LICENSE.txt").exists() or (pack / "LICENSE.md").exists()):
            errors.append(f"assets/kits/{pack.name}: no LICENSE.txt or LICENSE.md")
        rows = [l for l in licenses_md.splitlines() if pack.name in l]
        if not any("https://github.com/" in l and "CC0" in l for l in rows):
            errors.append(f"assets/LICENSES.md: no row for {pack.name} with a GitHub URL and CC0")
assets_total = 0
for f in (ROOT / "assets").rglob("*"):
    if not f.is_file():
        continue
    rel = f.relative_to(ROOT)
    if f.suffix.lower() in (".fbx", ".obj", ".mtl", ".blend", ".psd"):
        errors.append(f"{rel}: source format not allowed under assets/")
    size = f.stat().st_size
    assets_total += size
    if size > 20 * 1024 * 1024:
        errors.append(f"{rel}: over 20 MB")
    if f.suffix.lower() == ".png":
        head = f.read_bytes()[:24]
        if head[:8] == b"\x89PNG\r\n\x1a\n":
            w, h = int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")
            if w > 2048 or h > 2048:
                errors.append(f"{rel}: texture {w}x{h} is over 2048 px")
if assets_total > 150 * 1024 * 1024:
    errors.append(f"assets/ is {assets_total // (1024 * 1024)} MB, over 150 MB")

# Region (M1-1, M1-2): the zone list in the region data, the roster and the files agree.
region_path = ROOT / "engine/zones/downtown_region.gd"
if region_path.exists() and cast_path.exists():
    region_text = region_path.read_text(encoding="utf-8")
    region_zones = re.findall(r'\{"id": "(\w+)", "name": "[^"]+", "rect": Rect2i', region_text)
    cast_zones = json.loads(cast_path.read_text(encoding="utf-8")).get("zones", [])
    if sorted(region_zones) != sorted(cast_zones):
        errors.append(f"downtown_region.gd zones {region_zones} do not match cast.json zones {cast_zones}")
    for z in region_zones:
        if not (ROOT / f"engine/zones/zone_{z}.gd").exists():
            errors.append(f"missing zone layout engine/zones/zone_{z}.gd")
    cast_interiors = json.loads(cast_path.read_text(encoding="utf-8")).get("interiors", [])
    doors = re.findall(r'\{"id": "(\w+)", "zone": "\w+", "landmark"', region_text)
    if sorted(doors) != sorted(cast_interiors):
        errors.append(f"downtown_region.gd doors {doors} do not match cast.json interiors {cast_interiors}")
    bible_text = bible_path.read_text(encoding="utf-8") if bible_path.exists() else ""
    layout_files = sorted((ROOT / "engine/zones").glob("zone_*.gd")) + sorted((ROOT / "engine/zones").glob("interior_*.gd"))
    for zf in layout_files:
        for mark in re.findall(r'^\t\t"(\w+)": \{"name": "', zf.read_text(encoding="utf-8"), re.M):
            if f"`{mark}`" not in bible_text:
                errors.append(f"{zf.name}: landmark {mark} is not in docs/story/BIBLE.md (names go into the bible first)")

# Difficulty (M1-13): the attack-token cap comes from the level, so the simulation
# may not read the default constant directly.
cs_path = ROOT / "combat/combat_system.gd"
if cs_path.exists():
    for n, line in enumerate(cs_path.read_text(encoding="utf-8").splitlines(), 1):
        if "CombatData.ATTACK_TOKENS" in line.split("#")[0]:
            errors.append(f"combat/combat_system.gd:{n}: reads CombatData.ATTACK_TOKENS; use attack_tokens() (difficulty)")

# Sprint (M1-14): the raw multiplier and drain are read only by CombatData's
# clamping helpers (sprint_mult, sprint_drain), so nothing can bypass the clamp.
SPRINT_RAW = re.compile(r'SPRINT\s*\[\s*"(speed_mult|drain)"\s*\]')
for gd in sorted(ROOT.rglob("*.gd")):
    rel = gd.relative_to(ROOT).as_posix()
    if rel == "combat/combat_data.gd" or rel.startswith(".godot/"):
        continue
    for n, line in enumerate(gd.read_text(encoding="utf-8").splitlines(), 1):
        if SPRINT_RAW.search(line.split("#")[0]):
            errors.append(f"{rel}:{n}: reads SPRINT[\"speed_mult\"/\"drain\"]; use CombatData.sprint_mult() / sprint_drain() (clamped)")

# Sign names (M1-3): every board name in sign_names.gd is in the bible's "Signs" list.
signs_path = ROOT / "engine/zones/sign_names.gd"
if signs_path.exists() and bible_path.exists():
    bible_signs = bible_path.read_text(encoding="utf-8")
    m = re.search(r"^### Signs.*?(?=^### |^## |\Z)", bible_signs, re.M | re.S)
    allowed = set()
    if m:
        for line in m.group(0).splitlines():
            if line.startswith("- **"):
                body = line.split(":**", 1)[-1].strip().rstrip(".")
                allowed.update(n.strip().upper() for n in body.split(","))
    for name in re.findall(r'"([A-Z0-9][A-Z0-9 &\']+)"', signs_path.read_text(encoding="utf-8")):
        if name not in allowed:
            errors.append(f"engine/zones/sign_names.gd: sign \"{name}\" is not in docs/story/BIBLE.md section 7 Signs")

view = ROOT / "engine/world_view_3d.gd"
if view.exists() and 'Color("#' in view.read_text(encoding="utf-8"):
    errors.append("engine/world_view_3d.gd: Color(\"#...\") literal; name it in engine/palette.gd")

# M3-1: text is chosen by what a clue reveals, never by the case's truth block.
_ct = ROOT / "story/case_text.gd"
if _ct.exists():
    _code = "\n".join(line.split("#")[0] for line in _ct.read_text(encoding="utf-8").splitlines())
    if "truth_facts" in _code or '["truth"]' in _code:
        errors.append("story/case_text.gd: reads the truth block (text is keyed by revealed facts only)")
# M2-1: the case code is pure simulation, and every id it rolls from is in the bible first.
CASE_FILES = ["story/case_data.gd", "story/beat_sheet.gd", "story/case_generator.gd", "story/case_state.gd",
              "story/case_validator.gd", "story/dialogue.gd", "story/case_text.gd",
              "story/dialogue_session.gd", "story/dialogue_templates.gd", "story/case_people.gd",
              "story/interview.gd", "story/interview_templates.gd", "story/board_logic.gd",
              "story/case_flow.gd", "story/case_hints.gd", "story/new_game.gd", "story/quests.gd",
              "story/case_file.gd"]
for rel in CASE_FILES:
    path = ROOT / rel
    if not path.exists():
        continue
    code = "\n".join(line.split("#")[0] for line in path.read_text().splitlines())
    for banned, why in ((r"\b(Story|City|Narrative|SaveSystem|Settings)\.", "reads an autoload"),
                        (r"\bVector[23]i?\b", "uses a vector (cases are plain JSON data)"),
                        (r"\b(Region|WorldGrid|CombatSystem)\b", "reaches into the world (take data as arguments)")):
        if re.search(banned, code):
            errors.append(f"{rel}: {why}")
# M2-8 (test_case_flow_never_reads_truth): in case_flow.gd only `func outcome`
# reads the truth; the offer lists and the link rule use known facts alone. The
# accusation screen shows CaseFlow's lists and never reads it either.
case_flow = ROOT / "story/case_flow.gd"
if case_flow.exists():
    func = ""
    for line in case_flow.read_text().splitlines():
        m = re.match(r"(static\s+)?func\s+(\w+)", line)
        if m:
            func = m.group(2)
        elif line and not line[0].isspace():
            func = ""
        if '["truth"]' in line.split("#")[0] and func != "outcome":
            errors.append(f"story/case_flow.gd: reads the truth outside func outcome ({func or 'top level'})")
accusation_screen = ROOT / "ui/accusation_screen.gd"
if accusation_screen.exists():
    code = "\n".join(line.split("#")[0] for line in accusation_screen.read_text().splitlines())
    for banned in ("deduce(", "viable(", '["truth"]', "truth_facts"):
        if banned in code:
            errors.append(f"ui/accusation_screen.gd: contains {banned} (it offers CaseFlow's lists only)")
# M2-9 (test_bot_case_never_reads_truth): the bot plays from what the player
# knows; it never reads the truth block or the accusation's answer key.
bot_player = ROOT / "tools/bot_player.gd"
if bot_player.exists():
    code = "\n".join(line.split("#")[0] for line in bot_player.read_text().splitlines())
    # M3-13: Dialogue.context reads the culprit (guilty); the bot asks the director instead.
    for banned in ('["truth"]', "truth_facts", '["accusation"]', "Dialogue.context"):
        if banned in code:
            errors.append(f"tools/bot_player.gd: contains {banned} (the bot never reads the truth)")
# M2-9: the bot's temporary "grant" command is gone (a clue found with no reach check).
for rel in ("tools/bot_runner.gd", "engine/main.gd"):
    code = "\n".join(line.split("#")[0] for line in (ROOT / rel).read_text().splitlines())
    if re.search(r'^\s*"grant"\s*:', code, re.M):
        errors.append(f"{rel}: still applies the retired \"grant\" story command")
# M2-11 (check 14): CaseHints cannot see the truth (not even the word, comments
# included), rolls nothing and reads no autoload: every input is the player's.
case_hints = ROOT / "story/case_hints.gd"
if case_hints.exists():
    text = case_hints.read_text(encoding="utf-8")
    if "truth" in text:
        errors.append("story/case_hints.gd: contains the word truth (hints follow known facts only)")
    if GLOBAL_RNG.search(text) or re.search(r"\b(RandomNumberGenerator|rng)\b", text):
        errors.append("story/case_hints.gd: uses an RNG (hints are computed, never rolled)")
    if re.search(r"\b(Story|City|Narrative|SaveSystem|Settings)\.", text):
        errors.append("story/case_hints.gd: names an autoload (the screens pass hints_on in)")
# M3-6: New Game never sees the case's answer (not even the word) and rolls
# nothing; its seed words are the bible's (section 2, "New Case seeds").
new_game = ROOT / "story/new_game.gd"
if new_game.exists():
    text = new_game.read_text(encoding="utf-8")
    if "truth" in text:
        errors.append("story/new_game.gd: contains the word truth (it asks the generator only whether a seed is playable)")
    if GLOBAL_RNG.search(text) or re.search(r"\bRandomNumberGenerator\b", text):
        errors.append("story/new_game.gd: uses an RNG (the clock reading main passes in only picks the offer)")
    bible = (ROOT / "docs/story/BIBLE.md").read_text(encoding="utf-8")
    for name in ("FIRST", "SECOND"):
        m = re.search(r"const " + name + r" := \[(.*?)\]", text, re.S)
        words = re.findall(r'"([A-Z]+)"', m.group(1)) if m else []
        if len(words) != 32:
            errors.append(f"story/new_game.gd: {name} should hold 32 words (found {len(words)})")
        for w in words:
            if not re.search(r"\b" + w + r"\b", bible):
                errors.append(f"story/new_game.gd: seed word {w} is not in docs/story/BIBLE.md")
# M2-6: the board screen shows what BoardLogic returns; it never deduces or reads the truth.
board_screen = ROOT / "ui/board_screen.gd"
if board_screen.exists():
    code = "\n".join(line.split("#")[0] for line in board_screen.read_text().splitlines())
    for banned in ("deduce(", '["truth"]', "truth_facts"):
        if banned in code:
            errors.append(f"ui/board_screen.gd: contains {banned} (the board shows what BoardLogic returns)")
# M2-7: a lie is caught only by finding its clue; only the director says so.
for path in ROOT.rglob("*.gd"):
    rel = path.relative_to(ROOT).as_posix()
    if rel.startswith(".godot/") or rel == "story/story_director.gd":
        continue
    if "lie_caught.emit" in path.read_text(encoding="utf-8"):
        errors.append(f"{rel}: emits lie_caught (only StoryDirector.find_clue may)")
# M2-5: CaseWorld may read Region and layouts, but no autoload and no node.
case_world = ROOT / "story/case_world.gd"
if case_world.exists():
    code = "\n".join(line.split("#")[0] for line in case_world.read_text().splitlines())
    if re.search(r"\b(Story|City|Narrative|SaveSystem|Settings)\.", code):
        errors.append("story/case_world.gd: reads an autoload")
    if re.search(r"\b(Node|Node2D|Node3D|Control|MeshInstance3D|Label|CanvasLayer|get_tree)\b", code):
        errors.append("story/case_world.gd: names a node class (simulation only)")
case_data = ROOT / "story/case_data.gd"
if case_data.exists() and bible_path.exists():
    cd_text = case_data.read_text()
    bible_text = bible_path.read_text()
    ids = set()
    for key in ("claim", "true", "gap", "why", "herring", "detail", "early", "decisive", "accomplice_act"):
        ids.update(re.findall(r'"%s": "([a-z0-9_]+)"' % key, cd_text))
    access = re.findall(r'"access": \{([^}]*)\}', cd_text)
    for block in access:
        ids.update(re.findall(r': "([a-z0-9_]+)"', block))
    standing = re.search(r"const STANDING := \[(.*?)\]", cd_text, re.S)
    if standing:
        ids.update(re.findall(r'"([a-z0-9_]+)"', standing.group(1)))
    if len(ids) < 60:
        errors.append(f"story/case_data.gd: only {len(ids)} ids found; the bible check is not reading the tables")
    for name in sorted(ids):
        if f"`{name}`" not in bible_text:
            errors.append(f"story/case_data.gd: `{name}` is not in docs/story/BIBLE.md (names and facts go into the bible first)")

# M2-2: dialogue files. The schema is checked in Godot (Dialogue.check); here only
# what must hold before the engine runs: valid JSON, the right person, tabs, no truth.
dialogue_dir = ROOT / "story/dialogue"
if dialogue_dir.exists() and cast_path.exists():
    try:
        _cast = json.loads(cast_path.read_text(encoding="utf-8"))
        cast_people = {c["id"] for c in _cast.get("core", []) + _cast.get("side", [])}
    except (json.JSONDecodeError, KeyError):
        cast_people = set()
    for path in sorted(dialogue_dir.glob("*.json")):
        rel = f"story/dialogue/{path.name}"
        raw = path.read_text(encoding="utf-8")
        try:
            data = json.loads(raw)
        except json.JSONDecodeError as exc:
            errors.append(f"{rel}: not valid JSON ({exc})")
            continue
        if data.get("person") != path.stem:
            errors.append(f"{rel}: person must be '{path.stem}'")
        if cast_people and path.stem not in cast_people:
            errors.append(f"{rel}: '{path.stem}' is not in story/data/cast.json")
        if "truth:" in raw:
            errors.append(f"{rel}: names a truth fact (dialogue never reads or shows the truth)")
        if re.search(r"^ +\S", raw, re.M):
            errors.append(f"{rel}: indent with tabs")
# M2-3: the text tables and the frozen Canon Case. Valid JSON with tabs; text
# never names a truth fact; the frozen case is the canon seed's and carries its
# truth only in its own truth block (the game never shows that block).
text_dir = ROOT / "story/text"
if text_dir.exists():
    for path in sorted(text_dir.glob("*.json")):
        rel = f"story/text/{path.name}"
        raw = path.read_text(encoding="utf-8")
        try:
            json.loads(raw)
        except json.JSONDecodeError as exc:
            errors.append(f"{rel}: not valid JSON ({exc})")
            continue
        if "truth:" in raw:
            errors.append(f"{rel}: names a truth fact (text never shows the truth)")
        if re.search(r"^ +\S", raw, re.M):
            errors.append(f"{rel}: indent with tabs")
canon_path = ROOT / "story/canon_case.json"
if canon_path.exists() and cast_path.exists():
    try:
        canon = json.loads(canon_path.read_text(encoding="utf-8"))
        canon_block = json.loads(cast_path.read_text(encoding="utf-8")).get("canon", {})
        if canon.get("seed") != canon_block.get("seed") or canon.get("mode") != "canon":
            errors.append("story/canon_case.json: not the canon seed's case (re-freeze with tools/freeze_canon.gd)")
        for clue in canon.get("clues", []):
            if any(str(f).startswith("truth:") for f in clue.get("reveals", [])):
                errors.append(f"story/canon_case.json: clue {clue.get('id')} reveals a truth fact")
    except json.JSONDecodeError as exc:
        errors.append(f"story/canon_case.json: not valid JSON ({exc})")
# Only the generator and the freeze tool name the frozen file: nothing else may
# read the Canon Case around CaseGenerator.generate.
for path in sorted(ROOT.rglob("*.gd")):
    rel = path.relative_to(ROOT).as_posix()
    if rel.startswith(".godot/") or rel in ("story/case_generator.gd", "tools/export_smoke.gd", "tests/headless_tests.gd"):
        continue
    if re.search(r'"res://story/canon_case\.json"', path.read_text(encoding="utf-8")):
        errors.append(f"{rel}: reads story/canon_case.json directly (only CaseGenerator.frozen does)")
for path in sorted(ROOT.rglob("*.gd")):
    rel = path.relative_to(ROOT).as_posix()
    if rel.startswith(".godot/") or rel == "ui/dialogue_screen.gd" or rel == "ai/narrative_provider.gd":
        continue
    if re.search(r"\bNarrative\.rephrase\b", path.read_text(encoding="utf-8")):
        errors.append(f"{rel}: only ui/dialogue_screen.gd may call Narrative.rephrase")

# M3-8: every perk's stat maps to a STAT_CLAMPS key (max_hp_base -> max_hp),
# and PERK_ORDER and PERKS hold the same ids.
cd_path = ROOT / "combat/combat_data.gd"
if cd_path.exists():
    cd = cd_path.read_text(encoding="utf-8")
    perks_m = re.search(r"^const PERKS := \{(.*?)^\}", cd, re.M | re.S)
    clamps_m = re.search(r"^const STAT_CLAMPS := \{(.*?)^\}", cd, re.M | re.S)
    order_m = re.search(r"^const PERK_ORDER := \[(.*?)\]", cd, re.M)
    if not (perks_m and clamps_m and order_m):
        errors.append("combat/combat_data.gd: PERKS, STAT_CLAMPS or PERK_ORDER not found")
    else:
        clamp_keys = set(re.findall(r'^\s*"(\w+)":', clamps_m.group(1), re.M))
        perk_rows = re.findall(r'^\s*"(\w+)": \{[^\n]*"stat": "(\w+)"', perks_m.group(1), re.M)
        for pid, stat in perk_rows:
            key = "max_hp" if stat == "max_hp_base" else stat
            if key not in clamp_keys:
                errors.append(f"combat/combat_data.gd: perk {pid} raises {stat}, which has no STAT_CLAMPS row")
        order = re.findall(r'"(\w+)"', order_m.group(1))
        if sorted(order) != sorted(pid for pid, _ in perk_rows) or len(order) != len(set(order)):
            errors.append("combat/combat_data.gd: PERK_ORDER and PERKS do not hold the same ids")

# Backlog and specs: an [O] item marked "spec: yes" must have docs/specs/<id>.md.
backlog = (ROOT / "docs/BACKLOG.md").read_text(encoding="utf-8") if (ROOT / "docs/BACKLOG.md").exists() else ""
for item_id in re.findall(r"^- \[ \] (M\d+-\d+) \[O\].*\(spec: yes\)", backlog, re.M):
    if not (ROOT / f"docs/specs/{item_id}.md").exists():
        errors.append(f"docs/BACKLOG.md says {item_id} has a spec, but docs/specs/{item_id}.md is missing")

# M3-5: the live quest slate parses and every giver is a side character.
_qpath = ROOT / "story/text/quests.json"
if _qpath.exists():
    try:
        _slate = json.loads(_qpath.read_text())
        _side = {c["id"] for c in json.loads((ROOT / "story/data/cast.json").read_text())["side"]}
        for _q in _slate.get("quests", []):
            if _q.get("giver") not in _side:
                errors.append(f"story/text/quests.json: {_q.get('id')} giver {_q.get('giver')!r} is not a side id")
            # M3-14: every live quest has its offer toast.
            _h = _q.get("hint")
            if not isinstance(_h, str) or not (1 <= len(_h) <= 80):
                errors.append(f"story/text/quests.json: {_q.get('id')} needs a hint of 1 to 80 characters")
    except Exception as exc:
        errors.append(f"story/text/quests.json: not valid JSON ({exc})")

# M3-14: the views draw who is wanted; they never work it out from the quests.
for _rel, _banned in (("engine/people_view.gd", ("quests_offered", "quest_slate", "Quests.")),
                      ("ui/notebook_screen.gd", ("quests_offered",))):
    _p = ROOT / _rel
    if _p.exists():
        _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
        for _b in _banned:
            if _b in _code:
                errors.append(f"{_rel}: names {_b} (M3-14: the view is handed who is wanted)")

# M3-15: the city's looks are data the view reads; only the material library moves a
# material, and the views never write to the city.
_cd = ROOT / "simulation/city_data.gd"
if _cd.exists():
    _code = "\n".join(line.split("#")[0] for line in _cd.read_text(encoding="utf-8").splitlines())
    for _b in ("Palette.", "MaterialLibrary", "Color("):
        if _b in _code:
            errors.append(f"simulation/city_data.gd: names {_b} (M3-15: a look's tint is a Palette name string)")
_look_ok = {"engine/zone_view.gd", "engine/interior_view.gd"}
# The LOOKS row and ZoneView.look_now carry a "window_lit" key: a field of the look, not the uniform.
_look_keys_ok = {"simulation/city_data.gd", "engine/zone_view.gd"}
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT).as_posix()
    if _rel.startswith("assets/materials/") or _rel.startswith("tests/") or _rel.startswith(".godot/"):
        continue
    _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
    for _b in ('"unrest"', '"window_lit"'):
        if _b in _code and _rel not in _look_keys_ok:
            errors.append(f"{_rel}: names {_b} (M3-15: only MaterialLibrary names a look's uniforms)")
    if "set_look(" in _code and _rel not in _look_ok:
        errors.append(f"{_rel}: calls set_look( (M3-15: only ZoneView and InteriorView move a look group)")
for _rel in ("engine/zone_view.gd", "engine/region_view.gd", "engine/world_view_3d.gd", "ui/hud.gd"):
    _p = ROOT / _rel
    if _p.exists():
        _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
        for _b in ("nudge(", "set_roster(", "set_gate(", "raise_panic_floor(", "apply_beat_effect("):
            if _b in _code:
                errors.append(f"{_rel}: calls {_b} (M3-15: the view reads the city and writes nothing back)")

# M4-2: the tutorial is pure; it reads a snapshot and never the game.
for _rel in ("ui/tutorial.gd", "ui/tutorial_data.gd"):
    _p = ROOT / _rel
    if _p.exists():
        _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
        for _b in ("Story.", "City.", "Settings.", "SaveSystem.", "Narrative.", "Input.", "Vector2", "Vector3", "extends Node"):
            if _b in _code:
                errors.append(f"{_rel}: names {_b} (M4-2: the tutorial reads a snapshot, nothing else)")
# M4-2: every shader that moves with TIME honours reduced motion; only Hud.action_label names a button.
for _p in sorted((ROOT / "assets/materials/shaders").glob("*.gdshader*")):
    _t = _p.read_text(encoding="utf-8")
    if "TIME" in _t and "wg_motion" not in _t:
        errors.append(f"{_p.relative_to(ROOT).as_posix()}: uses TIME without wg_motion (M4-2: reduced motion)")
for _p in sorted(list((ROOT / "ui").glob("*.gd")) + [ROOT / "engine/main.gd"]):
    _rel = _p.relative_to(ROOT).as_posix()
    if _rel == "ui/hud.gd":
        continue
    _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
    if '"B" if' in _code or '"E" if' in _code:
        errors.append(f"{_rel}: picks a button by hand (M4-2: only Hud.action_label names a button)")
# M4-8: prompts name the player's buttons, so no screen or main writes a gameplay button by hand.
for _p in sorted(list((ROOT / "ui").glob("*.gd")) + [ROOT / "engine/main.gd"]):
    _rel = _p.relative_to(ROOT).as_posix()
    _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
    for _b in ('"E: ', '"B: ', "Interact B", "Interact E", "Dash A", "Dash Space"):
        if _b in _code:
            errors.append(f"{_rel}: names the gameplay button {_b!r} by hand (M4-8: prompts follow the bindings)")
_tp = ROOT / "ui/tutorial_probe.gd"
if _tp.exists():
    _code = "\n".join(line.split("#")[0] for line in _tp.read_text(encoding="utf-8").splitlines())
    for _b in ("Story.", "City.", "Settings.", "SaveSystem.", "Narrative.", ".step(", "find_clue", "board_command", "apply_save", "set_tuning"):
        if _b in _code:
            errors.append(f"ui/tutorial_probe.gd: names {_b} (M4-2: the probe reads and never writes)")
    if re.search(r'\b(combat|story|case_world|spaces)\.[\w\.\[\]"]*\s*=[^=]', _code):
        errors.append("ui/tutorial_probe.gd: assigns through an argument (M4-2: read-only)")
_st = ROOT / "engine/sprint_toggle.gd"
if _st.exists():
    _code = "\n".join(line.split("#")[0] for line in _st.read_text(encoding="utf-8").splitlines())
    for _b in ("Input.", "Settings."):
        if _b in _code:
            errors.append(f"engine/sprint_toggle.gd: names {_b} (M4-2: main reads the button and the setting)")
_tut_banned_dirs = ("tools/", "combat/", "story/")
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT).as_posix()
    if not (_rel.startswith(_tut_banned_dirs) or _rel == "engine/save_system.gd"):
        continue
    _code = "\n".join(line.split("#")[0] for line in _p.read_text(encoding="utf-8").splitlines())
    if re.search(r"\bTutorial", _code) or "tutorial_seen" in _code or "sprint_mode" in _code:
        errors.append(f"{_rel}: names the tutorial or a M4-2 setting (M4-2: what was taught is a setting, never save or replay data)")

# M4-15: checkpoints and the downed screen.
def _code_of(rel):
    return "\n".join(line.split("#")[0] for line in (ROOT / rel).read_text(encoding="utf-8").splitlines())
# M4-19: the beat card's time is presentation only.
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT).as_posix()
    if _rel.startswith(".godot/") or _rel in ("ui/beat_card.gd", "tests/headless_tests.gd"):
        continue
    _code = _code_of(_rel)
    if "SHOW_SECONDS" in _code or "show_seconds(" in _code or ".time_left(" in _code:
        errors.append(f"{_rel}: reads the beat card's timer (M4-19: the card's time is presentation only)")
if "SHOW_SECONDS" in _code_of("ui/beat_card.gd"):
    errors.append("ui/beat_card.gd: still has SHOW_SECONDS (M4-19: show_seconds replaced it)")
# M4-17: the seed left the HUD.
_code = _code_of("ui/hud.gd")
if "seed_text" in _code or "Seed %s" in _code:
    errors.append("ui/hud.gd: shows the seed (M4-17: the pause menu's case line and the case file show it)")
if (ROOT / "engine/checkpoint.gd").exists():
    _code = _code_of("engine/checkpoint.gd")
    for _b in ("Story.", "City.", "Settings.", "SaveSystem.", "Narrative.", "Input.", "FileAccess", "Vector2", "Vector3", "extends Node"):
        if _b in _code:
            errors.append(f"engine/checkpoint.gd: names {_b} (M4-15: Checkpoint is pure; main writes)")
    if GLOBAL_RNG.search(_code):
        errors.append("engine/checkpoint.gd: global RNG call")
if (ROOT / "ui/downed_screen.gd").exists():
    _code = _code_of("ui/downed_screen.gd")
    for _b in ("SaveSystem.", "Story.", "Settings.", "Input.", "load_game", "new_game", '"Get back up"', '"Quit to title"'):
        if _b in _code:
            errors.append(f"ui/downed_screen.gd: contains {_b} (M4-15: main acts; the words are in story/text/system.json)")
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT).as_posix()
    if _rel.startswith(".godot/"):
        continue
    _text = _p.read_text(encoding="utf-8")
    if _rel.startswith(("tools/", "story/")) and ("Checkpoint." in _text or "raise_hp_floor" in _text):
        errors.append(f"{_rel}: names Checkpoint. or raise_hp_floor (M4-15: only main writes checkpoints and lifts the floor)")
    if "retry from the last save" in _text:
        errors.append(f"{_rel}: says 'retry from the last save' (M4-15: the downed screen replaced that message)")
    if "raise_hp_floor(" in _text and _rel not in ("engine/main.gd", "combat/combat_system.gd", "tests/headless_tests.gd"):
        errors.append(f"{_rel}: calls raise_hp_floor (M4-15: main only, after a load from the downed screen)")
_main_code = (ROOT / "engine/main.gd").read_text(encoding="utf-8")
if 'show_center("Clay' in _main_code:
    errors.append("engine/main.gd: shows the old centre message when Clay is down (M4-15)")
if _main_code.count("raise_hp_floor(") != 2:
    errors.append(f"engine/main.gd: raise_hp_floor( appears {_main_code.count('raise_hp_floor(')} times (M4-15: the retry and load rows only)")
if _main_code.count("save_game(Checkpoint.SLOT, true)") != 1:
    errors.append("engine/main.gd: save_game(Checkpoint.SLOT, true) must appear exactly once (M4-15: in _checkpoint_tick)")
for _b in ("SaveSystem.read()", "SaveSystem.has_save()"):
    if _b in _main_code:
        errors.append(f"engine/main.gd: calls {_b} with no slot (M4-15: say which file, or take the newest)")
_sys = ROOT / "story/text/system.json"
if _sys.exists():
    try:
        _data = json.loads(_sys.read_text(encoding="utf-8"))
    except Exception as ex:
        _data = None
        errors.append(f"story/text/system.json: not JSON ({ex})")
    if _data is not None and (not isinstance(_data, dict) or len(_data) != 9 or not all(isinstance(v, str) and v for v in _data.values())):
        errors.append("story/text/system.json: must be a flat object of nine non-empty strings (M4-15)")
# M4-14: the finale table's shape, and the bot never learns of the page.
_fin = ROOT / "story/text/finale.json"
if _fin.exists():
    try:
        _fd = json.loads(_fin.read_text(encoding="utf-8"))
    except Exception as ex:
        _fd = None
        errors.append(f"story/text/finale.json: not JSON ({ex})")
    if _fd is not None:
        _ok = isinstance(_fd, dict) and set(_fd) == {"aperture", "objective_open", "sealed_toast", "lock_toast"}
        if _ok:
            _ap = _fd["aperture"]
            _ok = (isinstance(_ap, dict) and set(_ap) == {"tag", "title", "body"}
                   and all(isinstance(v, str) and v for v in _ap.values())
                   and all(isinstance(_fd[k], str) and _fd[k] for k in ("objective_open", "sealed_toast", "lock_toast")))
        if not _ok:
            errors.append("story/text/finale.json: must hold exactly aperture {tag, title, body}, objective_open, sealed_toast, lock_toast, all non-empty strings (M4-14)")
for _tp in sorted((ROOT / "tools").rglob("*")):
    if _tp.is_file() and _tp.suffix in (".gd", ".py", ".sh"):
        _tt = _tp.read_text(encoding="utf-8", errors="replace")
        for _w in ("aperture_page_seen", "APERTURE_FLAG", "finale_due"):
            if _w in _tt:
                errors.append(f"{_tp.relative_to(ROOT)}: names {_w} (M4-14: the bot never learns of the aperture page)")

# M4-3: audio stays in engine/audio/; events named in code are table rows; volumes never reach a save or replay.
AUDIO_DIR = ROOT / "engine/audio"
_audio_words = re.compile(r"\b(?:AudioServer|AudioStreamPlayer|AudioStreamWAV|AudioEffect)\w*")
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT)
    if ".godot" in _p.parts or _rel.parts[0] == "tests" or AUDIO_DIR in _p.parents:
        continue
    for _n, _line in enumerate(_p.read_text(encoding="utf-8").splitlines(), 1):
        if _audio_words.search(_line):
            errors.append(f"{_rel}:{_n}: names an audio class outside engine/audio/ (M4-3)")
if AUDIO_DIR.exists():
    for _p in sorted(AUDIO_DIR.glob("*.gd")):
        _t = _p.read_text(encoding="utf-8")
        for _w in ("Story.", "City.", "Settings.", "SaveSystem.", "Narrative.", "to_save", "apply_save"):
            if _w in _t:
                errors.append(f"engine/audio/{_p.name}: contains {_w} (M4-3: the director is handed its collaborators)")
        if "RandomNumberGenerator" in _t and _p.name != "sound_synth.gd":
            errors.append(f"engine/audio/{_p.name}: names RandomNumberGenerator (only sound_synth.gd may)")
    _sd = (AUDIO_DIR / "sound_data.gd").read_text(encoding="utf-8")
    _ev = re.search(r"^const EVENTS := \{(.*?)^\}", _sd, re.M | re.S)
    _events = set(re.findall(r'^\t"([\w.]+)": \{', _ev.group(1), re.M)) if _ev else set()
    _ui = re.search(r"^const UI_EVENTS := \{(.*?)\}", _sd, re.M | re.S)
    _ui_keys = set(re.findall(r'"(\w+)":', _ui.group(1))) if _ui else set()
    if not _events:
        errors.append("engine/audio/sound_data.gd: EVENTS could not be read (M4-3)")
    for _d in ("engine", "ui"):
        for _p in sorted((ROOT / _d).rglob("*.gd")):
            _t = _p.read_text(encoding="utf-8")
            # audio.play(...) anywhere, bare play(...) inside engine/audio/ (FxPool has its own play).
            _pat = r'(?:\baudio\.|(?<![\w.]))(play|play_at|ui|_emit|_start)\("([^"]+)"[,)]' if AUDIO_DIR in _p.parents else r'\baudio\.(play|play_at|ui)\("([^"]+)"[,)]'
            for _m in re.finditer(_pat, _t):
                _ok = _m.group(2) in (_ui_keys if _m.group(1) == "ui" else _events)
                if not _ok:
                    errors.append(f"{_p.relative_to(ROOT)}: {_m.group(1)}(\"{_m.group(2)}\") is not a SoundData row (M4-3)")
for _d in ("tools", "story", "combat"):
    for _p in sorted((ROOT / _d).rglob("*.gd")):
        if "volume_" in _p.read_text(encoding="utf-8"):
            errors.append(f"{_p.relative_to(ROOT)}: names volume_ (M4-3: volumes are settings, never save or replay data)")
if "volume_" in (ROOT / "engine/save_system.gd").read_text(encoding="utf-8"):
    errors.append("engine/save_system.gd: names volume_ (M4-3)")

# M4-10: the city map. CityMap is pure and never names the case's answer;
# MapScreen draws what it is handed; the bot never sees either.
if (ROOT / "engine/city_map.gd").exists():
    if "truth" in (ROOT / "engine/city_map.gd").read_text(encoding="utf-8"):
        errors.append("engine/city_map.gd: contains 'truth', even in a comment (M4-10)")
    _code = _code_of("engine/city_map.gd")
    if re.search(r"\b(Story|City|Narrative|SaveSystem|Settings)\.", _code):
        errors.append("engine/city_map.gd: reads an autoload (M4-10: pure)")
    if re.search(r"\b(Node|Node2D|Node3D|Control|MeshInstance3D|Label|CanvasLayer|get_tree)\b", _code):
        errors.append("engine/city_map.gd: names a node class (M4-10: pure)")
    if GLOBAL_RNG.search(_code) or "RandomNumberGenerator" in _code:
        errors.append("engine/city_map.gd: uses an RNG (M4-10)")
    if "all_points(" in _code:
        errors.append("engine/city_map.gd: calls all_points( (M4-10: leads come from points that can be found now)")
if (ROOT / "ui/map_screen.gd").exists():
    _code = _code_of("ui/map_screen.gd")
    if re.search(r"\b(Story|City|Narrative|SaveSystem|Settings)\.", _code):
        errors.append("ui/map_screen.gd: reads an autoload (M4-10: it draws what it is handed)")
    for _b in ("CaseWorld", "case_world", "Quests.", "BeatSheet.", "CaseState", "CityData.", "CityMap.", ".points(", "people_rows(", "find_clue"):
        if _b in _code:
            errors.append(f"ui/map_screen.gd: contains {_b} (M4-10: it draws what it is handed)")
_mm = re.search(r"^func _map_info\(.*?(?=^func |\Z)", _code_of("engine/main.gd"), re.M | re.S)
if _mm and ("case_world.points(" not in _mm.group(0) or "all_points(" in _mm.group(0)):
    errors.append("engine/main.gd: _map_info must hand the map case_world.points( and never all_points( (M4-10)")
for _rel in ("tools/bot_player.gd", "tools/bot_runner.gd", "tools/replay_codec.gd"):
    if (ROOT / _rel).exists():
        _t = (ROOT / _rel).read_text(encoding="utf-8")
        if "CityMap" in _t or "MapScreen" in _t:
            errors.append(f"{_rel}: names CityMap or MapScreen (M4-10: the bot never opens the map)")

# M4-11: the case file. CaseFile never names the case's answer (comments too)
# and rolls nothing; its table is flat, short and says nothing of the answer.
if (ROOT / "story/case_file.gd").exists():
    _t = (ROOT / "story/case_file.gd").read_text(encoding="utf-8")
    if "truth" in _t.lower():
        errors.append("story/case_file.gd: contains 'truth' in some letter case, even in a comment (M4-11)")
    _code = _code_of("story/case_file.gd")
    if GLOBAL_RNG.search(_code) or "RandomNumberGenerator" in _code:
        errors.append("story/case_file.gd: uses an RNG (M4-11)")
if (ROOT / "story/text/casefile.json").exists():
    try:
        _cf = json.loads((ROOT / "story/text/casefile.json").read_text(encoding="utf-8"))
    except ValueError as _e:
        _cf = None
        errors.append(f"story/text/casefile.json: not JSON ({_e})")
    if _cf is not None and not isinstance(_cf, dict):
        errors.append("story/text/casefile.json: not a flat object (M4-11)")
    elif _cf is not None:
        for _k, _v in _cf.items():
            if not isinstance(_v, str):
                errors.append(f"story/text/casefile.json: {_k} is not a string (M4-11)")
            elif len(_v) > 80 or "truth" in _v.lower():
                errors.append(f"story/text/casefile.json: {_k} is over 80 characters or says truth (M4-11)")
if (ROOT / "ui/notebook_screen.gd").exists():
    _code = _code_of("ui/notebook_screen.gd")
    for _b in ("CaseFile.rows", "to_save", "Story."):
        if _b in _code:
            errors.append(f"ui/notebook_screen.gd: contains {_b} (M4-11: it shows the rows it is handed)")
for _p in sorted((ROOT / "tools").rglob("*.gd")):
    _t = _p.read_text(encoding="utf-8")
    if "case_file_seen" in _t or "CaseFile." in _t:
        errors.append(f"{_p.relative_to(ROOT)}: names case_file_seen or CaseFile. (M4-11: the bot never sees the case file)")

# M4-12: credits buy a meal. Every seller has its six lines; the bot never
# buys; only CombatSystem spends credits; the view draws what it is handed.
_VKEYS = ("item", "offer", "shut", "bought", "credits", "full")
if (ROOT / "combat/combat_data.gd").exists():
    _cd = (ROOT / "combat/combat_data.gd").read_text(encoding="utf-8")
    _vm = re.search(r"^const VENDORS := \{(.*?)^\}", _cd, re.M | re.S)
    _vids = re.findall(r'^\t"(\w+)":', _vm.group(1), re.M) if _vm else []
    if not _vids:
        errors.append("combat/combat_data.gd: no VENDORS table found (M4-12)")
    try:
        _vt = json.loads((ROOT / "story/text/vendors.json").read_text(encoding="utf-8"))
    except (OSError, ValueError) as _e:
        _vt = {}
        errors.append(f"story/text/vendors.json: unreadable ({_e})")
    for _id in _vids:
        _row = _vt.get(_id) if isinstance(_vt, dict) else None
        if not isinstance(_row, dict):
            errors.append(f"story/text/vendors.json: no row for {_id} (M4-12)")
            continue
        for _k in _VKEYS:
            _v = _row.get(_k)
            if not isinstance(_v, str) or not (1 <= len(_v) <= 60) or re.search(r"\d", _v):
                errors.append(f"story/text/vendors.json: {_id}.{_k} is not a 1 to 60 character line with no digit (M4-12)")
if (ROOT / "tools/bot_player.gd").exists() and '"buy"' in _code_of("tools/bot_player.gd"):
    errors.append('tools/bot_player.gd: contains "buy" (M4-12: the bot never buys)')
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = str(_p.relative_to(ROOT))
    if _rel.startswith(".") or "/." in _rel or _rel == "combat/combat_system.gd":
        continue
    _t = _p.read_text(encoding="utf-8")
    if '["credits"] -=' in _t or 'maxi(0, int(player["credits"])' in _t:
        errors.append(f"{_rel}: spends credits (M4-12: only CombatSystem.buy_meal does)")
if (ROOT / "engine/world_view_3d.gd").exists():
    _t = (ROOT / "engine/world_view_3d.gd").read_text(encoding="utf-8")
    for _b in ("VENDORS", "meal_check"):
        if _b in _t:
            errors.append(f"engine/world_view_3d.gd: contains {_b} (M4-12: the view draws the marks it is handed)")

# M4-16: one version, said once in code and once in project.godot; the credits
# show what they are handed and no screen names a button by hand.
if (ROOT / "engine/version.gd").exists():
    _nm = re.search(r'^const NAME := "([^"]+)"', (ROOT / "engine/version.gd").read_text(encoding="utf-8"), re.M)
    _pv = re.search(r'^config/version="([^"]*)"', (ROOT / "project.godot").read_text(encoding="utf-8"), re.M)
    if not _nm:
        errors.append("engine/version.gd: no const NAME (M4-16)")
    if not _pv:
        errors.append("project.godot: no config/version (M4-16)")
    if _nm and _pv and _nm.group(1) != _pv.group(1):
        errors.append(f"project.godot config/version {_pv.group(1)} does not match GameVersion.NAME {_nm.group(1)}")
    if _nm and not re.fullmatch(r"\d+\.\d+\.\d+", _nm.group(1)):
        errors.append(f"engine/version.gd: NAME {_nm.group(1)} is not three numbers (M4-16)")
for _rel in ("ui/credits_screen.gd", "ui/title_screen.gd"):
    if not (ROOT / _rel).exists():
        continue
    _code = _code_of(_rel)
    for _b in ('"A"', '"B"', '"Enter"', '"Esc"', "PAD_LABELS", "KEY_LABELS"):
        if _b in _code:
            errors.append(f"{_rel}: contains {_b} (M4-16: hints go through CasePanel)")
if (ROOT / "ui/credits_screen.gd").exists():
    _code = _code_of("ui/credits_screen.gd")
    if re.search(r"\b(Story|City|Narrative|SaveSystem|Settings)\.", _code) or "FileAccess" in _code or "CaseText." in _code:
        errors.append("ui/credits_screen.gd: reads an autoload, a file or CaseText (M4-16: it shows the pages it is handed)")

# M4-4: the Deck preset as recorded in docs/PERF.md is the one in quality.gd,
# key for key and value for value, in order.
_perf = (ROOT / "docs/PERF.md").read_text(encoding="utf-8")
_m = re.search(r"^## Deck preset as recorded[^\n]*\n(.*?)(?=^## |\Z)", _perf, re.M | re.S)
_doc_rows = re.findall(r"^\| `(\w+)` \| (.+?) \|\s*$", _m.group(1), re.M) if _m else []
_q = (ROOT / "engine/quality.gd").read_text(encoding="utf-8")
_qm = re.search(r'^\t"deck": \{\n(.*?)^\t\},', _q, re.M | re.S)
_code_rows = []
if _qm:
    for _line in _qm.group(1).splitlines():
        _t = _line.split("#")[0].strip()
        _r = re.fullmatch(r'"(\w+)":\s*(.+?),', _t)
        if _r:
            _code_rows.append((_r.group(1), _r.group(2).strip()))
if not _doc_rows or not _code_rows:
    errors.append("docs/PERF.md or engine/quality.gd: the Deck preset could not be read (M4-4)")
elif [k for k, _ in _doc_rows] != [k for k, _ in _code_rows]:
    _gone = [k for k, _ in _code_rows if k not in [d for d, _ in _doc_rows]] or [k for k, _ in _doc_rows if k not in [c for c, _ in _code_rows]] or ["order"]
    errors.append(f"docs/PERF.md: the Deck table's keys differ from quality.gd ({_gone[0]}) (M4-4)")
else:
    for (_k, _dv), (_, _cv) in zip(_doc_rows, _code_rows):
        if _dv.strip() != _cv:
            errors.append(f"docs/PERF.md: Deck {_k} is {_dv.strip()} but quality.gd says {_cv} (M4-4)")
# M4-4: the title photo is read only once the title is up; the runner never
# names the save autoload (it is the second caller of the load steps).
_mc = _code_of("engine/main.gd")
if "LaunchArgs.title_shot(" not in _mc:
    errors.append("engine/main.gd: does not call LaunchArgs.title_shot( (M4-4)")
_rd = _mc[_mc.find("func _ready()"):]
_rd = _rd[:_rd.find("\nfunc ", 1)]
if '"screenshot-title"' not in _rd or "_show_title()" not in _rd or _rd.find('"screenshot-title"') < _rd.find("_show_title()"):
    errors.append('engine/main.gd: _ready must read "screenshot-title" only after _show_title() (M4-4)')
if "SaveSystem" in _code_of("tools/bot_runner.gd"):
    errors.append("tools/bot_runner.gd: names SaveSystem (M4-4: SaveStore statics only)")
# M4-18: a layout is given the logical screen; only ScreenFit names a screen size.
SCREEN_SIZE_ALLOWED = ("ui/screen_fit.gd",)
_size_re = re.compile(r"(?<![\w.])(1280|800|640|400)(\.0)?(?![\w.])")
for _rel in sorted([p.relative_to(ROOT).as_posix() for p in (ROOT / "ui").glob("*.gd")] + ["engine/main.gd", "engine/camera_rig.gd"]):
    if _rel in SCREEN_SIZE_ALLOWED:
        continue
    for _n, _line in enumerate(_code_of(_rel).splitlines(), 1):
        if _size_re.search(_line):
            errors.append(f"{_rel}:{_n}: names a screen size (M4-18: ask ScreenFit)")

# M4-20: only MaterialLibrary names the disc's uniforms; only PeopleView draws the disc.
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT).as_posix()
    if _rel.startswith(".godot/") or _rel.startswith("assets/materials/") or _rel.startswith("tests/"):
        continue
    _code = _code_of(_rel)
    for _w in ("disc_color", "disc_energy", "disc_alpha"):
        if _w in _code:
            errors.append(f"{_rel}: names the person disc's uniform {_w} (M4-20: only MaterialLibrary does)")
    if _rel != "engine/people_view.gd":
        for _w in ("person_disc(", "PersonDiscs"):
            if _w in _code:
                errors.append(f"{_rel}: draws the person disc ({_w}) (M4-20: only PeopleView does)")
_pv = _code_of("engine/people_view.gd")
for _w in ("seed", "RandomNumberGenerator", "randi", "randf", "rng", "Light3D", "set_shader_parameter"):
    if _w in _pv:
        errors.append(f"engine/people_view.gd: contains {_w} (M4-20: the view reads its bodies only)")

# M4-21: only BeatGate.after_load rebuilds an old file's accusation, and the
# rebuild reads the truth only through CaseFlow.outcome.
_sd = _code_of("story/story_director.gd").splitlines()
_body = []
_in = False
for _line in _sd:
    if _line.startswith("func rebuild_accusation("):
        _in = True
    elif _in and _line.startswith("func "):
        break
    if _in:
        _body.append(_line)
if not _body:
    errors.append("story/story_director.gd: no rebuild_accusation (M4-21)")
elif "truth" in "\n".join(_body):
    errors.append("story/story_director.gd: rebuild_accusation reads the truth (M4-21: only CaseFlow.outcome does)")
for _p in sorted(ROOT.rglob("*.gd")):
    _rel = _p.relative_to(ROOT).as_posix()
    if _rel.startswith(".godot/") or _rel.startswith("tests/") or _rel in ("story/story_director.gd", "engine/beat_gate.gd"):
        continue
    if "rebuild_accusation(" in _code_of(_rel):
        errors.append(f"{_rel}: rebuilds the accusation (M4-21: only BeatGate.after_load does, on a load)")

# M4-9: repository size.
SCREENSHOT_DIR = ROOT / "docs/screenshots"
SCREENSHOT_MAX = 400 * 1024               # bytes; a larger file must be on the list
GRANDFATHERED = ROOT / "tests/screenshots_grandfathered.txt"
GRANDFATHERED_MAX = 131                   # lines when the list was made; may be lowered, never raised
TREE_MAX = 300 * 1024 * 1024              # bytes; the tracked working tree


def _tracked_files():
    """(paths, walked). Path objects of `git ls-files -z` that exist and are not
    links. If git is missing or fails: every file under ROOT with no path part
    named .git or .godot, and walked is True."""
    try:
        _r = subprocess.run(["git", "-C", str(ROOT), "ls-files", "-z"], capture_output=True)
        _out = _r.stdout if _r.returncode == 0 else b""
    except OSError:
        _out = b""
    _names = [n for n in _out.decode("utf-8", "replace").split("\0") if n]
    if _names:
        _paths = []
        for _n in _names:
            _f = ROOT / _n
            if _f.is_file() and not _f.is_symlink():
                _paths.append(_f)
        return _paths, False
    _paths = []
    for _f in ROOT.rglob("*"):
        _parts = _f.relative_to(ROOT).parts
        if ".git" in _parts or ".godot" in _parts:
            continue
        if _f.is_file() and not _f.is_symlink():
            _paths.append(_f)
    return _paths, True


def _check_screenshot_sizes():
    """Appends to errors. Walks SCREENSHOT_DIR on disk (rglob), not git, so a new
    picture fails before it is committed. Skips *.import."""
    _list_rel = GRANDFATHERED.relative_to(ROOT).as_posix()
    _lines = GRANDFATHERED.read_text(encoding="utf-8").splitlines() if GRANDFATHERED.exists() else []
    _listed = set(_lines)
    if SCREENSHOT_DIR.exists():
        for _f in sorted(SCREENSHOT_DIR.rglob("*")):
            if not _f.is_file() or _f.suffix == ".import":
                continue
            _size = _f.stat().st_size
            _rel = _f.relative_to(ROOT).as_posix()
            if _size > SCREENSHOT_MAX and _rel not in _listed:
                errors.append(f"{_rel}: {_size // 1024} KB, over 400 KB (M4-9: save run screenshots as .jpg under 300 KB, docs/RUN_RULES.md; do not add it to {_list_rel})")
    for _line in _lines:
        if not _line.startswith("docs/screenshots/") or _line.endswith(".import"):
            errors.append(f"{_list_rel}: {_line} is not a picture under docs/screenshots/ (M4-9)")
            continue
        _f = ROOT / _line
        if not _f.is_file():
            errors.append(f"{_list_rel}: {_line} no longer exists; remove the line (M4-9: the list only shrinks)")
        elif _f.stat().st_size <= SCREENSHOT_MAX:
            errors.append(f"{_list_rel}: {_line} is {_f.stat().st_size // 1024} KB, no longer over 400 KB; remove the line (M4-9: the list only shrinks)")
    if _lines != sorted(set(_lines)):
        errors.append(f"{_list_rel}: lines must be sorted and unique (M4-9)")
    if len(_lines) > GRANDFATHERED_MAX:
        errors.append(f"{_list_rel}: {len(_lines)} lines, more than {GRANDFATHERED_MAX} (M4-9: the list only shrinks; a new picture is a .jpg)")


def _check_tree_size():
    """Appends to errors when the sum of _tracked_files() sizes is over TREE_MAX."""
    _paths, _walked = _tracked_files()
    _total = 0
    _by_dir = {}
    for _f in _paths:
        _size = _f.stat().st_size
        _total += _size
        _parts = _f.relative_to(ROOT).parts
        if len(_parts) >= 3:
            _d = _parts[0] + "/" + _parts[1]
        elif len(_parts) == 2:
            _d = _parts[0]
        else:
            _d = "."
        _by_dir[_d] = _by_dir.get(_d, 0) + _size
    if _total <= TREE_MAX:
        return
    _top = sorted(_by_dir.items(), key=lambda kv: (-kv[1], kv[0]))[:3]
    _largest = ", ".join(f"{_d} {_s / 1048576:.1f} MB" for _d, _s in _top)
    _what = "working tree (git unavailable, walked)" if _walked else "tracked tree"
    errors.append(f"{_what} is {_total / 1048576:.1f} MB, over {TREE_MAX // 1048576} MB (M4-9); largest: {_largest}")


_check_screenshot_sizes()
_check_tree_size()

if errors:
    print("validate_project: FAIL")
    for e in errors:
        print("  " + e)
    sys.exit(1)
print(f"validate_project: OK ({len(sources)} files, {len(autoloads)} autoloads)")
