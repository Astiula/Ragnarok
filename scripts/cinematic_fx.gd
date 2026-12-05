extends RefCounted
## Visual-only library. Effects never change combat outcomes, HP or terrain.
const LEVELS := ["off", "low", "medium", "high", "ultra"]
const DENSITY := {"off": 0.0, "low": 0.25, "medium": 0.5, "high": 0.75, "ultra": 1.0}
const SETTINGS_PATH := "user://ragnarok_vfx.cfg"
const MAX_EMITTERS := 16
const MAX_PARTICLES := 1600
const MAX_BURST_LIGHTS := 2
const DEITY_AURAS := {
    "Odin": "odin_runes", "Thor": "lightning", "Hela": "hela_death_zone",
    "Loki": "loki_illusion", "Heimdall": "bifrost", "Frey": "frey_storm",
    "Walkirie": "healing", "Yggdrasill": "life_energy", "Surtur": "fire",
    "Thrym": "frost_aura", "Ymir": "frost_aura", "Fenris": "breath",
    "Jormungandr": "poison_mist"
}
# count, lifetime, tint, quad size (m), speed min/max, gravity Y, spread, direction, glow
const PRESETS := {
    "snow": [350, 5, Color("#dceeff"), Vector2(0.055, 0.055), 0.7, 1.8, -0.25, 28, "down", false],
    "blizzard": [500, 3, Color("#c9e6ff"), Vector2(0.065, 0.1), 4, 8, -0.5, 35, "wind", false],
    "rain": [450, 1.3, Color("#9fbad7"), Vector2(0.024, 0.32), 9, 13, -4, 8, "down", false],
    "rain_splash": [80, 0.45, Color("#b5d7ed"), Vector2(0.08, 0.04), 0.5, 1.5, -4, 80, "up", false],
    "fog": [45, 7, Color("#a5b6be"), Vector2(1.5, 0.75), 0.1, 0.4, 0.02, 20, "wind", false],
    "aurora": [70, 5, Color("#65e6bb"), Vector2(0.4, 1), 0.2, 0.6, 0.05, 30, "up", true],
    "wind": [110, 4, Color("#a1ad68"), Vector2(0.06, 0.12), 2, 4, -0.1, 25, "wind", false],
    "embers": [160, 3, Color("#ff8537"), Vector2(0.045, 0.075), 0.5, 2, 0.25, 35, "up", true],
    "fire": [100, 1.1, Color("#ff7731"), Vector2(0.2, 0.38), 0.7, 2, 1.5, 32, "up", true],
    "smoke": [42, 4, Color("#50535a"), Vector2(0.8, 1.1), 0.2, 0.8, 0.25, 35, "up", false],
    "water_splash": [60, 0.7, Color("#b5dfff"), Vector2(0.09, 0.12), 1.5, 4, -8, 70, "up", false],
    "water_mist": [45, 3, Color("#c3dfec"), Vector2(0.6, 0.4), 0.2, 0.6, 0.1, 65, "up", false],
    "breath": [20, 1.1, Color("#d4e5ef"), Vector2(0.22, 0.16), 0.3, 0.8, 0.05, 25, "wind", false],
    "sparks": [55, 0.55, Color("#ffcf70"), Vector2(0.032, 0.13), 2, 7, -5, 180, "up", true],
    "weapon_trail": [28, 0.3, Color("#e1d9b8"), Vector2(0.07, 0.23), 1, 3, 0, 45, "wind", true],
    "wood_chips": [45, 0.85, Color("#a67b4e"), Vector2(0.075, 0.035), 1, 5, -8, 110, "up", false],
    "stone_chips": [60, 1, Color("#92938e"), Vector2(0.07, 0.09), 1, 6, -9, 100, "up", false],
    "dust": [38, 1.5, Color("#b4a18a"), Vector2(0.35, 0.2), 0.3, 1.5, 0.1, 90, "up", false],
    "shockwave": [100, 0.6, Color("#9dd8ff"), Vector2(0.13, 0.09), 4, 9, 0, 180, "flat", true],
    "wounds": [28, 0.5, Color("#8c2635"), Vector2(0.035, 0.04), 0.4, 2, -5, 100, "up", false],
    "snow_step": [28, 0.7, Color("#e7f2ff"), Vector2(0.11, 0.08), 0.5, 2, -4, 90, "up", false],
    "ice_shards": [48, 0.9, Color("#8bd4f3"), Vector2(0.08, 0.16), 1, 4, -6, 100, "up", true],
    "steam": [36, 2, Color("#d7e2e8"), Vector2(0.5, 0.65), 0.3, 1, 0.2, 35, "up", false],
    "lightning": [85, 0.38, Color("#92d9ff"), Vector2(0.045, 0.33), 1, 5, 0, 180, "up", true],
    "odin_runes": [58, 1.4, Color("#f5cd70"), Vector2(0.12, 0.15), 0.4, 1.5, 0.15, 100, "up", true],
    "hela_death_zone": [52, 4, Color("#62458e"), Vector2(0.5, 0.7), 0.15, 0.55, 0.04, 90, "up", false],
    "curse_fog": [44, 4, Color("#5a356c"), Vector2(0.7, 0.45), 0.2, 0.5, 0.03, 40, "wind", false],
    "cursed_hex": [65, 2.8, Color("#a46bdb"), Vector2(0.09, 0.16), 0.2, 0.8, 0.1, 180, "flat", true],
    "loki_illusion": [75, 1.8, Color("#70c59a"), Vector2(0.21, 0.35), 0.3, 2, 0.08, 120, "up", true],
    "teleport": [100, 1.1, Color("#7bd8c2"), Vector2(0.07, 0.18), 1, 4, 0.1, 180, "up", true],
    "bifrost": [95, 1.8, Color("#c5b6ff"), Vector2(0.08, 0.25), 1, 3, 0.1, 90, "up", true],
    "frey_storm": [110, 2, Color("#b8d7e9"), Vector2(0.08, 0.16), 2, 6, 0.2, 65, "wind", true],
    "healing": [60, 1.8, Color("#ffdf89"), Vector2(0.08, 0.12), 0.3, 1.2, 0.3, 80, "up", true],
    "life_energy": [65, 2, Color("#7cd998"), Vector2(0.08, 0.13), 0.3, 1.3, 0.25, 90, "up", true],
    "frost_aura": [65, 2.3, Color("#a9e0ff"), Vector2(0.07, 0.1), 0.3, 1.2, -0.1, 100, "up", true],
    "poison_mist": [42, 3.8, Color("#819753"), Vector2(0.7, 0.45), 0.2, 0.6, 0.08, 40, "wind", false],
    "bridge_cracks": [48, 1, Color("#f6d2a4"), Vector2(0.04, 0.12), 0.5, 3, -4, 100, "up", true],
    "bridge_collapse": [85, 1.6, Color("#c7b9b1"), Vector2(0.11, 0.14), 1, 4, -9, 120, "up", false],
    "burned_forest": [50, 3, Color("#666266"), Vector2(0.2, 0.3), 0.2, 1, 0.25, 65, "up", false],
    "frozen_river": [65, 1.7, Color("#c3ecff"), Vector2(0.06, 0.13), 0.3, 1.4, -0.2, 150, "flat", true],
    "forest_fire": [110, 1.5, Color("#ff762c"), Vector2(0.26, 0.48), 0.8, 2, 1.1, 40, "up", true],
    "hammer_shock": [110, 0.65, Color("#a5dbff"), Vector2(0.1, 0.14), 3, 8, 0, 180, "flat", true],
}
static var _soft_texture: ImageTexture

