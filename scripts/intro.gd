extends Control
const PAGES = ["W zaczątkach świata za czasów Ymira\nNi piasku, ni morza, ni chłodnych bałwanów,\nNie było ziemi i nie było niebios,\nNi traw nie było — lecz czeluść otchłani.","Na północy panował lodowy Niflheim, na południu płonął Muspellheim. Z topniejącego lodu narodził się Ymir, ojciec lodowych gigantów, oraz krowa Aundumla.","Odyn, Wili i We stworzyli świat z ciała Ymira. Z jego kości powstały góry, z krwi morza, a z czaszki niebo.","Bogowie wznieśli Asgard i połączyli go z ziemią Tęczowym Mostem. Nad światem rozpostarł konary Yggdrasil, Drzewo Życia.","Loki, przykuty do skały, czekał na nadejście ostatniej bitwy. Jego potomstwo — Hela, Fenris i Jormungandr — zwiastowało zagładę.","Nadchodzi Ragnarök. Surtur prowadzi płomiennych gigantów, Thrym lodowych. Loki zrywa kajdany. Rozpoczyna się bitwa o los świata."]
const HEADINGS = ["GINNUNGAGAP","NARODZINY YMIRA","STWORZENIE ŚWIATA","ASGARD","LOKI","RAGNARÖK"]
const TIMES = [10.0,12.0,13.0,15.0,12.0,13.0]
const Factory = preload("res://scripts/character_factory.gd")
const FX = preload("res://scripts/cinematic_fx.gd")
var narration: AudioStreamPlayer
var page := 0
var elapsed := 0.0
var stage: Node3D
var camera: Camera3D
var caption: Label
var heading: Label
var actors: Array[Node3D] = []
var sparks: Array[Node3D] = []
var fade: ColorRect
var transitioning := false
# Each shot has its own framing and gentle dolly, rather than a full orbit.
const CAMERA_START = [
    Vector3(3.0,6.0,-19.0), Vector3(-3.0,5.5,-17.5),
    Vector3(-3.5,4.0,-12.5), Vector3(-7.0,7.0,-17.0),
    Vector3(-2.0,3.8,-11.5), Vector3(-3.0,7.0,-19.0)]
const CAMERA_END = [
    Vector3(-2.0,5.0,-16.0), Vector3(1.0,5.0,-14.5),
    Vector3(1.5,3.4,-10.0), Vector3(-3.0,6.0,-15.0),
    Vector3(1.0,3.3,-9.5), Vector3(1.0,6.2,-16.0)]
const CAMERA_TARGET = [
    Vector3(0,0.5,0), Vector3(0,3.7,0),
    Vector3(0,1.8,0), Vector3(0,3.1,-1.5),
    Vector3(0,1.6,0), Vector3(0,2.7,0)]
func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    # Opaque backing also covers any frame before the 3D viewport is ready.
    var backing := ColorRect.new()
    add_child(backing)
    backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backing.color = Color.BLACK
    backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var view := SubViewportContainer.new()
    add_child(view)
    view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    view.stretch = true
    var vp := SubViewport.new()
    vp.size = Vector2i(1440,900)
    vp.own_world_3d = true
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
    view.add_child(vp)
    stage = Node3D.new()
    vp.add_child(stage)
    narration = AudioStreamPlayer.new()
    add_child(narration)
    var overlay := ColorRect.new()
    add_child(overlay)
    overlay.color = Color(0.02,0.03,0.06,0.8)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    overlay.offset_top = -220
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    heading = Label.new()
    add_child(heading)
    heading.position = Vector2(40,35)
    heading.add_theme_font_size_override("font_size",42)
    caption = Label.new()
    add_child(caption)
    caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    caption.offset_top = -200
    caption.offset_left = 45
    caption.offset_right = -45
    caption.offset_bottom = -25
    caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    caption.add_theme_font_size_override("font_size",25)
    var skip := Button.new()
    add_child(skip)
    skip.text = "Pomiń intro (Esc)"
    skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    skip.offset_left = -230
    skip.offset_right = -20
    skip.offset_top = 25
    skip.offset_bottom = 75
    skip.pressed.connect(queue_free)
    fade = ColorRect.new()
    add_child(fade)
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade.color = Color.BLACK
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _scene()
    _fade_in()
func _actor(label: String, team: int, pos: Vector3, factor: float = 1.0) -> void:
    var model := Factory.make_character(label,team)
    stage.add_child(model)
    model.position = pos
    model.scale = Vector3.ONE*factor
    actors.append(model)
    FX.animate(model,["walk","Walk","idle","Idle"])
