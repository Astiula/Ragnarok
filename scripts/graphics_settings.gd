extends RefCounted
## User preferences only; never change rules, physics, collision or HP.
const PATH := "user://ragnarok_graphics.cfg"
const PRESETS := ["low", "medium", "high", "ultra"]
const PARTICLES := ["off", "low", "medium", "high", "ultra"]
const SCALES := [0.67, 0.85, 1.0]
const LODS := [0.6, 0.8, 1.0, 1.25]
const FPS := [30, 60, 120, 0]
const PROFILES := {
    "low": {"scale": 0.67, "lod": 0.6, "shadows": false, "fog": false, "aa": 0, "particles": "low", "fps": 30},
    "medium": {"scale": 0.85, "lod": 0.8, "shadows": true, "fog": false, "aa": 0, "particles": "medium", "fps": 60},
    "high": {"scale": 1.0, "lod": 1.0, "shadows": true, "fog": true, "aa": 1, "particles": "high", "fps": 60},
    "ultra": {"scale": 1.0, "lod": 1.25, "shadows": true, "fog": true, "aa": 2, "particles": "ultra", "fps": 120}
}

static func profile(preset_name: String) -> Dictionary:
    var values: Dictionary = PROFILES.get(preset_name, PROFILES["high"]).duplicate(true)
    values["preset"] = preset_name if preset_name in PRESETS else "high"
    return values

static func sanitize(values: Dictionary) -> Dictionary:
    var result := profile(str(values.get("preset", "high")))
    for key in ["scale", "lod"]:
        var allowed: Array = SCALES if key == "scale" else LODS
        var v: Variant = values.get(key, result[key])
        if (v is float or v is int) and float(v) in allowed:
            result[key] = float(v)
    for key in ["shadows", "fog"]:
        if values.get(key) is bool:
            result[key] = values[key]
    var aa: Variant = values.get("aa")
    if aa is int and aa in [0, 1, 2]:
        result["aa"] = aa
    var particles := str(values.get("particles", result["particles"]))
    if particles in PARTICLES:
        result["particles"] = particles
    var cap: Variant = values.get("fps")
    if cap is int and cap in FPS:
        result["fps"] = cap
    if str(values.get("preset")) == "custom":
        result["preset"] = "custom"
    elif result != profile(str(result["preset"])):
        result["preset"] = "custom"
    return result

static func load_settings() -> Dictionary:
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        var values: Dictionary = {}
        for key in cfg.get_section_keys("graphics") if cfg.has_section("graphics") else PackedStringArray():
            values[key] = cfg.get_value("graphics", key)
        return sanitize(values)
    var defaults: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://settings/defaults.json"))
    var result := profile("high")
    if defaults is Dictionary:
        result = profile(str(defaults.get("graphics", "high")))
        if not bool(defaults.get("particles", true)):
            result["particles"] = "off"
    # Preserve pre-existing VFX user preference on migration.
    var old := ConfigFile.new()
    if old.load("user://ragnarok_vfx.cfg") == OK:
        result["particles"] = str(old.get_value("vfx", "quality", result["particles"]))
    return sanitize(result)

static func save_settings(values: Dictionary) -> Error:
    var result := sanitize(values)
    var cfg := ConfigFile.new()
    for key in result:
        cfg.set_value("graphics", key, result[key])
    return cfg.save(PATH)

static func apply_global(values: Dictionary) -> void:
    Engine.max_fps = int(values["fps"])

static func apply_viewport(viewport: Viewport, values: Dictionary) -> void:
    viewport.scaling_3d_scale = float(values["scale"])
    # Conservative fallback: no unsupported AA request in Compatibility.
    if RenderingServer.get_current_rendering_method() in ["forward_plus", "mobile"]:
        match int(values["aa"]):
            1: viewport.msaa_3d = Viewport.MSAA_2X
            2: viewport.msaa_3d = Viewport.MSAA_4X
            _: viewport.msaa_3d = Viewport.MSAA_DISABLED

static func apply_world(node: Node, values: Dictionary) -> void:
    if node is Light3D:
        if not node.has_meta("graphics_base_shadow"):
            node.set_meta("graphics_base_shadow", node.shadow_enabled)
        node.shadow_enabled = bool(node.get_meta("graphics_base_shadow")) and bool(values["shadows"])
    if node is WorldEnvironment and node.environment != null:
        if not node.has_meta("graphics_base_fog"):
            node.set_meta("graphics_base_fog", node.environment.fog_enabled)
        node.environment.fog_enabled = bool(node.get_meta("graphics_base_fog")) and bool(values["fog"])
    if node is GeometryInstance3D:
        # Manual/HLOD ranges must be adjusted independently of automatic mesh LOD.
        var factor := float(values["lod"])
        for prop in ["visibility_range_begin", "visibility_range_end", "visibility_range_begin_margin", "visibility_range_end_margin"]:
            var meta := "graphics_base_" + prop
            if not node.has_meta(meta):
                node.set_meta(meta, node.get(prop))
            node.set(prop, float(node.get_meta(meta)) * factor)
    for child in node.get_children():
        apply_world(child, values)