static func quality() -> String:
    var config := ConfigFile.new()
    if config.load(SETTINGS_PATH) == OK:
        var value := str(config.get_value("vfx", "quality", "ultra"))
        if value in LEVELS:
            return value
    var defaults: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://settings/defaults.json"))
    if defaults is Dictionary:
        if not bool(defaults.get("particles", true)):
            return "off"
        var value := str(defaults.get("graphics", "ultra"))
        if value in LEVELS:
            return value
    return "ultra"

static func set_quality(value: String) -> Error:
    if value not in LEVELS:
        return ERR_INVALID_PARAMETER
    var config := ConfigFile.new()
    config.set_value("vfx", "quality", value)
    return config.save(SETTINGS_PATH)

static func _texture() -> ImageTexture:
    if _soft_texture == null:
        var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
        for y in range(64):
            for x in range(64):
                var radius := Vector2((x - 31.5) / 31.5, (y - 31.5) / 31.5).length()
                var alpha := pow(clampf(1.0 - radius, 0.0, 1.0), 1.4)
                image.set_pixel(x, y, Color(1, 1, 1, alpha))
        _soft_texture = ImageTexture.create_from_image(image)
    return _soft_texture

static func spawn(parent: Node3D, kind: String, position: Vector3,
        continuous: bool = false, view: String = "close", level: String = "") -> Node3D:
    if not is_instance_valid(parent) or not parent.is_inside_tree() or not PRESETS.has(kind):
        return null
    if level.is_empty():
        level = quality()
    if not DENSITY.has(level) or level == "off":
        return null
    var active := 0
    var total := 0
    for child in parent.get_children():
        if child.has_meta("ragnarok_vfx_count") and not child.is_queued_for_deletion():
            active += 1
            total += int(child.get_meta("ragnarok_vfx_count"))
    if active >= MAX_EMITTERS or total >= MAX_PARTICLES:
        return null
    var p: Array = PRESETS[kind]
    var factor: float = float(DENSITY[level]) * (0.35 if view == "strategic" else 1.0)
    var count := mini(MAX_PARTICLES - total, maxi(1, roundi(float(p[0]) * factor)))
    var cpu := CPUParticles3D.new()
    cpu.emitting = false
    cpu.amount = count
    cpu.lifetime = float(p[1])
    cpu.one_shot = not continuous
    cpu.explosiveness = 0.82 if not continuous else 0.0
    cpu.randomness = 0.25
    cpu.local_coords = false
    cpu.direction = Vector3.UP
    match str(p[8]):
        "down": cpu.direction = Vector3(0.15, -1, 0).normalized()
        "wind": cpu.direction = Vector3(1, 0.1, 0).normalized()
        "flat": cpu.direction = Vector3(1, 0, 0)
    cpu.spread = float(p[7])
    cpu.gravity = Vector3(0, float(p[6]), 0)
    cpu.initial_velocity_min = float(p[4])
    cpu.initial_velocity_max = float(p[5])
    cpu.scale_amount_min = 0.65
    cpu.scale_amount_max = 1.25
    cpu.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    cpu.emission_box_extents = Vector3(0.2, 0.08, 0.2)
    if continuous:
        if kind in ["snow", "blizzard", "rain", "wind", "embers", "aurora"]:
            cpu.emission_box_extents = Vector3(10, 2, 8)
        elif kind in ["fog", "water_mist", "curse_fog"]:
            cpu.emission_box_extents = Vector3(5, 0.25, 4)
        else:
            cpu.emission_box_extents = Vector3(0.6, 0.1, 0.6)
    var ramp := Gradient.new()
    ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.65, 1.0])
    var tint: Color = p[2]
    ramp.colors = PackedColorArray([Color(tint, 0.0), tint, Color(tint, 0.65), Color(tint, 0.0)])
    cpu.color_ramp = ramp
    var mesh: PrimitiveMesh
    var solid := kind in ["wood_chips", "stone_chips", "ice_shards", "bridge_collapse"]
    var size: Vector2 = p[3]
    if solid:
        var chip := BoxMesh.new()
        chip.size = Vector3(size.x, size.y, size.x * 0.45)
        mesh = chip
        cpu.angular_velocity_min = -100.0
        cpu.angular_velocity_max = 100.0
    else:
        var quad := QuadMesh.new()
        quad.size = size
        mesh = quad
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.vertex_color_use_as_albedo = true
    if not solid:
        material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        material.albedo_texture = _texture()
    else:
        material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
    if bool(p[9]):
        material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    mesh.material = material
    cpu.mesh = mesh
    var emitter: Node3D = cpu
    # Compatibility/headless uses CPU. Convert only on supported GPU renderers.
    if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() in ["forward_plus", "mobile"]:
        var gpu := GPUParticles3D.new()
        gpu.convert_from_particles(cpu)
        gpu.emitting = false
        gpu.visibility_aabb = AABB(Vector3(-25, -25, -25), Vector3(50, 50, 50))
        cpu.free()
        emitter = gpu
    emitter.name = "VFX_" + kind
    emitter.set_meta("ragnarok_vfx_count", count)
    parent.add_child(emitter)
    emitter.position = position
    emitter.set("emitting", true)
    if not continuous and level in ["high", "ultra"] and view != "strategic" and kind in ["lightning", "hammer_shock", "healing", "teleport", "bifrost", "fire"]:
        var lights := 0
        for child in parent.get_children():
            if child.has_meta("ragnarok_vfx_light") and not child.is_queued_for_deletion():
                lights += 1
        if lights < MAX_BURST_LIGHTS:
            emitter.set_meta("ragnarok_vfx_light", true)
            var light := OmniLight3D.new()
            light.light_color = tint
            light.light_energy = 1.0 if level == "high" else 1.6
            light.omni_range = 3.0
            light.shadow_enabled = false
            emitter.add_child(light)
            emitter.create_tween().tween_property(light, "light_energy", 0.0, minf(float(p[1]), 0.8))
    if not continuous:
        # Scene-owned timer: frees even when GPU finished is delayed/offscreen.
        var timer := Timer.new()
        timer.one_shot = true
        emitter.add_child(timer)
        timer.timeout.connect(emitter.queue_free)
        timer.start(float(p[1]) * 2.0 + 0.25)
    return emitter

