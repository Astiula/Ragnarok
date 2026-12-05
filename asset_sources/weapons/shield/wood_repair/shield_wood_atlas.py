"""Regrade the verified ash basecolour for the existing shield's UV projection."""
import hashlib
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

source, textures, output = map(Path, sys.argv[1:])
receipt = json.loads((source / 'procedura_completion.json').read_text())
for name in ('final_painted.obj', 'final_painted.mtl', 'final_painted.scad'):
    assert hashlib.sha256((source / name).read_bytes()).hexdigest() == receipt['artifacts'][name], name

provenance = json.loads((source / 'texture_provenance.json').read_text())
for family, record in provenance.items():
    for channel, digest in record['channels'].items():
        path = textures / family / f'{channel}.png'
        assert hashlib.sha256(path.read_bytes()).hexdigest() == digest, path
        with Image.open(path) as image:
            assert image.size == (1024, 1024), path
            image.verify()

with Image.open(textures / 'ash_wood' / 'basecolor.png') as image:
    ash = np.asarray(image.convert('RGB'), dtype=np.float32)
size = ash.shape[1]
# Export rotates the painted mesh 180° about Z. Mirror the archived SCAD
# groove coordinates and project them into the shield's full-width atlas.
grooves = np.sort(-np.array([-252, -150, -49, 55, 166, 260], dtype=float))
x = ((np.arange(size) + 0.5) / size - 0.5) * 740
distance = np.abs(x[:, None] - grooves).min(axis=1)
board = np.searchsorted(grooves, x)
tones = np.array([0.86, 1.08, 0.93, 1.13, 0.89, 1.06, 0.92])[board]
seam = 1 - 0.49 * np.exp(-(distance / 3.2) ** 2)
shoulder = 1 + 0.14 * np.exp(-((distance - 4.0) / 1.5) ** 2)
grain = (ash[..., 0] / ash[..., 0].mean() - 1) * 1.55 + 1
variation = grain * tones * seam * shoulder
for name, tint in {
    'weathered_dark_ash': (132, 98, 65),
    'muted_oxide_red_pigment': (143, 82, 72),
}.items():
    rgb = variation[..., None] * tint
    Image.fromarray(np.uint8(np.clip(rgb, 0, 255) + 0.5)).save(output / f'{name}.png')
