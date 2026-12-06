extends RefCounted
## Asset pack overrides use stable unit IDs, independent of rules.
const ROOT = "res://assets/packs/"
static func model(pack: String, unit_id: String) -> PackedScene:
    if not pack.is_valid_filename() or not unit_id.is_valid_filename():
        return null
    for folder in [pack,"default"]:
        var path: String = ROOT + folder + "/characters/" + unit_id + ".tscn"
        if ResourceLoader.exists(path,"PackedScene"):
            return load(path) as PackedScene
    return null
static func texture(pack: String, category: String, asset_id: String) -> Texture2D:
    if not pack.is_valid_filename() or not category.is_valid_filename() or not asset_id.is_valid_filename():
        return null
    for folder in [pack,"default"]:
        var path: String = ROOT + folder + "/" + category + "/" + asset_id + ".png"
        if ResourceLoader.exists(path,"Texture2D"):
            return load(path) as Texture2D
    return null

static func humanoid_rig(pack: String) -> PackedScene:
    if not pack.is_valid_filename():
        return null
    for folder in [pack, "default"]:
        var path: String = ROOT + folder + "/animations/humanoid_rig/humanoid_rig.tscn"
        if ResourceLoader.exists(path, "PackedScene"):
            return load(path) as PackedScene
    return null
