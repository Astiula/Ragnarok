extends SceneTree
const FX = preload("res://scripts/cinematic_fx.gd")
func _initialize() -> void:
    call_deferred("_test")
func _test() -> void:
    var world := Node3D.new()
    root.add_child(world)
    assert(FX.spawn(world, "unknown", Vector3.ZERO, false, "close", "ultra") == null)
    assert(FX.spawn(world, "rain", Vector3.ZERO, false, "close", "off") == null)
    for key in FX.PRESETS:
        var emitter := FX.spawn(world, key, Vector3.ZERO, false, "close", "low")
        assert(emitter != null, key)
        assert(emitter.get_meta("ragnarok_vfx_count") > 0)
        assert(emitter.get_child_count() == 1)
        world.remove_child(emitter)
        emitter.free()
    var low := FX.spawn(world, "rain", Vector3.ZERO, true, "close", "low")
    var high := FX.spawn(world, "rain", Vector3.ZERO, true, "close", "ultra")
    var far := FX.spawn(world, "rain", Vector3.ZERO, true, "strategic", "ultra")
    assert(low.get_meta("ragnarok_vfx_count") < high.get_meta("ragnarok_vfx_count"))
    assert(far.get_meta("ragnarok_vfx_count") < high.get_meta("ragnarok_vfx_count"))
    for i in range(40):
        FX.spawn(world, "rain", Vector3.ZERO, true, "close", "ultra")
    var total := 0
    for child in world.get_children():
        total += int(child.get_meta("ragnarok_vfx_count"))
    assert(total <= FX.MAX_PARTICLES)
    assert(world.get_child_count() <= FX.MAX_EMITTERS)
    world.free()
    print("VFX_SMOKE_PASS: ", FX.PRESETS.size(), " presets")
    quit()
