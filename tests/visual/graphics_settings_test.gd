extends SceneTree
const G = preload("res://scripts/graphics_settings.gd")
func _initialize() -> void:
    for key in G.PRESETS:
        assert(G.sanitize(G.profile(key)) == G.profile(key))
    var invalid := G.sanitize({"preset": "unknown", "scale": -100, "lod": 0, "particles": "wrong", "fps": -1, "aa": 999})
    assert(invalid["scale"] == 1.0 and invalid["lod"] == 1.0)
    assert(invalid["fps"] == 60 and invalid["particles"] == "high")
    var world := Node3D.new()
    var mesh := MeshInstance3D.new()
    mesh.visibility_range_end = 10.0
    world.add_child(mesh)
    var light := DirectionalLight3D.new()
    light.shadow_enabled = true
    world.add_child(light)
    G.apply_world(world, G.profile("low"))
    assert(is_equal_approx(mesh.visibility_range_end, 6.0))
    assert(not light.shadow_enabled)
    G.apply_world(world, G.profile("ultra"))
    G.apply_world(world, G.profile("ultra"))
    assert(is_equal_approx(mesh.visibility_range_end, 12.5))
    assert(light.shadow_enabled)
    world.free()
    print("GRAPHICS_SETTINGS_PASS")
    quit()
