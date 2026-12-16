"""Nordgran • Unreal Editor 5.5 • Execute Python Script. No map changes."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
TARGET = "Ragnarok/Environment/Trees/Nordgran/Forest_v01"
DEST = "/Game/" + TARGET
MESH = "SM_Nordgran_Forest"
OBJECT = f"{DEST}/{MESH}.{MESH}"
LEAF = "Spray_BCA"
LODS = [f"{MESH}_LOD{k}.fbx" for k in (1, 2, 3)]

def check(condition, message):
    if not condition:
        raise RuntimeError("Nordgran | " + message)

def preflight(root, digest=None):
    hashes = {}
    for line in (root / "SHA256.txt").read_text(encoding="utf-8").splitlines():
        h, name = line.split("  ", 1)
        hashes[name] = h
    names = [MESH + ".fbx", *LODS] + ["Textures/T_Nordgran_" + s + ".png"
                                   for s in ("Bark_BC", "Bark_N_DX", LEAF)]
    for name in names:
        check(name in hashes, "Brak wpisu SHA-256 dla " + name)
        sha = hashlib.sha256()
        with (root/name).open("rb") as f:
            for buf in iter(lambda: f.read(1048576), b""):
                sha.update(buf)
        check(sha.hexdigest() == hashes[name], "Niezgodna suma pliku " + name)
        if digest is not None:
            digest.update(sha.digest())
    return names

def verify_target(project, content, registered):
    check(Path(project).name == "RagnarokUnreal.uproject", "Otwórz projekt RagnarokUnreal.")
    check(not registered and not (Path(content)/TARGET).exists(),
          "Folder docelowy już istnieje. Zachowano wszystkie jego pliki. " + DEST)

def _import():
    import unreal as ue
    lib = ue.EditorAssetLibrary
    sm = ue.get_editor_subsystem(ue.StaticMeshEditorSubsystem)
    tools = ue.AssetToolsHelpers.get_asset_tools()
    edit = ue.MaterialEditingLibrary
    prop = ue.MaterialProperty
    verify_target(ue.Paths.get_project_file_path(),
                  ue.Paths.convert_relative_path_to_full(ue.Paths.project_content_dir()),
                  lib.does_directory_exist(DEST))
    check(sm is not None, "Brak StaticMeshEditorSubsystem.")
    check(lib.make_directory(DEST), "Nie można utworzyć " + DEST)

    def set_props(obj, **values):
        for key, value in values.items():
            obj.set_editor_property(key, value)
        return obj

    def inside(asset):
        check(asset is not None and asset.get_path_name().startswith(DEST+"/"),
              "Zasób poza katalogiem docelowym lub brak wyniku.")
        return asset

    def save(asset):
        inside(asset)
        check(lib.save_loaded_asset(asset, False), "Błąd zapisu " + asset.get_path_name())

    def load(filename, kind, opts=None):
        task = set_props(ue.AssetImportTask(), filename=str(ROOT/filename),
                         destination_path=DEST, automated=True, replace_existing=False, save=False)
        if opts is not None:
            set_props(task, options=opts)
        tools.import_asset_tasks([task])
        found = [o for o in task.get_objects() if isinstance(o, kind)]
        check(len(found) == 1, "Nie otrzymano jednego zasobu z " + filename)
        return inside(found[0])

    def texture(key, normal=False):
        tex = load("Textures/T_Nordgran_"+key+".png", ue.Texture2D)
        types = ue.TextureCompressionSettings
        set_props(tex, compression_settings=types.TC_NORMALMAP if normal else types.TC_DEFAULT,
                  srgb=not normal)
        save(tex)
        return tex

    def material(name, color, normal=None, masked=False):
        check(not lib.does_asset_exist(DEST+"/"+name), "Istniejący materiał " + name)
        mat = inside(tools.create_asset(name, DEST, ue.Material, ue.MaterialFactoryNew()))
        set_props(mat, two_sided=normal is None,
                  blend_mode=ue.BlendMode.BLEND_MASKED if masked else ue.BlendMode.BLEND_OPAQUE)
        if masked:
            set_props(mat, opacity_mask_clip_value=0.33)
        def connect(node, output, target):
            check(edit.connect_material_property(node, output, target), "Błąd połączenia " + name + " " + str(target))
        def sample(tex, y, is_normal):
            node = edit.create_material_expression(mat, ue.MaterialExpressionTextureSample, -480, y)
            types = ue.MaterialSamplerType
            return set_props(node, texture=tex,
                             sampler_type=types.SAMPLERTYPE_NORMAL if is_normal else types.SAMPLERTYPE_COLOR)
        rgb = sample(color, -260, False)
        connect(rgb, "", prop.MP_BASE_COLOR)
        if masked:
            connect(rgb, "A", prop.MP_OPACITY_MASK)
        if normal is not None:
            connect(sample(normal, 100, True), "", prop.MP_NORMAL)
        rough = edit.create_material_expression(mat, ue.MaterialExpressionConstant, -210, 20)
        set_props(rough, r=0.84 if normal is not None else 0.68)
        connect(rough, "", prop.MP_ROUGHNESS)
        edit.recompile_material(mat)
        save(mat)
        return mat

    options = set_props(ue.FbxImportUI(), automated_import_should_detect_type=False,
                        mesh_type_to_import=ue.FBXImportType.FBXIT_STATIC_MESH,
                        original_import_type=ue.FBXImportType.FBXIT_STATIC_MESH,
                        import_mesh=True, import_as_skeletal=False, import_materials=False,
                        import_textures=False, import_animations=False)
    set_props(options.get_editor_property("static_mesh_import_data"),
              combine_meshes=False, auto_generate_collision=False, one_convex_hull_per_ucx=True,
              generate_lightmap_u_vs=False, build_nanite=False, import_mesh_lo_ds=False,
              normal_import_method=ue.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS)
    mesh = load(MESH+".fbx", ue.StaticMesh, options)
    check(mesh.get_path_name() == OBJECT, "Nieoczekiwana ścieżka FBX " + mesh.get_path_name())
    height = 2.0 * mesh.get_bounds().box_extent.z
    check(1310 < height < 1340, "Nieprawidłowa wysokość w cm " + str(height))
    check(sm.get_simple_collision_count(mesh) == 1, "Sprawdź import kolizji UCX.")
    check(sm.get_lod_count(mesh)==1, "Niespodziewana liczba LOD-ów siatki bazowej.")
    def slots():
        result = {}
        for index, slot in enumerate(mesh.get_editor_property("static_materials")):
            names = [str(slot.get_editor_property(key)).lower() for key in
                     ("material_slot_name", "imported_material_slot_name")]
            for key in ("bark", "sprays"):
                if any("nordgran_"+key in n for n in names):
                    result[key] = index
        check(len(set(result.values()))==2, "Sprawdź nazwy slotów materiałów.")
        return result
    mapping = slots()
    bark = material("M_Nordgran_Bark", texture("Bark_BC"), texture("Bark_N_DX", True))
    crown = material("M_Nordgran_Sprays", texture(LEAF), masked=True)
    for key, index in mapping.items():
        mesh.set_material(index, bark if key=="bark" else crown)
    save(mesh)
    for i, filename in enumerate(LODS, 1):
        check(sm.import_lod(mesh, i, str(ROOT/filename)) == i, "Dodaj ręcznie " + filename)
        check(sm.get_number_verts(mesh,i)>0 and sm.get_lod_count(mesh)==i+1, "Błąd LOD " + str(i))
        check(len(mesh.get_editor_property("static_materials"))==2 and slots()==mapping,
              "Zmiana slotów po imporcie LOD " + str(i))
        save(mesh)

    ue.log("NORDGRAN_IMPORT_OK | %s | %.1f cm | LOD %d | UCX 1 | sprawdź wygląd w edytorze" %
           (mesh.get_path_name(), height, sm.get_lod_count(mesh)))

    return mesh


def validate(ue, mesh):
    check(isinstance(mesh, ue.StaticMesh) and mesh.get_path_name() == OBJECT,
          "Oczekiwano " + OBJECT)
    sm = ue.get_editor_subsystem(ue.StaticMeshEditorSubsystem)
    check(sm.get_lod_count(mesh) == 4 and sm.get_simple_collision_count(mesh) == 1,
          "Nieprawidłowa liczba LOD lub kolizji")
    slots = mesh.get_editor_property("static_materials")
    paths = {m.get_editor_property("material_interface").get_path_name() for m in slots
             if m.get_editor_property("material_interface")}
    check(len(slots) == 2 and paths == {f"{DEST}/{n}.{n}" for n in
          ("M_Nordgran_Bark", "M_Nordgran_Sprays")}, "Inne materiały świerka")
    return mesh

def run(allow_import=True):
    """Reuse a checked import for the board, gallery, cinematic or any other level."""
    import unreal as ue
    lib = ue.EditorAssetLibrary
    check(Path(ue.Paths.get_project_file_path()).name == "RagnarokUnreal.uproject",
          "Otwórz projekt RagnarokUnreal.")
    digest = hashlib.sha256()
    preflight(ROOT, digest)
    saved = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_saved_dir())) / "Migration"
    receipt = saved / "nordgran-forest.json"
    expected = {"path": OBJECT, "source_sha256": digest.hexdigest()}
    if receipt.exists():
        check(json.loads(receipt.read_text()) == expected, "Niezgodny zapis importu Forest")
        return validate(ue, lib.load_asset(OBJECT))
    if lib.does_asset_exist(OBJECT):
        # Older Nordland checkouts recorded the tree in the board report only.
        old = saved / "nordland.json"
        row = json.loads(old.read_text()).get("tree", {}) if old.is_file() else {}
        check(row == {"path":OBJECT, "digest":hashlib.sha256((ROOT/"SHA256.txt").read_bytes()).hexdigest()},
              "Istniejący świerk nie ma potwierdzonego pochodzenia")
        mesh = validate(ue, lib.load_asset(OBJECT))
    else:
        check(allow_import, "Najpierw zaimportuj Nordgran Forest")
        mesh = validate(ue, _import())
    saved.mkdir(parents=True, exist_ok=True)
    with receipt.open("x", encoding="utf-8") as file:
        json.dump(expected, file, indent=2)
    return mesh

if __name__ == "__main__":
    run()
