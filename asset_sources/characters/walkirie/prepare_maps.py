"""Tint verified project textures to reproduce the sealed palette."""
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

candidate, originals = map(Path, sys.argv[1:])
materials = {}
for line in (candidate / "final_painted.mtl").read_text().splitlines():
    fields = line.split()
    if not fields:
        continue
    if fields[0] == "newmtl":
        name = fields[1]
        materials[name] = {}
    elif fields[0] in ("Kd", "Pr", "Pm"):
        materials[name][fields[0]] = list(map(float, fields[1:]))
provenance = {}
for name, data in materials.items():
    family = next((value for key, value in {
        "wool":"wool", "twill":"wool", "weave":"wool", "bronze":"bronze", "skin":"skin",
        "hair":"hair", "blond":"hair", "braid":"hair", "steel":"steel", "gunmetal":"steel", "rose":"skin", "iris":"skin", "pupil":"skin", "thread":"wool", "iron":"iron", "fabric":"wool", "auburn":"hair", "ivory":"skin",
    }.items() if key in name), "leather")
    root = originals / family
    data["family"] = family
    provenance[family] = json.loads((root / "provenance.json").read_text())
    hashes = provenance[family]["sha256"] = {}
    for channel in ("basecolor", "roughness", "normal", "metallic"):
        source = root / f"{channel}.png"
        assert Image.open(source).size == (1024, 1024)
        hashes[channel] = hashlib.sha256(source.read_bytes()).hexdigest()
    color = np.asarray(Image.open(root / "basecolor.png").convert("L"), dtype=float) / 255
    detail = 1 + .26 * (color - color.mean())
    tinted = np.clip(detail[:, :, None] * np.array(data["Kd"]) * 255, 0, 255)
    Image.fromarray(np.rint(tinted).astype(np.uint8)).save(candidate / "maps" / f"{name}.png")
(candidate / "materials.json").write_text(json.dumps({"materials": materials, "inputs": provenance}, indent=2))
