import bpy
import sys
from pathlib import Path
args = sys.argv[sys.argv.index("--")+1:]
if len(args) != 2:
    raise SystemExit("Usage: blender -b -P obj_to_glb.py -- input.obj output.glb")
source, target = map(lambda p: Path(p).resolve(), args)
if not source.is_file():
    raise FileNotFoundError(source)
target.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source))
if not any(o.type == 'MESH' for o in bpy.context.scene.objects):
    raise RuntimeError("No mesh imported")
bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB')
print(target)
