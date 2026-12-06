# Third-party shader sources — intro

Verified 2026-12-06 against the code license declarations on the linked pages.

* mujtaba-io, [3D fire shader](https://godotshaders.com/shader/3d-fire-shader/), 2024, MIT. Adapted in `scripts/shaders/intro_fire_mit.gdshader`. See [MIT notice](licenses/intro-shaders-MIT.txt). Preserve that notice in distributed copies/releases containing the shader.
* Loop_Box, [3D Lightning shader](https://godotshaders.com/shader/3d-lightning-shader/), 2026, CC0 1.0. Its upstream is FencerDevLog, [Lightning](https://godotshaders.com/shader/lightning/), 2023, also CC0. Adapted in `scripts/shaders/intro_lightning_cc0.gdshader`. CC0 legal text: https://creativecommons.org/publicdomain/zero/1.0/legalcode.
* Site terms: https://godotshaders.com/license/. Only code is licensed; no screenshots, video, preview images or models were imported.

Fire adaptation retains value-noise FBM, upward UV scrolling, intensity envelope and warm power-law palette, adding a shared blue-white palette, bounded alpha, authored timing and fixed octave ceiling. Lightning retains gradient FBM and inverse-distance glow with bounded denominators, endpoint taper, explicit time and additive blending. No external texture required. These are layered GPU-rendered transparent quads, not simulated volumetric fire or fluid dynamics. The old genesis shader remains for diffuse mist/steam. Existing GPU crystal/ember particles remain, no CPU particles. Applies to first 20 s and existing lightning nodes in birth and Loki scenes. Remaining fire/terrain assets and captions unchanged. No production main changes.

Runtime Godot/physical GPU validation pending; code integration and shader source checks do not certify rendered quality. Import assets before running preview. Release packaging must preserve MIT notice.
