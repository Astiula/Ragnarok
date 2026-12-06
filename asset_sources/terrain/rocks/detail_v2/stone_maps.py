"""Add original tileable shale detail to the verified stone material."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

source, output = map(Path, sys.argv[1:])
size = 2048
seed = 601713
rng = np.random.default_rng(seed)
axis = np.arange(size, dtype=np.float32) / size
u, v = axis[None, :], axis[:, None]

def noise(columns, rows):
    coarse = rng.random((rows, columns), dtype=np.float32)
    padded = np.pad(coarse, 2, mode="wrap")
    image = Image.fromarray(padded)
    return np.asarray(image.resize(
        (size, size), Image.Resampling.BICUBIC,
        box=(2, 2, columns + 2, rows + 2)
    )) - 0.5

def original(name, mode):
    image = Image.open(source / f"{name}.png").convert(mode)
    return np.asarray(image.resize((size, size), Image.Resampling.BICUBIC), dtype=np.float32)

def save(name, values):
    Image.fromarray(np.uint8(np.clip(values, 0, 255))).save(output / f"{name}.png")

warp = noise(7, 9)
veins = noise(12, 72)
grain = noise(260, 320)
phase = 15 * v + 2 * u + 0.92 * warp + 0.5 * noise(8, 24)
grooves = np.exp(-18 * np.sin(np.pi * phase) ** 2)
patch = np.clip(0.65 + warp, 0, 1)
height = 2.4 * veins + 1.4 * grain - 2.7 * grooves * patch
base = original("basecolor", "RGB")
tone = 25 * warp + 15 * veins + 12 * grain - 29 * grooves * patch
save("basecolor", base + tone[..., None] + warp[..., None] * [12, 4, -7])
save("roughness", original("roughness", "L") + 28 * warp + 14 * grain + 10 * grooves)

normal = original("normal", "RGB") / 127.5 - 1
normal[..., 0] *= 0.55
normal[..., 1] *= 0.55
normal[..., 0] -= (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.24
normal[..., 1] += (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.24
normal /= np.linalg.norm(normal, axis=2, keepdims=True)
save("normal", (normal + 1) * 127.5)
(output / "provenance.json").write_text(json.dumps({
    "source": str(source), "original": json.loads((source / "provenance.json").read_text()),
    "method": "Original Viking Gods material derivative with periodic warped bedding, mineral grain and coherent height slopes",
    "seed": seed, "resolution": [size, size], "directional_lighting": False,
    "channels": {"basecolor": "sRGB", "roughness": "linear", "normal": "linear OpenGL +Y"}
}, indent=2) + "\n")
