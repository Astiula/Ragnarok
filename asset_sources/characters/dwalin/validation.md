# Dwalin validation

## Sealed input

Procedura run `dwalin_rebuild_nkktfvny` was verified read-only against its published seal and all 660 artifacts. The current pack matches the receipt. The run closed as `done_with_limitations` with 20 of 20 parts and passing refinement, paint and motion export. The archive includes the original bytes for the receipt, selected source artifacts and the eight saved final views. The full sealed tree remains at `/home/kondar/Procedura/outputs/mcp/dwalin_rebuild_nkktfvny`.

The sealed URDF represents these eight spherical joints as fixed.

- `torso_to_neck`
- `neck_to_head`
- `torso_to_left_upper_arm`
- `left_forearm_to_left_hand`
- `torso_to_left_thigh`
- `torso_to_right_upper_arm`
- `right_forearm_to_right_hand`
- `torso_to_right_thigh`

Isaac Sim validation was **NOT RUN** because Isaac Sim was unavailable. The game deliverable uses a Blender skeletal rig with independently tested Godot attachment and animation playback.

## Blender

The editable Blender 5.3.0 source retains the accepted project's 24-bone humanoid names and hierarchy and fits new rest positions to Dwalin's dwarf proportions. `RigCalibration` exercises the fitted skeleton with shoulder excursions adapted to Dwalin. Fitted `idle`, `walk` and `attack` actions supply the existing cinematic entry points. Blender GLB reimport compared the original and exported skin at five frames, with up to 0.369 m of movement and a maximum position difference of 0.0000006 m on sampled near geometry.

Near through far triangle counts are 38,802, 19,500, 5,850, 1,444 and 461. The GLB shares a fitted skeleton and materials across all five meshes. Model height is 1.480 m, with grounded soles and forward facing −Z in Godot. Simplified selection uses one capsule.

The 17 sealed material identities use original project 1024 px wool, leather, bronze, skin and hair inputs recorded with content hashes and provenance in `materials.json`. Base colors are tinted to the sealed palette using detail from the corresponding original PBR maps. Roughness is linear and normals use OpenGL +Y. The source packs textures and the GLB embeds them. The accepted wool inputs matched their existing rig checksums. No resolution upgrade was performed.

Work on a copy of the archived OBJ and MTL. Run `prepare_maps.py` with the candidate directory and original workspace texture root in the project texture environment. Open the accepted humanoid Blender file with pinned Blender and run `build_dwalin.py` with the same two arguments after `--`. Save a copy of the resulting blend as the near working file, open it and run `build_lods.py` with the candidate directory after `--`. The final blend and GLB include all tiers. Run `verify_blender.py` from the final blend with the candidate directory after `--`.

## Release acceptance

The worker has no physical GPU. Profile the exact published GLB in a representative populated Compatibility-renderer battle plus close view on Radeon, NVIDIA and Intel hardware. Record settled 1280 × 720 and 1920 × 1080 render-target and scene subviewport dimensions, frame timing, memory and visible LODs. Keep Windows export and the 14,000,000,000-byte installed-size hard gate pending final release.

The prerequisite rocks review and checksum records matched the saved candidate, baseline and expanded script. The unchanged four Radeon runs contain fourteen 1152 × 720 captures per 720-class mode and fourteen 1564 × 978 captures per 1080-class mode. Larger-size uncapped strategic p95 was 2.053–2.140 ms for the baseline and 3.506–3.826 ms for the candidate. Capped candidate battle p95 was 17.097–17.410 ms. Exact-resolution and full-game release tests remain pending under the existing rocks receipt.

## Godot 4.5.1

The existing character factory loaded the same pack scene for Dwalin and Dvalin. The default pack resolved from a missing pack, and temporarily removing the scene restored the procedural prototype. The imported meshes share one fitted skeleton. Runtime checked normalized weights for every tier, bind indices, 1024 px PBR textures, animation entry points, the animated hand attachment, all four socket mappings and a selection ray hitting the capsule. The isolated game startup exited successfully with an ObjectDB exit warning. The editor TCP listener was unavailable in the sandbox during headless import. The asset import completed and both runtime and rendering tests passed.

Thirteen X11 GL Compatibility renders on Mesa 25.2.8 llvmpipe measured 1280 × 720. The renderer reported precisely 38,802, 19,500, 5,850, 1,444 and 461 visible triangles in the five tested distance ranges. The visual comparison covered the saved seal, front, back, side, top, FPP, calibration flex, attack, walk and progressively distant cameras. Downstream upper-arm weights and calibration excursions were adjusted after the first flex review exposed sleeve pinching. The revised flex views retain distinct elbows and cuffs. The scalloped rear hairline and sculpted shoulder folds remain visible in close-up. Far tiers retain the overall silhouette and major color regions. Software rendering supplied functional and visual evidence.
