"""Inventory actual imported packages for a reviewed asset gallery/binding plan."""
import json
from pathlib import Path
import unreal
out=Path(unreal.Paths.project_saved_dir())/"Migration"
rows=[]
for receipt in sorted((out/"receipts").glob("*.json")):
    data=json.loads(receipt.read_text())
    for path in data.get("packages",[]):
        obj=unreal.EditorAssetLibrary.load_asset(path)
        if not obj: raise RuntimeError("Missing "+path)
        cls=obj.get_class().get_name()
        row={"source":data["source"],"sha256":data["sha256"],"package":path,"class":cls}
        if isinstance(obj,unreal.StaticMesh):
            row["lod_count"]=obj.get_num_lods()
        rows.append(row)
(out/"asset-inventory.json").write_text(json.dumps({"assets":rows,"status":"inventory_only","manual_checks":["materials","scale","rig","animation","sockets","LOD","collision","visual","GPU"]},indent=2))
unreal.log("RAGNAROK_INVENTORY "+str(len(rows)))
