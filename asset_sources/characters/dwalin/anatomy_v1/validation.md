# Dwalin anatomy repair

The profile showed a cylindrical neck with a horizontal shelf beneath the skull. The editable repair flares the neck into the collar and shoulders, hollows the throat beneath the jaw and slopes the shelf into the nape. The skull, face, hair, beard and its fittings move together by 6.5 mm without scaling. The pose, stance, soles and dwarf silhouette are retained. The near mesh retains its faces and weights. Continuous cylindrical projection replaces the cap projection on 56 affected neck faces.

| Landmark or measure | Original | Revised |
| --- | ---: | ---: |
| Crown above floor | 1,480.0 mm | 1,473.5 mm |
| Rear collar above floor | 1,197.0 mm | 1,198.0 mm |
| Rear collar to outer nape landmark | 40.0 mm | 28.1 mm |
| Depth between old nape shelf landmarks | 26.8 mm | 1.0 mm |
| Rise between old nape shelf landmarks | 0.0 mm | 9.0 mm |

The near skin has identical normalized per-vertex weights. Neck and Head were refit, and the other 22 bone rest positions, hierarchy and IDs were verified. The Blender neck-band check found zero intersections between nonadjacent skin faces at five frames of RigCalibration. Blender GLB reimport reproduced sampled deformation within 0.6 μm. Godot checked the four bone socket mappings and followed both the animated head and right-hand sockets. Playback exercised idle, walk and attack through the existing game entry points. RigCalibration produced 12.0° of local head turn and 6.9° of local neck flex.

Sixteen matched 1280 × 720 Godot render pairs cover front, profile, three-quarter, back, top, FPP, close neck profile, idle, walk, attack, two calibration views and four distance tiers. The profile now tapers under the skull and broadens at the collar. The reviewed poses showed no open neck join or new visible beard or shoulder clipping. Some angular lighting at the jaw and the original hairline and sleeve faceting remain visible in close views. All five distance ranges drew the intended mesh. Triangle counts were 38,802, 19,500, 5,850, 1,446 and 461 against budgets of 40,000, 20,000, 6,000, 1,500 and 500. The selection capsule, selection ray, aliases and default pack fallback passed in the isolated runtime.

Godot 4.5.1 ran isolated headless import and startup, then X11 visual tests using GL Compatibility on Mesa 25.2.8 llvmpipe. The editor TCP listener was unavailable in the sandbox. Headless startup exited successfully with the existing ObjectDB exit warning. X11 reported unavailable input-method and VSync controls. GPU timings were outside this asset check.

The published Blender source matched the original Dwalin production commit. The published baseline GLB matched its production receipt. Procedura’s verifier confirmed the existing 20-part seal and all 660 artifacts. The archived completion receipt matched the original byte for byte. The 17 material identities and all 27 embedded 1024 px image payloads match the baseline export. Texture provenance is in the parent directory's materials.json. Isaac Sim was NOT RUN in the original run.

To rebuild, open the parent directory's original dwalin.blend with pinned Blender 5.3.0 and run repair_anatomy.py with a fresh output directory after --. The script calls the parent directory's existing build_lods.py. Use verify_anatomy.py with the original blend path after -- on the revised blend, then run the parent directory's verify_blender.py with the candidate directory after --. The recorded render checks use the existing Dwalin Godot test with the archived patch applied in an isolated project.

The saved rocks host inputs and isolated comparison hashes verified. The already published rocks candidate and archived baseline matched the checked evidence. All four saved Radeon Renoir modes reported zero geometry and visual errors and completed the measured repetitions. Actual captures were 1152 × 720 for both requested 1280 × 720 modes and 1564 × 978 for both requested 1920 × 1080 modes. At the larger captured size, uncapped strategic p95 was 2.053–2.140 ms for the baseline and 3.506–3.826 ms for the candidate. Capped candidate battle p95 was 17.097–17.410 ms. These are scene-specific wall-clock observations. Rocks exact-resolution and full-game release checks remain pending.

Dwalin physical GPU acceptance is pending final release. Profile the exact baseline and candidate in representative close and populated battle views on supported AMD, NVIDIA and Intel adapters. Record actual settled viewport and battle render-target sizes at 1280 × 720 and 1920 × 1080, driver, renderer, capped and uncapped frame timing, draw calls, LODs and memory. Windows export and the 14,000,000,000-byte installed-size gate remain pending final release.
