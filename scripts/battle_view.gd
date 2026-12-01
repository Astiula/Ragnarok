extends Control
signal finished
const Factory = preload("res://scripts/character_factory.gd")
var closed := false
func play(a: Dictionary, d: Dictionary, victory: bool) -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var bg := ColorRect.new()
    bg.color = Color("#101923")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var view := SubViewportContainer.new()
    view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    view.stretch = true
    add_child(view)
    var vp := SubViewport.new()
    vp.size = Vector2i(1440,900)
    vp.own_world_3d = true
    view.add_child(vp)
    var world := Node3D.new()
    vp.add_child(world)
    var cam := Camera3D.new()
    world.add_child(cam)
    cam.position = Vector3(0,4.4,8)
    cam.look_at(Vector3(0,1.3,0))
    cam.current = true
    var settings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://settings/defaults.json"))
    if settings.get("battle_view", "fpp") == "fpp":
        cam.position = Vector3(-2.0, 1.8, 0.0)
        cam.look_at(Vector3(2.0, 1.4, 0.0))
    var light := DirectionalLight3D.new()
    world.add_child(light)
    light.rotation_degrees = Vector3(-45,-35,0)
    light.light_energy = 1.5
    light.shadow_enabled = true
    var fill := OmniLight3D.new()
    world.add_child(fill)
    fill.position = Vector3(0,4,3)
    fill.omni_range = 15
    fill.light_energy = 2
    Factory.box(world, Vector3(0,-0.2,0), Vector3(18,0.4,14), Color("#655d4d"))
    var left: Node3D = Factory.make_character(str(a.label), int(a.team))
    var right: Node3D = Factory.make_character(str(d.label), int(d.team))
    world.add_child(left)
    world.add_child(right)
    left.position.x = -2
    right.position.x = 2
    left.rotation.y = -PI/2
    right.rotation.y = PI/2
    var title := Label.new()
    title.text = str(a.label) + "  kontra  " + str(d.label)
    title.position = Vector2(35,25)
    title.add_theme_font_size_override("font_size",32)
    add_child(title)
    var skip := Button.new()
    skip.text = "Pomiń walkę"
    skip.position = Vector2(1180,25)
    skip.custom_minimum_size = Vector2(220,50)
    add_child(skip)
    skip.pressed.connect(_finish)
    var t := create_tween()
    t.tween_property(left,"position:x",-0.65,0.65)
    t.tween_property(left,"rotation:z",-0.22,0.18)
    t.tween_property(left,"rotation:z",0.0,0.22)
    if settings.get("camera_shake", true) and str(a.label) == "Thor":
        var original := cam.position
        for i in range(8):
            t.tween_property(cam, "position", original + Vector3(0, 0.08 * (-1 if i % 2 == 0 else 1), 0.04), 0.035)
        t.tween_property(cam, "position", original, 0.06)
    if victory:
        t.tween_property(right,"rotation:z",-1.35,0.65)
    else:
        t.tween_property(right,"position:x",2.5,0.35)
        t.tween_property(left,"position:x",-2.0,0.45)
    t.tween_interval(0.7)
    t.tween_callback(_finish)
func _finish() -> void:
    if closed:
        return
    closed = true
    finished.emit()
    queue_free()
