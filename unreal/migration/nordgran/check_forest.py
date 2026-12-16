"""Offline Nordgran Forest checks, including a simulated UE asset registry."""
import hashlib
import json
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch

here = Path(__file__).resolve().parent
game = here.parents[1] / "RagnarokUnreal"
api = runpy.run_path(str(here/"forest.py"))
dest = "/Game/Ragnarok/Environment/Trees/Nordgran/Forest_v01"
model = dest + "/SM_Nordgran_Forest.SM_Nordgran_Forest"
assert api["OBJECT"] == model
files = api["preflight"](here)
assert files[:4] == ["SM_Nordgran_Forest"+suffix+".fbx" for suffix in ("","_LOD1","_LOD2","_LOD3")]
assert files[-1].endswith("Spray_BCA.png")
assert not any("hero" in p.name.lower() for p in here.glob("*.fbx"))
source = (game/"Source/RagnarokUnreal/RagnarokScenery.cpp").read_text()
assert model in source and "Spruce=URagnarokVegetation::GetNordgranForest()" in source
config = (game/"Config/DefaultGame.ini").read_text()
assert f'+DirectoriesToAlwaysCook=(Path="{dest}")' in config
for folder in [dest.replace("Forest_v01","Hero_v01"), "/Game/Ragnarok/terrain/trees/trees"]:
    assert f'+DirectoriesToNeverCook=(Path="{folder}")' in config
glbs = json.loads((here.parent/"assets.json").read_text())["assets"]
assert not any("/terrain/trees/" in item["source"] for item in glbs)

class Mesh:
    path = model
    def get_path_name(self):
        return self.path
    def get_editor_property(self, key):
        assert key == "static_materials"
        def slot(name):
            mat = SimpleNamespace(get_path_name=lambda: f"{dest}/{name}.{name}")
            return SimpleNamespace(get_editor_property=lambda key: mat)
        return [slot("M_Nordgran_Bark"), slot("M_Nordgran_Sprays")]

def reject(fn):
    try:
        fn()
    except RuntimeError:
        return
    raise AssertionError("Unexpected spruce accepted")

with tempfile.TemporaryDirectory() as temp:
    tmp = Path(temp)
    plan = tmp/"plan"
    subprocess.run([sys.executable,str(here.parent/"prepare_terrain.py"),"--out", str(plan)],check=True)
    rows = json.loads((plan/"placement-plan.json").read_text())["placements"]
    trees = [row for row in rows if row["asset"]!="rocks"]
    assert len(trees)==114 and all(r["asset"]==model and .15<=r["scale"]<=.243 for r in trees)
    mesh = Mesh()
    sm = SimpleNamespace(get_lod_count=lambda obj:4,get_simple_collision_count=lambda obj:1)
    lib = SimpleNamespace(does_asset_exist=lambda path:True,load_asset=lambda path:mesh)
    paths = SimpleNamespace(get_project_file_path=lambda:"RagnarokUnreal.uproject",
                            project_saved_dir=lambda:temp,convert_relative_path_to_full=str)
    ue = SimpleNamespace(Paths=paths,EditorAssetLibrary=lib,StaticMesh=Mesh,
                         StaticMeshEditorSubsystem=object,get_editor_subsystem=lambda cls:sm)
    with patch.dict(sys.modules,unreal=ue):
        reject(api["run"])  # Unverified pre-existing package
        saved = tmp/"Migration"
        saved.mkdir()
        stamp = hashlib.sha256((here/"SHA256.txt").read_bytes()).hexdigest()
        (saved/"nordland.json").write_text(json.dumps({"tree":{"path":model,"digest":stamp}}))
        assert api["run"]() is mesh
        (saved/"nordland.json").unlink()
        assert api["run"](allow_import=False) is mesh
        # Exercise the original trees entry point against a verified previous import.
        paths.project_dir=lambda: str(tmp)
        ue.AssetToolsHelpers=SimpleNamespace(get_asset_tools=lambda: None)
        ue.SystemLibrary=SimpleNamespace(get_engine_version=lambda: "mock")
        ue.log=lambda msg: None
        with patch.dict(os.environ, RAGNAROK_SOURCE=str(here.parents[2]), RAGNAROK_IMPORT_SET="trees"):
            result=runpy.run_path(str(here.parent/"import_assets.py"))["result"]
            assert result["spruce"]==model and result["results"]==[]
        mesh.path = model.replace("Forest","Hero")
        reject(api["run"])
        mesh.path = model
        sm.get_lod_count=lambda obj:1
        reject(api["run"])
print("PASS Forest | 4 FBX LODs, 114 placements, import reuse, path and LOD guards, cook rules")
