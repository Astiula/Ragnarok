"""Run in the UE editor after the C++ module is compiled. Never replace a map or material."""
import unreal
from pathlib import Path
import json
lib=unreal.EditorAssetLibrary
tools=unreal.AssetToolsHelpers.get_asset_tools()
levels=unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
mat_path="/Game/Ragnarok/Materials/M_BoardVertex"
map_path="/Game/Ragnarok/Maps/Demo"
if not lib.does_asset_exist(mat_path):
    mat=tools.create_asset("M_BoardVertex","/Game/Ragnarok/Materials",unreal.Material,unreal.MaterialFactoryNew())
    if not mat: raise RuntimeError("Cannot create vertex color material")
    mat.set_editor_property("two_sided",True)
    mat.set_editor_property("shading_model",unreal.MaterialShadingModel.MSM_UNLIT)
    node=unreal.MaterialEditingLibrary.create_material_expression(mat,unreal.MaterialExpressionVertexColor,-350,0)
    if not unreal.MaterialEditingLibrary.connect_material_property(node,"RGB",unreal.MaterialProperty.MP_EMISSIVE_COLOR):
        raise RuntimeError("Cannot connect material")
    unreal.MaterialEditingLibrary.recompile_material(mat)
    if not lib.save_loaded_asset(mat,only_if_is_dirty=False): raise RuntimeError("Cannot save material")
else:
    if not isinstance(lib.load_asset(mat_path),unreal.Material): raise RuntimeError("Existing material path conflicts")
if lib.does_asset_exist(map_path):
    if not levels.load_level(map_path): raise RuntimeError("Cannot load existing map")
    unreal.log("Existing demo map preserved; check visually")
else:
    if not levels.new_level(map_path): raise RuntimeError("Cannot create demo map")
    if not levels.save_current_level(): raise RuntimeError("Cannot save demo map")
out=Path(unreal.Paths.project_saved_dir())/"Migration"
out.mkdir(parents=True,exist_ok=True)
(out/"demo-level-report.json").write_text(json.dumps({"map":map_path,"material":mat_path,"status":"created_or_existing_unverified","engine":unreal.SystemLibrary.get_engine_version()},indent=2))
unreal.log("RAGNAROK_DEMO_MAP_READY: runtime gameplay still requires PIE test")
