#!/usr/bin/env python3
"""Check exact portable board data against its Godot counterpart (stdlib only)."""
import json
import math
import re
from collections import Counter
from pathlib import Path

root = Path(__file__).resolve().parents[2]
data = json.loads((root / "unreal/migration/board_30x30.json").read_text())
gd = (root / "scripts/board_30x30.gd").read_text()
assert (data["columns"], data["rows"], data["cell_count"]) == (30, 30, 900)
assert data["source_dimensions"] == [16, 11]
rows, old = data["terrain_rows"], data["source_terrain_rows"]
assert len(rows) == 30 and all(len(row) == 30 for row in rows)
assert len(old) == 11 and all(len(row) == 16 for row in old)
block = gd.split("const TERRAIN_ROWS := [", 1)[1].split("]", 1)[0]
assert re.findall(r'"([PFMIRB]+)"', block) == rows
old_block = gd.split("const SOURCE_TERRAIN := ", 1)[1].splitlines()[0]
assert json.loads(old_block) == old
seen = set()
for r, row in enumerate(rows):
    for q, terrain in enumerate(row):
        oq, orow = math.floor((q + .5) * 16 / 30), math.floor((r + .5) * 11 / 30)
        seen.add((oq, orow))
        assert terrain == old[orow][oq] and terrain in data["terrain_symbols"]
assert len(seen) == 176
starts = set()
gd_starts = gd.split("const STARTS := [", 1)[1].split("\n]", 1)[0]
gd_records = [json.loads(line.strip().rstrip(",")) for line in gd_starts.splitlines() if line.strip()]
assert len(data["starts"]) == len(gd_records) == 14
for s, g in zip(data["starts"], gd_records):
    q, r, oq, orow = (s[k] for k in ("q", "r", "source_q", "source_r"))
    assert g == {k: s[k] for k in ("label", "team", "power", "q", "r")}
    assert 0 <= q < 30 and 0 <= r < 30
    assert (q, r) == (math.floor((oq + .5) * 30 / 16), math.floor((orow + .5) * 30 / 11))
    assert rows[r][q] == old[orow][oq] and (q, r) not in starts
    starts.add((q, r))
print("BOARD_30X30_OK", len(rows) * 30, "source cells", len(seen), "starts", len(starts), dict(Counter("".join(rows))))
