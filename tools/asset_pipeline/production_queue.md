# Production queue

Mjolnir: GLB committed; Thor integration committed; Godot visual test pending.

Run sequentially in the configured local Procedura checkout. Use reference images when available, preserve sources and license provenance, export GLB with embedded PBR, verify Blender round trip, then import in Godot and commit each asset separately.

1. Gungnir spear — Odin, grip pivot, steel blade, ash shaft, bronze ornament.
2. Viking round shield — wood, iron boss, leather grip.
3. Sword, axe, bow and arrows.
4. D6 dice — opposite faces sum seven, readable recessed pips, collision proxy.
5. Board counters — faction variants, readable labels.
6. Helmets and armor.
7. Character meshes and separately authored skeletal rigs.
8. Creatures and landscape meshes.

Do not start a second worker during an active run. Do not report Godot validation without executing it. Store runtime weapons under assets/packs/default/weapons/<id>/ and source archives under asset_sources/<id>/.
