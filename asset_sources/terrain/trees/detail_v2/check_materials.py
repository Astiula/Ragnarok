"""Verify retained bark texels plus the shared alpha-cutout atlas in the GLB."""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import struct
from PIL import Image

root = Path(__file__).resolve().parent

def read(path):
    with path.open("rb") as stream:
        stream.read(12)
        length, _ = struct.unpack("<II", stream.read(8))
        doc = json.loads(stream.read(length))
        stream.read(8)
        blob = stream.read()
    return doc, blob

def texture(doc, blob, slot):
    image = doc["images"][doc["textures"][slot["index"]]["source"]]
    view = doc["bufferViews"][image["bufferView"]]
    offset = view.get("byteOffset", 0)
    return Image.open(BytesIO(blob[offset:offset+view["byteLength"]]))

def bark_maps(doc, blob):
    material = next(m for m in doc["materials"] if m["name"] == "Spruce bark")
    pbr = material["pbrMetallicRoughness"]
    assert pbr["metallicFactor"] == 0
    return [texture(doc, blob, slot) for slot in
            (pbr["baseColorTexture"], material["normalTexture"], pbr["metallicRoughnessTexture"])]

original = bark_maps(*read(root / "accepted.glb"))
doc, blob = read(root / "trees.glb")
candidate = bark_maps(doc, blob)
for label, a, b in zip(("basecolor", "normal", "packed roughness"), original, candidate):
    assert a.size == b.size == (1024, 1024)
    if label == "packed roughness":
        a, b = a.convert("RGB").getchannel("G"), b.convert("RGB").getchannel("G")
    else:
        a, b = a.convert("RGB"), b.convert("RGB")
    assert a.tobytes() == b.tobytes(), label
    print(label, "identical decoded texels", sha256(a.tobytes()).hexdigest())

foliage = next(m for m in doc["materials"] if m["name"] == "Spruce needle sprays")
assert foliage["alphaMode"] == "MASK" and foliage["doubleSided"]
cutoff = foliage["alphaCutoff"]
assert 0.31 < cutoff < 0.33
atlas = texture(doc, blob, foliage["pbrMetallicRoughness"]["baseColorTexture"]).convert("RGBA")
assert atlas.size == (2048, 2048)
assert len(doc["images"]) == 4
for size in [2048, 1024, 512, 256, 128, 64]:
    mip = atlas.getchannel("A").resize((size, size), Image.Resampling.BOX)
    coverage = sum(mip.histogram()[round(255 * cutoff):]) / (size * size)
    assert 0.10 < coverage < 0.50
    print("alpha coverage", size, round(coverage, 3))