func _scene() -> void:
    for child in stage.get_children():
        stage.remove_child(child)
        child.queue_free()
    actors.clear()
    sparks.clear()
    elapsed = 0.0
    heading.text = HEADINGS[page]
    caption.text = PAGES[page]
    narration.stop()
    var base := "res://assets/packs/default/intro/scene_%02d" % (page+1)
    if ResourceLoader.exists(base+".ogg"):
        narration.stream = load(base+".ogg") as AudioStream
        narration.play()
    camera = Camera3D.new()
    stage.add_child(camera)
    camera.current = true
    camera.fov = 52.0
    camera.near = 0.1
    camera.far = 100.0
    var light := DirectionalLight3D.new()
    stage.add_child(light)
    light.rotation_degrees = Vector3(-40,-35,0)
    light.light_energy = 1.6
    light.shadow_enabled = true
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("#10192b")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("#8794bd")
    env.environment.ambient_light_energy = 0.6
    stage.add_child(env)
    env.environment.fog_enabled = true
    env.environment.fog_light_color = Color("#8794bd")
    env.environment.fog_density = 0.025
    if page <= 1 or page == 5:
        FX.atmosphere(stage,"snow")
        FX.atmosphere(stage,"embers")
    if page <= 1:
        for i in range(24):
            var x := -7.0 if i<12 else 7.0
            var pos := Vector3(x+sin(i*2.0)*2,cos(i*3.0)*2,float(i%6)-3)
            var block := Node3D.new()
            stage.add_child(block)
            block.position = pos
            Factory.box(block,Vector3.ZERO,Vector3(0.8,1.8,0.8),Color("#8fd6ff") if i<12 else Color("#ff6322"))
            sparks.append(block)
        if page == 1:
            _actor("Ymir",1,Vector3.ZERO,2.0)
    else:
        Factory.box(stage,Vector3(0,-0.4,0),Vector3(24,0.8,20),Color("#47533e"))
        match page:
            2:
                for i in range(9):
                    var mountain := Node3D.new()
                    stage.add_child(mountain)
                    mountain.position = Vector3(float(i-4)*2,0,-3)
                    Factory.box(mountain,Vector3(0,1,0),Vector3(1.7,2.0+sin(i)*1.5,1.8),Color("#817c70"))
                    sparks.append(mountain)
                _actor("Odin",0,Vector3(-2,0,1))
                _actor("Wili",0,Vector3(0,0,1))
                _actor("We",0,Vector3(2,0,1))
            3:
                _actor("Yggdrasill",0,Vector3(0,0,-2),2.5)
                for i in range(7):
                    Factory.box(stage,Vector3(float(i-3)*2,1,-5),Vector3(1.6,2,1.6),Color("#c5a45e"))
                    Factory.box(stage,Vector3(float(i-3)*1.3,0.15,3),Vector3(1.3,0.3,2),Color.from_hsv(float(i)/7,0.7,0.9))
            4:
                Factory.box(stage,Vector3(0,1,-1),Vector3(3,2,2),Color("#494650"))
                _actor("Loki",1,Vector3(0,0,1))
                _actor("Fenris",1,Vector3(-3,0,0))
                _actor("Hela",2,Vector3(3,0,0))
            5:
                _actor("Thor",0,Vector3(-5,0,0))
                _actor("Odin",0,Vector3(-5,0,2))
                _actor("Surtur",1,Vector3(5,0,0),1.5)
                _actor("Thrym",1,Vector3(5,0,2),1.5)
                _actor("Loki",1,Vector3(5,0,-2))
    _update_camera()
    _face_actors()

func _update_camera() -> void:
    var t := smoothstep(0.0, 1.0, clampf(elapsed / float(TIMES[page]),0.0,1.0))
    camera.position = CAMERA_START[page].lerp(CAMERA_END[page],t)
    camera.look_at(CAMERA_TARGET[page])

func _face_actors() -> void:
    # Current factory figures and wolves have their faces on the local -Z axis.
    if page == 3:
        return
    for actor in actors:
        var target := Vector3(camera.position.x, actor.position.y, camera.position.z)
        if actor.position.distance_squared_to(target) > 0.001:
            actor.look_at(target,Vector3.UP)

func _fade_in() -> void:
    transitioning = true
    fade.color.a = 1.0
    var tween := create_tween()
    tween.tween_property(fade,"color:a",0.0,0.6)
    await tween.finished
    transitioning = false

func _next_page() -> void:
    transitioning = true
    var tween := create_tween()
    tween.tween_property(fade,"color:a",1.0,0.45)
    await tween.finished
    if page + 1 >= PAGES.size():
        set_process(false)
        queue_free()
        return
    page += 1
    _scene()
    _fade_in()
func _process(delta: float) -> void:
    if transitioning:
        return
    elapsed += delta
    _update_camera()
    for i in range(sparks.size()):
        var obj := sparks[i]
        if page <= 1:
            obj.rotation.y += delta*0.6
            obj.position.y += sin(elapsed*2+i)*delta*0.4
        elif page == 2:
            obj.scale.y = clampf(elapsed*0.4,0.05,1.0)
    for actor in actors:
        if page == 1:
            actor.scale = Vector3.ONE*clampf(elapsed*0.35,0.05,2.0)
        elif page == 5:
            actor.position.x = move_toward(actor.position.x,0,delta*0.35)
    _face_actors()
    if elapsed >= TIMES[page] and not narration.playing:
        _next_page()
func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        queue_free()
