"""Assemble an isolated inspection level using actual imports, not guessed package names.
Run after import_assets.py and build_demo_level.py. Never replace existing gallery.
"""
import json, os, runpy
from pathlib import Path
import unreal
root=Path(os.environ["RAGNAROK_SOURCE"]).resolve()
manifest=json.loads((root/"unreal/migration/assets.json").read_text())
saved=Path(unreal.Paths.project_saved_dir())/"Migration"
lib=unreal.EditorAssetLibrary
levels=unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors=unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
dest="/Game/Ragnarok/Maps/AssetGallery"
if lib.does_asset_exist(dest): raise RuntimeError("Gallery already exists; preserve reviewed map.")
# Resolve only exact current revision receipt, or original compatible receipt.
forest=runpy.run_path(str(root/'unreal/migration/nordgran/forest.py'))
items=[(forest['MESH'],forest['OBJECT'],forest['run'](allow_import=False))]
for item in manifest["assets"]:
    base=item["source"].replace("/","__")
    candidates=[saved/"receipts"/(base+"__"+item["git_blob"][:12]+".json"),saved/"receipts"/(base+".json")]
    rec=next((x for x in candidates if x.is_file()),None)
    if not rec: raise RuntimeError("Missing import receipt: "+item["source"])
    r=json.loads(rec.read_text())
    if not all(p.startswith(item["destination"]+"/") for p in r["packages"]): raise RuntimeError("Receipt destination mismatch")
    for path in r["packages"]:
        obj=lib.load_asset(path)
        if isinstance(obj,(unreal.StaticMesh,unreal.SkeletalMesh)): items.append((item["source"],path,obj))
if not items: raise RuntimeError("No imported meshes")
if not levels.new_level(dest): raise RuntimeError("Cannot create gallery")
report=[]
for i,(source,path,obj) in enumerate(items):
    pos=unreal.Vector((i%8)*800,(i//8)*800,0)
    actor=actors.spawn_actor_from_object(obj,pos,unreal.Rotator())
    if not actor: raise RuntimeError("Cannot place "+path)
    actor.set_actor_label(Path(source).stem+"_"+str(i))
    report.append({"source":source,"package":path,"actor":actor.get_actor_label(),"position_cm":[pos.x,pos.y,pos.z]})
if not levels.save_current_level(): raise RuntimeError("Cannot save gallery")
(saved/"gallery-report.json").write_text(json.dumps({"level":dest,"status":"placed_not_reviewed","objects":report},indent=2))
unreal.log("RAGNAROK_GALLERY_READY: inspect materials, skeletons, scale and LODs in editor.")