static func atmosphere(world: Node3D, kind: String) -> void:
    var pos := Vector3(0, 4, 0)
    if kind == "rain":
        pos.y = 7.0
    elif kind in ["fog", "water_mist", "curse_fog"]:
        pos.y = 0.35
    spawn(world, kind, pos, true)

static func impact(world: Node3D, pos: Vector3, terrain: String, label: String, outcome: String) -> void:
    spawn(world, "sparks", pos)
    var ground := "dust"
    match terrain:
        "lodowiec": ground = "snow_step"
        "rzeka": ground = "water_splash"
        "wzgorza": ground = "stone_chips"
    spawn(world, ground, pos - Vector3(0, 0.8, 0))
    # Character accent, not an assertion that a special ability was activated.
    if label == "Thor":
        spawn(world, "lightning", pos)
        spawn(world, "hammer_shock", pos - Vector3(0, 0.8, 0))
    # No wound effect for retreats/draws or attacker defeat.
    if outcome == "BP":
        spawn(world, "wounds", pos)

static func deity_aura(world: Node3D, label: String, pos: Vector3, view: String = "close") -> void:
    if DEITY_AURAS.has(label):
        event(world, str(DEITY_AURAS[label]), pos, view)

static func event(world: Node3D, kind: String, pos: Vector3, view: String = "close") -> void:
    # Called by rules/integration only after an authoritative event.
    spawn(world, kind, pos, false, view)
    match kind:
        "forest_fire": spawn(world, "smoke", pos, false, view); spawn(world, "embers", pos, false, view)
        "bridge_collapse": spawn(world, "dust", pos, false, view); spawn(world, "bifrost", pos, false, view)
        "hammer_shock": spawn(world, "stone_chips", pos, false, view); spawn(world, "lightning", pos, false, view)
        "frozen_river": spawn(world, "ice_shards", pos, false, view)
        "frey_storm": spawn(world, "lightning", pos, false, view)

static func animate(model: Node, names: Array[String]) -> bool:
    var players := model.find_children("*","AnimationPlayer",true,false)
    for player in players:
        for clip in names:
            if player.has_animation(clip):
                player.play(clip,0.2)
                return true
    return false
