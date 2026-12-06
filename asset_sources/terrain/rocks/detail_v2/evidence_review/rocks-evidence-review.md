# Rocks detail evidence review

Candidate 7aeb8845a17beda812dab17121671660c69116de44729a395bf1c34d8c3b7600 and baseline e13eed0a89e88c0d8c886784b12df24b3bfaf8f8ea279f7461077e2e9fa61af6 match the saved records, isolated project and live baseline. The final expanded script matches both checksum records and the isolated copy. The original terrain/rocks completion seal, all 144 artifact hashes and three reused stone texture hashes verified. The repository GLB validator passed.

The four saved Radeon Renoir/radeonsi runs completed with zero Godot geometry and visual errors, matching cap settings (0 or 60 FPS) and disabled VSync. Three 120-frame samples follow a 60-frame warm-up for each baseline and candidate FPP, strategic, far and populated glacier battle scene. Draw calls match at 106, 50, 50 and 512 respectively. Reported texture memory matches within each mode and scene. Both models are resident in one process, so those counters do not isolate each model's memory cost.

The 14 matched views per mode show more pronounced layering and grain with the same grounded footprint and recognizable silhouette. Bedding direction still changes visibly at projection seams across broad faces, particularly in the front and top views. Near, mid and far LOD geometry totals 1,757, 906 and 182 triangles. Three shared 2K PBR maps derive from the original stone set.

The benchmark prints the window size before awaiting rendered frames. Its screenshots are direct saves of the root viewport texture, with no resizing step. Every capture in the 1280 × 720 modes is 1152 × 720. Every capture in the 1920 × 1080 modes is 1564 × 978. The isolated project uses canvas-items stretch and a 1440 × 900 base viewport. The evidence does not establish both requested effective render sizes or record actual battle subviewport size. At the larger captured size, uncapped strategic p95 was 2.053–2.140 ms for the baseline and 3.506–3.826 ms for the candidate. Capped candidate battle p95 was 17.097–17.410 ms. These are scene-specific wall-clock observations.

Hardware acceptance is blocked on effective resolution evidence. Keep the candidate and original saved runs. A corrected host measurement would need to record and verify settled root render target and battle subviewport sizes while retaining matched candidate and baseline bytes. Windows export and the 14 GB gate remain pending final release.

Fresh isolated Godot 4.5.1 headless import exited successfully and the runtime geometry script returned GODOT_GEOMETRY errors=0. The sandbox blocked the editor TCP listener.
