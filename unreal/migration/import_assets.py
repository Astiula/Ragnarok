"""Unreal 5.5 editor-only import of pinned, published GLBs.
Imports are staged, never overwrite existing packages, and never certify visual/LOD acceptance.
"""
import hashlib
import json
import os
import runpy
from pathlib import Path
import struct
import traceback
import unreal

root = Path(os.environ["RAGNAROK_SOURCE"]).resolve()
project = Path(unreal.Paths.project_dir()).resolve()
manifest = json.loads((root / "unreal/migration/assets.json").read_text())
out = project / "Saved" / "Migration"
out.mkdir(parents=True, exist_ok=True)
report = out / ("nordland-import.json" if os.getenv("RAGNAROK_IMPORT_SET")=="nordland" else "import-report.json")
receipts = out / "receipts"
receipts.mkdir(exist_ok=True)
tools = unreal.AssetToolsHelpers.get_asset_tools()
lib = unreal.EditorAssetLibrary
requested = os.getenv("RAGNAROK_IMPORT_SET", "all")
def save(path, data):
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, indent=2))
    tmp.replace(path)

def inventory(dest):
    if not lib.does_directory_exist(dest):
        return []
    return sorted(str(p) for p in lib.list_assets(dest, recursive=True, include_folder=False))

def import_one(item):
    source = (root / item["source"]).resolve()
    if not source.is_relative_to(root):
        raise RuntimeError("Invalid source path")
    data = source.read_bytes()
    blob = hashlib.sha1(("blob %d" % len(data)).encode() + b"\x00" + data).hexdigest()
    if blob != item["git_blob"] or len(data) != item["bytes"]:
        raise RuntimeError("Source differs from pinned commit: " + str(source))
    magic, version, length, chunk_size, chunk_type = struct.unpack_from("<4sIIII", data, 0)
    if magic != b"glTF" or version != 2 or length != len(data) or chunk_type != 0x4E4F534A:
        raise RuntimeError("Invalid GLB header")
    gltf = json.loads(data[20:20+chunk_size].decode("utf-8"))
    digest = hashlib.sha256(data).hexdigest()
    del data
    dest = item["destination"]
    legacy_receipt = receipts / (item["source"].replace("/", "__") + ".json")
    receipt = receipts / (item["source"].replace("/", "__") + "__" + blob[:12] + ".json")
    existing = inventory(dest)
    if existing:
        if receipt.is_file() or legacy_receipt.is_file():
            old = json.loads((receipt if receipt.is_file() else legacy_receipt).read_text())
            if old.get("source")==item["source"] and old.get("sha256") == digest and sorted(old.get("packages", [])) == existing and all(lib.load_asset(p) for p in existing):
                return dict(old, status="already_imported")
        raise RuntimeError("Destination contains unverified assets: " + dest)
    task = unreal.AssetImportTask()
    for key, value in {"filename": str(source), "destination_path": dest, "automated": True, "replace_existing": False, "replace_existing_settings": False, "save": True, "async_": False}.items():
        task.set_editor_property(key, value)
    tools.import_asset_tasks([task])
    objects = list(task.get_objects())
    packages = inventory(dest)
    if not packages or not objects:
        raise RuntimeError("No imported objects: " + str(source))
    classes = {}
    for path in packages:
        obj = lib.load_asset(path)
        if not obj:
            raise RuntimeError("Cannot load " + path)
        classes[path] = obj.get_class().get_name()
        if not lib.save_loaded_asset(obj, only_if_is_dirty=False):
            raise RuntimeError("Cannot save " + path)
    names = set(classes.values())
    if item["kind"] == "skeletal" and "SkeletalMesh" not in names:
        raise RuntimeError("Expected skeletal mesh")
    if item["kind"] == "static" and "StaticMesh" not in names:
        raise RuntimeError("Expected static mesh")
    if gltf.get("animations") and item["kind"] == "skeletal" and "AnimSequence" not in names:
        raise RuntimeError("Source animations exist but none imported")
    result = {"source":item["source"],"sha256":digest,"packages":packages,"classes":classes,"source_meshes":len(gltf.get("meshes",[])),"source_skins":len(gltf.get("skins",[])),"source_animations":len(gltf.get("animations",[])),"status":"imported","visual_acceptance":"pending","lod_and_socket_acceptance":"pending"}
    save(receipt,result)
    return result

board_groups = {"board", "terrain", "characters", "landmarks"}
selected = [a for a in manifest["assets"] if requested == "all"
            or requested in (a["source"], Path(a["source"]).stem)
            or (requested=="nordland" and Path(a["source"]).parts[3] in board_groups)]
include_spruce = requested in ("trees", "nordland", "all")
if not selected and not include_spruce:
    raise RuntimeError("No matching import set: " + requested)
result = {"source_commit":manifest["source_commit"],"engine":unreal.SystemLibrary.get_engine_version(),"requested":requested,"results":[],"status":"running"}
save(report,result)
if include_spruce:
    try:
        forest = runpy.run_path(str(root / "unreal/migration/nordgran/forest.py"))
        result["spruce"] = forest["run"]().get_path_name()
        save(report, result)
    except Exception:
        result.update(status="failed", spruce_error=traceback.format_exc())
        save(report, result)
        raise
for item in selected:
    try:
        row = import_one(item)
        result["results"].append(row)
        unreal.log("RAGNAROK_IMPORT_OK " + item["source"])
    except Exception as exc:
        result["results"].append({"source":item["source"],"status":"failed","error":str(exc),"trace":traceback.format_exc()})
        result["status"] = "failed"
        save(report,result)
        unreal.log_error("RAGNAROK_IMPORT_FAILED " + str(exc))
        raise
    save(report,result)
result["status"]="imported_not_visually_validated"
save(report,result)
unreal.log("RAGNAROK_IMPORT_BATCH_COMPLETE " + str(report))
