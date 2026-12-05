"""Fit the verified Procedura relief to the accepted hammer's flat steel waist."""
import sys
from pathlib import Path

baseline, candidate, output = map(Path, sys.argv[1:])
gold = {"polished_edge_gold", "warm_gold_inlay"}
vertices = []
faces = []
material = ""
for line in candidate.read_text().splitlines():
    fields = line.split()
    if not fields:
        continue
    if fields[0] == "v":
        vertices.append(tuple(map(float, fields[1:])))
    elif fields[0] == "usemtl":
        material = fields[1]
    elif fields[0] == "f" and material == "front_relief":
        indices = [int(field.split("/")[0]) for field in fields[1:]]
        faces.append(indices)

lines = []
material = ""
count = 0
for line in baseline.read_text().splitlines():
    fields = line.split()
    if fields and fields[0] == "usemtl":
        material = fields[1]
    if fields and fields[0] == "f" and material in gold:
        continue
    if fields and fields[0] == "v":
        count += 1
    lines.append(line)

mapping = {}
for index in sorted({index for face in faces for index in face}):
    x, y, z = vertices[index - 1]
    # The waist is flat for |x| <= 32 mm and |z| <= 31 mm.
    # Fit the 146 mm backing to 60 mm, retaining 48 mm of emblem height.
    # Match the sealed model's -47 mm steel plane to the original -37 mm plane.
    mapping[index] = count + len(mapping) + 1
    lines.append(f"v {x * (0.61765 / 0.61556) * (60 / 146):.8f} "
                 f"{(-37 + (y + 0.27294) / (0.61556 / 106)) * (0.61765 / 106):.8f} "
                 f"{0.68530 + (z - 0.72706) * (0.61765 / 0.61556) * (48 / 56):.8f}")
for material in sorted(gold):
    lines += [f"g {material}", f"usemtl {material}"]
    for face in faces:
        is_emblem = max(abs(vertices[index - 1][0]) for index in face) < 0.14
        if is_emblem == (material == "polished_edge_gold"):
            lines.append("f " + " ".join(str(mapping[index]) for index in face))
output.write_text("\n".join(lines) + "\n")
