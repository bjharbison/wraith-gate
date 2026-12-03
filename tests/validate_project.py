#!/usr/bin/env python3
"""Static checks that need no Godot install.

- required files exist
- every res:// path referenced in .gd/.tscn/project.godot resolves
- .gd files indent with tabs only
- autoload names never collide with a class_name
- no global randi()/randf()/randomize() in gameplay code (determinism)
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REQUIRED = [
    "project.godot", "engine/main.tscn", "engine/main.gd", "engine/iso.gd",
    "engine/world_grid.gd", "engine/save_system.gd", "engine/camera_rig.gd",
    "engine/world_view_3d.gd", "combat/combat_system.gd", "combat/combat_data.gd",
    "story/story_director.gd", "simulation/living_city.gd", "ai/narrative_provider.gd",
    "ui/hud.gd", "tests/headless_tests.gd", "docs/3D_MIGRATION.md",
]
GLOBAL_RNG = re.compile(r"(?<![\w.])(randi|randf|randi_range|randf_range|randomize)\s*\(")

errors = []

for rel in REQUIRED:
    if not (ROOT / rel).exists():
        errors.append(f"missing required file: {rel}")

sources = list(ROOT.rglob("*.gd")) + list(ROOT.rglob("*.tscn")) + [ROOT / "project.godot"]
sources = [p for p in sources if ".godot" not in p.parts]

class_names = {}
for p in sources:
    text = p.read_text(encoding="utf-8")
    for ref in re.findall(r'res://[\w/.\-]+', text):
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

if errors:
    print("validate_project: FAIL")
    for e in errors:
        print("  " + e)
    sys.exit(1)
print(f"validate_project: OK ({len(sources)} files, {len(autoloads)} autoloads)")
