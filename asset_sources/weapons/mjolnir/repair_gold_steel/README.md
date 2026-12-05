# Mjolnir gold and steel repair

The closed Procedura run `mjolnir_gold_steel_20261205_02` supplies the gold relief. The copied receipt records the full original run and its limitations. The complete sealed run remains in the Procedura workspace. The repair retains per-part paint and Isaac Sim validation remains unavailable.

`fit_relief.py` fits the new relief to the prior rebuild's steel waist. Its inputs are `../rebuild/final_painted.obj` and `procedura/final_painted.obj`. The previously exported fitting is archived as `fitted/fitted.obj` alongside its MTL. The existing `../rebuild/export_glb.py` takes the fitted OBJ, `../textures`, and the target GLB path. It uses the existing 1024 × 1024 steel, bronze, ash, leather and gold maps. The close-up GLB has SHA-256 `1cec59abc3831e6c7dc9c7f4557c97c3fd1fbec75f18f5960e1ef1b219ee7c7e`.

`export_distant.py` takes the validated close-up GLB and the target distant GLB path as arguments after `--` in Blender. It decimates the display mesh only and retains its eight material slots. Godot supplies the shared PBR materials at attachment time. The convex proxies remain on the close scene and are disabled while Thor holds the model.
