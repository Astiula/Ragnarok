# Character anatomy — required geometry standard v1

User-approved correction: the Valkyrie's head must sit naturally on the torso;
the exposed neck must not read as a straight peg. The illustrated correction
is a design reference, not a measured mesh or a validated model.

## Shape and geometry
- Examine actual near mesh in neutral front, profile and three-quarter views.
  Measure neck base, jaw/nape, head height and shoulder landmarks in metric space.
  On the Valkyrie, start with a modest 10–20% reduction of exposed neck height
  (not total character height), lowering head and all attached parts together.
  Adjust the amount after viewing matched renders; no fixed offset across models.
- Preserve skull scale, identity, facial features, feet, body stance and intended
  proportions. Shape the jaw/throat transition with a soft concave contour,
  continuous nape and gently widened neck base at clavicles/trapezius.
  Remove cylindrical straight-wall silhouette and visible intersection seams.
  Correct actual vertices/topology, normals and UVs, not just scene transforms.
  Maintain a closed exterior where practical, no new gaps or degenerate faces.
- Dwalin retains his short, sturdy dwarf proportions; Einherjar and the Valkyrie
  retain their different physiques. Future gods and humanoids follow the same
  principle, not identical proportions. For animals/giants/serpents or other
  nonhuman species use their intended anatomy, no artificial human neck.
- Odin: existing sealed run odin_rebuild_bzad3afm (20/20 parts, 621 artifacts
  per local log, must reverify). Preserve seal, repair derived geometry only.
  Form a recognizable tapered three-strand silver beard with overlapping
  locks and bronze tie, retain original accepted helmet and readable eyepatch.
  Do not simply paint a braid over a smooth cone. Check beard motion and armor
  clearance. A supported specific repair is preferred to full regeneration.

## Rig and integration
- Use accepted rig and material assets where compatible. Refit Neck/Head rest
  transforms and affected skin weights consistently, preserve bone identifiers,
  animation clips, bind matrices, four attachment sockets, collider and floor.
  Verify neutral, head turn/flex, idle, walk and attack with no new clipping,
  cracks or skin distortion. Rebuild all LODs from corrected geometry, retain
  original budgets and distance behavior. Do not alter unrelated game logic.
- Retain original source seals and historical validation. Existing repair jobs
  write new evidence under asset_sources/<category>/<id>/anatomy_v1/ and preserve
  old assets in Git history. Do not overwrite any original sealed artifact.
  Work in a separate candidate directory until checks pass. Never use image
  generation as a replacement for actual mesh or actual engine render.
- Record actual matched before/after front, side and three-quarter PNG views,
  close/FPP and distance LOD views, rig motion tests and isolated Godot checks.
  Include metric changes, original and revised hashes, actual limitations,
  source rebuild steps and new editable geometry. For new assets, review actual
  candidate before publication and document any correction or justified no-change.
  review.json includes status, visual_review, rig_check, godot_check (all passed
  only after actual checks), runtime_glb, geometry_sha256, evidence list and for
  repairs baseline_sha256. Evidence paths are repo-relative PNGs in anatomy_v1.
  For repairs at least six matched views and changed runtime GLB are mandatory.
- The manager verifies evidence presence and byte hashes; that is not automatic
  anatomical/visual acceptance. The worker must actually inspect renders.
  Keep final physical GPU/Windows export gates and 12/14 GB budget unchanged.
  No new texture resolution requirement. No bypass of hooks, approvals or locks.

## Queue
Canonical jobs.txt remains 83 entries. Three separately tracked corrections
repairs/anatomy_dwalin, repairs/anatomy_einheriar, repairs/anatomy_walkirie are
inserted immediately before Odin by the manager. The 23 historical receipts
remain valid as historical production receipts; anatomy correction is separate.
New humanoid/creature jobs must pass this standard before their normal handoff.
Do not open two workers or continue an incomplete non-final run. Existing
sealed completed candidate may be verified and used as a source on a copy.
