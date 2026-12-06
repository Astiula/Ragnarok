# Einheriar validation

## Procedura source

The fresh text-only run `einheriar_rebuild_wo2mxs6k` closed as
`done_with_limitations` with 21 of 21 parts and passing refinement, paint and
motion export. The official finish verifier checked 613 artifacts and confirmed
that the pack matched the receipt
(`c22e7c6af5267e18be7e59afc7b8c50f45f03639f6b2a3ec73d3e901af998432`).
The archived source files and previews match the original bytes. The entire
seal remains at
`/home/kondar/Procedura/outputs/mcp/einheriar_rebuild_wo2mxs6k`.
The earlier aborted run was preserved.

Isaac Sim was **NOT RUN** because it was unavailable. The URDF export converted
nine spherical joints to fixed and used default effort for six passive joints.
Gameplay uses the separate fitted Blender skeletal rig.

## Blender and materials

The build uses the accepted
`asset_sources/animations/humanoid_rig/humanoid_rig.blend`, fitting the verified
24-bone hierarchy to the sealed model. The accepted reference runtime rig GLB
matched SHA-256
`2665818d6ea6294cc5f2b82253a7e3565e97046a3467ff24eb5770a1a08ccac3`.
GLB reimport checked all bone names, parent relationships, fitted bind
positions, indexed near geometry, finite UVs, normalized weights and 14
material identities. Five sampled calibration poses reached 0.5271 m of
deformation with a maximum vertex-position round-trip difference of 0.0000022 m.
Gameplay includes fitted idle, walk and attack actions.

The model is 1.798875 m tall with soles at Y=0 and faces Godot −Z. Near through
far triangle counts are 38,806, 19,500, 5,848, 1,437 and 284. The far tier uses
skinned closed hulls sampled from the preceding tier to preserve the silhouette
at 20 m and beyond. The five tiers share one fitted skeleton. A grounded capsule
serves as the selection collider.

Reused project 1024 px PBR inputs and hashes are recorded in `materials.json`.
Base colors use the sealed palette with detail from the corresponding original
maps. Roughness is linear and normals use OpenGL +Y. The editable blend packs
its maps, and the GLB embeds them. The real render archive shows the major
wool, leather, bronze, iron and hair regions, with sculpted folds and stylized
facial planes visible in close views.

To rebuild from source, copy the archived painted OBJ and MTL to a working
directory with a `maps` subdirectory. Run `prepare_maps.py` with the working
directory and existing workspace texture root in the project texture
environment. Open the accepted humanoid blend with pinned Blender and run
`build_einheriar.py` with the same two paths after `--`. Open the resulting
blend and run `build_lods.py` with the working directory after `--`. Keep
`far_mesh.py` beside the working input. Run `verify_blender.py` against the
finished blend with the working directory after `--`.

## Release acceptance

Physical-GPU acceptance is pending. Reproduce the final GLB in a representative
Compatibility-rendered populated battle and the close camera on Radeon, NVIDIA
and Intel hardware. Record actual 1280 × 720 and 1920 × 1080 render targets,
visible LOD, frame-time percentiles and memory after warm-up in capped and
uncapped modes. Windows export and the 14,000,000,000-byte installed-size hard
gate remain pending final release.

The prerequisite verified rocks evidence contains 1152 × 720 and 1564 × 978
captures across the four saved Radeon modes. Their exact-resolution release
tests remain pending under the existing rocks receipt.

## Godot 4.5.1

The asset pack resolved the Einheriar scene for both Einheriar and Wojownicy,
including fallback to the default pack. Temporarily moving the scene restored
the procedural prototype. Headless checks passed for the capsule selection ray,
bone hierarchy, skin normalization and bind indices in every tier, 1024 px
texture references, four attachment sockets, animated hand follow, and the
existing idle, walk and attack entry points. Project startup returned success
with an ObjectDB exit warning. The sandbox blocked the editor's TCP listener
during the otherwise successful import.

The approved Xvfb X11 test rendered 13 views in Godot Compatibility with
OpenGL 4.5 on Mesa 25.2.8 llvmpipe (LLVM 20.1.2, 256 bits).
The actual render target was 1280 × 720 in all 13 captures. The render test
counted the five expected triangle totals in their respective distance ranges.
The reviewed views covered the front, back, side, top, FPP, calibration flex,
attack, walk and distance tiers. The corrected far tier retains the major
silhouette and colors and simplifies armor detail. The renderer reported
21–70 draw calls across the views. The test
requested VSync off and no FPS cap. The driver reported it could not change
VSync. This test provides functional and visual evidence on software rendering.

Tested GLB SHA-256
`6d3dcfba237ffd25cccb9d7b32765cbdd6e7fa36a8e61ed1c0ab05d3fab8f667`.
