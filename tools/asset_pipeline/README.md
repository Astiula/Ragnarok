# Viking Gods asset pipeline

Procedura is an offline authoring tool, not a game runtime dependency.
Upstream: https://github.com/SpatiaOS/Procedura (MIT).
Follow upstream docs/mcp.md for a Linux/WSL Codex setup. Supply the existing approved PNG reference, request full geometry and paint pipeline, inspect completion.json and previews. Start with Odin's helmet, shield and spear separately, then armor and body. OBJ is normalized: restore consistent scale and part alignment in Blender; export GLB with UVs, PBR materials and (for characters) separately authored humanoid rig and animations. Save the Godot scene wrapper to assets/packs/default/characters/odin.tscn. Existing procedural fallback remains available. Do not copy upstream code without its MIT notice.

## Texture candidates (CC0 asset libraries)
- https://polyhaven.com/a/metal_plate — steel
- https://polyhaven.com/a/weathered_brown_planks — shield wood
- https://polyhaven.com/a/leather_red_02 — leather (recolor as needed)
- https://polyhaven.com/a/fabric_pattern_07 — cloth
- https://polyhaven.com/a/forest_ground_01 — forest
- https://polyhaven.com/a/rocky_terrain_02 — stone
- https://polyhaven.com/a/snow_02 — snow
- https://ambientcg.com/ — additional leather, metal, ice and ground
License references: https://polyhaven.com/license and https://docs.ambientcg.com/license/
Verify each asset page before downloading; record source, resolution and license. Use 2K initially, 4K selectively for closeups. Use OpenGL normal maps in Godot. These are candidates, not downloaded assets.

## Acceptance
Inspect mesh, UVs, scale, material assignment, collision proxies, animation clips and frame rate in Godot. Keep physics and effects native to Godot. Current GL Compatibility renderer limits volumetric effects; evaluate Forward+ separately before switching. No Isaac Sim required for runtime.

Status: workflow specification only; external Procedura execution and texture acquisition pending.
