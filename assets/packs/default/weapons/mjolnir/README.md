# Mjolnir

Thor loads `mjolnir.glb` first and can fall back to `mjolnir_v5.glb`. The repaired model uses the grip center as its attachment origin. Godot imports its embedded 1024 × 1024 PBR maps using Basis Universal compression and generates mesh LODs.

The close mesh has 6,846 triangles, with 3,664 in its first imported LOD and 2,698 in its coarsest imported LOD. At 16 m, the game switches to `mjolnir_distant.glb` with 1,490 triangles. It uses the same material resources as the close mesh.

The editable repair source, receipt copy and export notes are in `asset_sources/weapons/mjolnir/repair_gold_steel/`. The prior rebuild source remains in `asset_sources/weapons/mjolnir/rebuild/`.

Run the focused check with `godot --headless --path . --script res://tests/verify_mjolnir_rebuild.gd` after importing the project.
