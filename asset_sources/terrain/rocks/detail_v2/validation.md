# Rocks detail repair validation

Status: candidate prepared in isolation. Radeon Vega 6 acceptance pending. The accepted runtime, sealed Procedura source and receipts remain in place. The previous rejected candidate was used for comparison and its terrain test was adapted. No Procedura generation was required.

The baseline GLB and three original stone maps matched the terrain/rocks receipt. All 144 original Procedura artifact hashes and the completion hash verified. The accepted GLB is preserved here and serves as a Blender input and matched Godot baseline. The candidate bevels steep edges on the near and mid meshes, cleans triangulation slivers and protects the ground contact band. Far geometry is retained for collision. Existing deterministic placement variation is used, including yaw and scale. The original verified stone maps gained newly generated periodic layer, grain and normal detail. The three 2K map channels share one nonmetallic material across LODs and instances. The provenance and generator are included. Rig compatibility is inapplicable.

Pinned Blender 5.3.0 saved an editable packed scene. Blender reimport and the repository GLB validator passed. Reimport verified nondegenerate triangles, finite UVs, ground contact, bounds, map sizes and nonmetallic shading. The mesh remains approximately 2.8 by 2.1 by 1.4 metres.

Godot 4.5.1 isolated headless import and startup passed. The sandbox blocked the editor TCP listener and startup emitted an ObjectDB exit warning. Neither prevented import or startup. The Godot test checked hill and glacier placement, 24 battle rocks, collider point equality, raycasts, compression and mipmaps, and the 12/24 metre LOD settings. The missing-model fallback passed with the isolated import remap removed along with the GLB source. The earlier fallback attempt had left the remap active and still loaded the imported asset.

Matched 960 by 640 X11 OpenGL Compatibility renders passed with actual render-distance selection at 10, 16 and 27 metres. Front, side, top, isometric, FPP, strategic and far comparisons are in ../previews/rocks_detail_v2. The revised edges avoid the earlier displacement spikes in those views. Some changes in bedding direction remain visible at projection seams on the broad planes.

| Metric | Accepted | Candidate |
|---|---:|---:|
| Near triangles | 676 | 1,757 |
| Mid triangles | 404 | 906 |
| Far triangles | 182 | 182 |
| FPP wall ms/frame | 70.94 | 77.57 |
| FPP draw calls | 106 | 106 |
| Strategic wall ms/frame | 59.25 | 63.13 |
| Strategic draw calls | 50 | 50 |
| Far wall ms/frame | 50.93 | 48.57 |
| Far draw calls | 50 | 50 |

Diagnostic timing used a 30-frame mean on Mesa llvmpipe 25.2.8, LLVM 20.1.2, Ryzen 5 4500U, OpenGL API 4.5. Godot requested VSync off and uncapped FPS. The Xvfb driver did not expose a VSync switch. The prior host benchmark measured different GLB bytes. The accompanying host script checks the exact baseline, candidate and script and records hashes with matched 720p and 1080p tests, capped and uncapped. It requires the real Radeon desktop session.

Windows export and the 14,000,000,000-byte installed release gate are pending final release integration.
