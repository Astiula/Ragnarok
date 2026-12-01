extends Control
signal finished
const Factory = preload("res://scripts/character_factory.gd")
const Audio = preload("res://scripts/audio_factory.gd")
const FX = preload("res://scripts/cinematic_fx.gd")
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
    cam.make_current()
    var listener := AudioListener3D.new()
    cam.add_child(listener)
    listener.make_current()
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
    var terrain: String = str(a.get("terrain","rownina"))
    var ground := Color("#655d4d")
    match terrain:
        "las": ground = Color("#354c30")
        "lodowiec": ground = Color("#b4dce8")
        "rzeka": ground = Color("#456e86")
        "wzgorza": ground = Color("#82745a")
        "most": ground = Color("#987248")
    Factory.box(world, Vector3(0,-0.2,0), Vector3(18,0.4,14), ground)
    for i in range(12):
        var x := -7.0 + float(i%6)*2.8
        var z := -4.0 if i<6 else 4.0
        if terrain == "las":
            Factory.box(world,Vector3(x,1.5,z),Vector3(0.35,3,0.35),Color("#49382a"))
            Factory.box(world,Vector3(x,3,z),Vector3(1.7,2,1.7),Color("#28452e"))
        elif terrain in ["lodowiec","wzgorza"]:
            Factory.box(world,Vector3(x,0.35,z),Vector3(1.5,0.7,1.5),ground.lightened(0.15))
    if terrain == "lodowiec":
        FX.atmosphere(world,"snow")
    var left: Node3D = Factory.make_character(str(a.label), int(a.team))
    var right: Node3D = Factory.make_character(str(d.label), int(d.team))
    world.add_child(left)
    world.add_child(right)
    FX.animate(left,["idle","Idle"])
    FX.animate(right,["idle","Idle"])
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
    var die := Node3D.new()
    world.add_child(die)
    die.position = Vector3(0,2,0)
    Factory.box(die,Vector3.ZERO,Vector3(0.65,0.65,0.65),Color("#e4d7b6"))
    var faces := [Vector3.UP,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.DOWN]
    for face in range(6):
        var label := Label3D.new()
        die.add_child(label)
        label.text = str(face+1)
        label.font_size = 100
        label.pixel_size = 0.004
        label.position = faces[face]*0.335
        var up := Vector3.FORWARD if absf(faces[face].y)>0.9 else Vector3.UP
        label.look_at_from_position(label.global_position,label.global_position+faces[face],up,true)
    var roll := int(a.get("roll",1))
    var result_label := Label.new()
    result_label.position = Vector2(35,75)
    result_label.text = "K6: " + str(roll) + " | " + str(a.get("result",""))
    result_label.hide()
    add_child(result_label)
    var dice_cam := cam.transform
    cam.position = Vector3(0,3.8,4)
    cam.look_at(Vector3(0,0.5,0))
    t.tween_property(die,"rotation",Vector3(TAU*2.2,TAU*1.7,TAU),0.7)
    t.parallel().tween_property(die,"position:y",0.5,0.7)
    t.tween_callback(func(): Audio.spatial(world,"dice",die.position))
    t.tween_property(die,"position:y",0.85,0.14)
    t.tween_property(die,"position:y",0.33,0.2)
    var face_basis := Basis(Quaternion(faces[clampi(roll,1,6)-1],Vector3.UP))
    t.parallel().tween_property(die,"basis",face_basis,0.2)
    t.tween_callback(result_label.show)
    t.tween_interval(0.8)
    t.tween_callback(func(): die.hide(); cam.transform = dice_cam)
    if settings.get("battle_view","fpp") == "fpp":
        left.position.x = -4.0
        left.visible = false
        t.tween_callback(func(): cam.position = Vector3(-4,1.8,0); cam.look_at(Vector3(2,1.4,0)))
        for i in range(4):
            t.tween_callback(func(): Audio.spatial(world,"step",cam.position-Vector3(0,1.5,0)))
            t.tween_property(cam,"position",Vector3(-4.0+float(i+1)*0.5,1.8+0.04*(-1 if i%2==0 else 1),0),0.32)
        t.tween_callback(func(): left.position.x = -2; left.visible = true)
        var target := Transform3D(Basis.IDENTITY,Vector3(-6,6,6)).looking_at(Vector3(0,1.1,0))
        t.tween_property(cam,"transform",target,1.2).set_trans(Tween.TRANS_SINE)
    t.tween_callback(func(): FX.animate(left,["walk","Walk"]))
    t.tween_property(left,"position:x",-0.65,0.65)
    t.tween_callback(func(): FX.animate(left,["attack","Attack"]))
    t.tween_callback(func(): Audio.spatial(world,"impact",Vector3(0,1,0)))
    t.tween_property(left,"rotation:z",-0.22,0.18)
    t.tween_property(left,"rotation:z",0.0,0.22)
    if settings.get("camera_shake", true) and str(a.label) == "Thor":
        var original := cam.position
        for i in range(8):
            t.tween_property(cam, "position", original + Vector3(0, 0.08 * (-1 if i % 2 == 0 else 1), 0.04), 0.035)
        t.tween_property(cam, "position", original, 0.06)
    var outcome := str(a.get("result","BP" if victory else "DRAW"))
    if outcome == "BP":
        t.tween_property(right,"rotation:z",-1.35,0.65)
    elif outcome == "AP":
        t.tween_property(left,"rotation:z",1.35,0.65)
    elif outcome == "AU":
        t.tween_property(left,"position:x",-4.0,0.7)
    elif outcome == "BU":
        t.tween_property(right,"position:x",4.0,0.7)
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
