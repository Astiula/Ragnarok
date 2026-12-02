# Mjolnir

Thor loads the rebuilt `mjolnir.glb` first and can fall back to `mjolnir_v5.glb`. The rebuilt model uses the grip center as its attachment origin. Godot imports its embedded PBR maps using Basis Universal compression and generates mesh LODs.

Editable source, previews and the Procedura receipt are in `asset_sources/weapons/mjolnir/rebuild/`. The Blender exporter in that directory takes the painted OBJ, the existing texture root and the target GLB as arguments after `--`.

Run the focused check with `godot --headless --path . --script res://tests/verify_mjolnir_rebuild.gd` after importing the project.
