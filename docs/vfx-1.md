# Ragnarok VFX 1.0 — implementation slice

Base: 011f5d7 (10 GB production configuration). Visual-only presets: 42. Not a release or completed Procedura job.

- Current wired calls: glacier snow, forest wind, river mist; combat sparks/terrain dust, Thor lightning accent, wounds only on BP; intro snow/embers, aurora-like particles, life energy and curse fog. Existing animation helper preserved.
- Other presets exposed via FX.event(world, kind, pos, view) or FX.spawn; only use when an actual game event is confirmed. R2 mechanics, dynamic changes to map, 2D board marks, per-deity skill triggers and persistent hazard lifecycle not integrated on this branch.
- Four quality levels plus off, stored in user://ragnarok_vfx.cfg. New scenes use the choice; active emitters are not reconfigured live. CPU fallback on Compatibility/headless, GPU conversion on Forward+/Mobile. Soft generated texture; no external art. Per-parent emitter and particle caps; strategic density 35% multiplier. High/ultra short spell bursts have at most two non-shadowing fading lights per parent; chip presets use simple solid meshes. deity_aura exposes 13 deity/creature visual mappings for authoritative event callers. No volumetric fog, real lightning mesh, weapon ribbon, true aurora sky shader or collision simulation yet. Current effects are prototypes for later art passes.
- Budget: 200 MB VFX within 250 MB effects/UI; 10 GB hard limit unchanged. No queue receipts altered, no extra jobs: existing effects jobs still require final art, integration and testing.

## Validation (required on isolated project)
Run Godot 4.5.1 headless import and `godot --headless --path <isolated-project> --script res://tests/visual/vfx_smoke.gd`. Check scene startup, intro skip, battle skip and settings reload; inspect screenshots in Compatibility and Forward+ where available, FPP/TPP/strategic, and profile frame time and particle count. Smoke test checks preset construction, off/unknown, density and limits; it does not prove rendered quality or GPU behavior. No local Godot available in authoring environment. Production main stays unchanged until safe job boundary and review/merge.

API reference: https://docs.godotengine.org/en/4.5/classes/class_cpuparticles3d.html ; https://docs.godotengine.org/en/4.5/classes/class_gpuparticles3d.html
