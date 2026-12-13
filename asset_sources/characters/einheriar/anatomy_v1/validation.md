# Einheriar anatomy repair

The Ragnarok project owner issued explicit visual acceptance on 2026-12-13 for the previously tested refined candidate from `/home/kondar/Viking-Production/rebuild/tmp/job.oQv5PTaZ`. The worker’s original visual review failed because a seam remained at the nape-to-skull junction. The owner accepted this visible seam as an exception for the GLB with SHA-256 `baddc9a050b7158d4713276fd78ce07d65c1bf0e7e1bf52888f004d658ea9532`. See `seam.png` for the matched profile.

## Provenance and measurements

- Original runtime SHA-256 `6d3dcfba237ffd25cccb9d7b32765cbdd6e7fa36a8e61ed1c0ab05d3fab8f667`. Original editable Blender source SHA-256 `a6ec07a097a764c087ab40a74efb71dab70cc9a10cf4a7da6a0d784af659f63b`.
- Repaired editable Blender source SHA-256 `ae381f070135d1f47b5826ade70e0fae7769864e9ea4600f3b03d47132598bcd`. The refined GLB matched both the historical SHA-256 in the production log and the isolated Godot project copy.
- The archived source checksum list and the official Procedura completion seal verified. The historical source has 613 verified artifacts and status `done_with_limitations`. Isaac Sim was **NOT RUN**. Original URDF limitations remain recorded in the historical validation report one directory up.
- The editable source check confirmed unchanged face topology and edge incidence, valid face areas, finite normals and UVs, identical skin weights, and matching packed texture hashes. The measured crown height was reduced from 1798.88 to 1793.88 mm. The lateral neck landmark moved from 69.00 to 77.62 mm off center. The sampled nape moved down 4.60 mm. The measured shoulder landmark stayed fixed. The checker printed zero assertion errors before Blender stalled during audio shutdown. See `logs/source-verification.log`.
- The archived `einheriar.blend` contains the corrected rig and mesh. The original build used Blender 5.3.0 with the historical `../einheriar.blend` as input, `repair_anatomy.py` with an isolated output directory and `../build_lods.py` as arguments, and the archived `far_mesh.py`. Use the historical `../verify_blender.py` for GLB reimport verification. The archived Godot script is the exact isolated test used for the rendered evidence.

## Verified checks

- Saved GLB validation reported 5 meshes, 26 images, 1 skin and 4 animations. Blender reimport verified 24 bones and sampled animated deformation with zero assertion errors.
- Godot 4.5.1 completed isolated import and the runtime checks for bind/weight integrity, metric bounds, selection collision, attachments, asset aliases, animation and LODs. The editor reported an unavailable TCP listener.
- The native Godot X11 Compatibility run on Mesa 25.2.8 llvmpipe rendered 17 matched 1280 × 720 baseline/candidate view pairs with zero automated assertion errors. The five LODs rendered 38806, 19500, 5848, 1437, 286 triangles respectively. The software renderer reported unavailable VSync switching.

## Final release checks

Physical-GPU performance, exact release resolutions, Windows export and the 14 GB Windows gate remain pending final release. Profile representative close and populated battle views on supported physical AMD, NVIDIA and Intel adapters and verify actual 1280 × 720 and 1920 × 1080 viewport and render-target sizes.
