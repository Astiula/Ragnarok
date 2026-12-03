"""Build the reusable Godot inventory scene and render its roster sheet."""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

sprite_path, report_path, font_path, output_path, scene_path = map(Path, sys.argv[1:])
report = json.loads(report_path.read_text())
sprite = Image.open(sprite_path).convert("RGBA").resize((74, 74), Image.Resampling.LANCZOS)
colors = {"asgard": "#659ccc", "chaos": "#d29f52"}
normal = ImageFont.truetype(str(font_path), 13)
number = ImageFont.truetype(str(font_path), 19)
title = ImageFont.truetype(str(font_path), 26)
sheet = Image.new("RGBA", (1032, 682), "#111b27")
draw = ImageDraw.Draw(sheet)
draw.text((26, 19), "Counter inventory", font=title, fill="#ffffff")
y = 63
for group, tint in colors.items():
    counters = [unit for unit in report["inventory"] if unit["sheet_group"] == group]
    draw.text((26, y), f"{group.title()} · {len(counters)}", font=normal, fill="#d0dfed")
    face = ImageOps.colorize(sprite.convert("L"), "#111820", tint).convert("RGBA")
    face.putalpha(sprite.getchannel("A"))
    for i, unit in enumerate(counters):
        x = 26 + (i % 11) * 90
        top = y + 23 + (i // 11) * 136
        sheet.alpha_composite(face, (x, top))
        strength = unit["strength"]
        if strength is not None:
            draw.text((x + 37, top + 39), str(strength), anchor="mm", font=number, fill="white")
        words = unit["name"].replace(" – ", " ").split()
        lines = "\n".join(words) if len(unit["name"]) > 11 and len(words) > 1 else unit["name"]
        draw.multiline_text((x + 37, top + 79), lines, anchor="ma", align="center", font=normal, fill="#eaf1fa")
    y += 293
sheet.convert("RGB").save(output_path)

# Sheet layout is a catalogue. It does not specify gameplay teams or setup.
scene = [
    '[gd_scene load_steps=2 format=3]',
    '',
    '[ext_resource type="PackedScene" path="res://assets/packs/default/board/counters/counter.glb" id="1_counter"]',
    '',
    '[node name="CounterInventory" type="Node3D"]',
]
for section, group in enumerate(colors):
    group_node = group.title()
    scene.extend(("", f'[node name="{group_node}" type="Node3D" parent="."]'))
    scene.append(f"position = Vector3(0, 0, {section * 3.9})")
    counters = [unit for unit in report["inventory"] if unit["sheet_group"] == group]
    for i, unit in enumerate(counters):
        node_name = f"Counter{i + 1:02}"
        scene.extend((
            "",
            f'[node name="{node_name}" parent="{group_node}" instance=ExtResource("1_counter")]',
            f"position = Vector3({(i % 11) * 1.4:.1f}, 0, {(i // 11) * 1.4:.1f})",
            f'metadata/roster_name = {json.dumps(unit["name"], ensure_ascii=False)}',
            f'metadata/sheet_group = "{group}"',
            f'metadata/sheet_copy = {unit["copy"]}',
        ))
        label = unit["name"]
        if unit["strength"] is not None:
            scene.append(f'metadata/printed_strength = {unit["strength"]}')
            label += f'\n{unit["strength"]}'
        scene.extend((
            "",
            f'[node name="Print" type="Label3D" parent="{group_node}/{node_name}"]',
            "position = Vector3(0, 0.145, 0)",
            "rotation = Vector3(-1.5707963, 0, 0)",
            f"text = {json.dumps(label, ensure_ascii=False)}",
            "font_size = 48",
            "pixel_size = 0.003",
            "outline_size = 8",
            "shaded = false",
        ))
scene_path.write_text("\n".join(scene) + "\n", encoding="utf-8")
