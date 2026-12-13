"""Check the derived GLB against the exact published runtime baseline."""
import collections
import hashlib
import json
import struct
import sys
from pathlib import Path


def read_glb(path):
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size]), raw[28 + size:]


def images(document, buffer):
    result = {}
    for image in document["images"]:
        view = document["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        data = buffer[start:start + view["byteLength"]]
        result[image["name"]] = hashlib.sha256(data).hexdigest()
    return result


before, before_bin = read_glb(Path(sys.argv[1]))
after, after_bin = read_glb(Path(sys.argv[2]))
assert len(before["skins"]) == len(after["skins"]) == 1
assert before["skins"][0]["joints"] == after["skins"][0]["joints"]
assert images(before, before_bin) == images(after, after_bin)
for key in ("materials", "textures", "samplers"):
    assert before[key] == after[key], key
assert len(before["meshes"]) == len(after["meshes"]) == 5
assert [m["name"] for m in before["meshes"]] == [m["name"] for m in after["meshes"]]
assert len(before["animations"]) == len(after["animations"]) == 4


def channels(document, clip):
    return collections.Counter(
        (document["nodes"][channel["target"]["node"]]["name"], channel["target"]["path"])
        for channel in clip["channels"]
    )


for a, b in zip(before["animations"], after["animations"]):
    assert a["name"] == b["name"], (a["name"], b["name"])
    assert channels(before, a) == channels(after, b), a["name"]
print(f"GLB_FIDELITY embedded_images={len(after['images'])} identical_image_bytes=1 materials={len(after['materials'])} clips=4 meshes=5")
