extends Control
const PAGES = ["W zaczątkach świata za czasów Ymira\nNi piasku, ni morza, ni chłodnych bałwanów,\nNie było ziemi i nie było niebios,\nNi traw nie było — lecz czeluść otchłani.","Na północy panował lodowy Niflheim, na południu płonął Muspellheim. Z topniejącego lodu narodził się Ymir, ojciec lodowych gigantów, oraz krowa Aundumla.","Odyn, Wili i We stworzyli świat z ciała Ymira. Z jego kości powstały góry, z krwi morza, a z czaszki niebo.","Bogowie wznieśli Asgard i połączyli go z ziemią Tęczowym Mostem. Nad światem rozpostarł konary Yggdrasil, Drzewo Życia.","Loki, przykuty do skały, czekał na nadejście ostatniej bitwy. Jego potomstwo — Hela, Fenris i Jormungandr — zwiastowało zagładę.","Nadchodzi Ragnarök. Surtur prowadzi płomiennych gigantów, Thrym lodowych. Loki zrywa kajdany. Rozpoczyna się bitwa o los świata."]
const HEADINGS = ["GINNUNGAGAP","NARODZINY YMIRA","STWORZENIE ŚWIATA","ASGARD","LOKI","RAGNARÖK"]
const LOKI_PRISON := "res://assets/packs/default/landmarks/loki_prison/loki_prison.tscn"
const TIMES = [10.0,12.0,13.0,15.0,12.0,13.0]
const Factory = preload("res://scripts/character_factory.gd")
const FX = preload("res://scripts/cinematic_fx.gd")
const LokiScene = preload("res://scripts/intro_loki.gd")
const LOKI_SHOTS = [0.0, 3.0, 5.5, 9.0]
const LOKI_SHOT_NAMES = ["Wejście między skały", "Dłonie i ława", "Twarz Lokiego", "Więzienie wśród drzew"]
var narration: AudioStreamPlayer
var page := 0
var elapsed := 0.0
var stage: Node3D
var camera: Camera3D
var caption: Label
var heading: Label
var actors: Array[Node3D] = []
var sparks: Array[Node3D] = []
var review_mode := false
var review_paused := false
var review_controls: HBoxContainer
var review_status: Label
var review_toggle: Button
var loki_set: Node3D
var caption_backdrop: ColorRect
func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var view := SubViewportContainer.new()
    add_child(view)
    view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    view.stretch = true
    var vp := SubViewport.new()
    vp.size = Vector2i(1440,900)
    vp.own_world_3d = true
    view.add_child(vp)
    stage = Node3D.new()
    vp.add_child(stage)
    narration = AudioStreamPlayer.new()
    add_child(narration)
    var overlay := ColorRect.new()
    caption_backdrop = overlay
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
    _build_review_controls()
    _scene()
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
    loki_set = null
    elapsed = 0.0
    caption_backdrop.offset_top = -155 if page == 4 else -220
    caption.offset_top = -140 if page == 4 else -200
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
                loki_set = LokiScene.build(stage, LOKI_PRISON)
                light.rotation_degrees = Vector3(-32, 38, 0)
                light.light_color = Color("#a6c4df")
                light.light_energy = 0.9
                env.environment.background_color = Color("#101b20")
                env.environment.ambient_light_color = Color("#90a9bc")
                env.environment.ambient_light_energy = 0.38
                env.environment.fog_light_color = Color("#667b81")
                env.environment.fog_density = 0.035
            5:
                _actor("Thor",0,Vector3(-5,0,0))
                _actor("Odin",0,Vector3(-5,0,2))
                _actor("Surtur",1,Vector3(5,0,0),1.5)
                _actor("Thrym",1,Vector3(5,0,2),1.5)
                _actor("Loki",1,Vector3(5,0,-2))
    _update_camera()
    _sync_review()
    modulate.a = 0.0
    create_tween().tween_property(self,"modulate:a",1.0,0.8)
func _update_camera() -> void:
    if camera == null or not is_instance_valid(camera):
        return
    if page == 4:
        LokiScene.frame_camera(camera, elapsed)
        return
    camera.fov = 75.0
    var angle := 0.25 + elapsed * 0.035
    camera.position = Vector3(sin(angle) * 12, 5.5, cos(angle) * 12)
    camera.look_at(Vector3(0, 1.5, 0))

func _process(delta: float) -> void:
    if review_mode and review_paused:
        return
    elapsed += delta
    _update_camera()
    if review_mode:
        _update_review_status()
    for i in range(sparks.size()):
        var obj := sparks[i]
        if page <= 1:
            obj.rotation.y += delta*0.6
            obj.position.y += sin(elapsed*2+i)*delta*0.4
        elif page == 2:
            obj.scale.y = clampf(elapsed*0.4,0.05,1.0)
    for actor in actors:
        actor.rotation.y += delta*0.15
        if page == 1:
            actor.scale = Vector3.ONE*clampf(elapsed*0.35,0.05,2.0)
        elif page == 5:
            actor.position.x = move_toward(actor.position.x,0,delta*0.35)
    if elapsed >= TIMES[page] and not narration.playing:
        if review_mode:
            elapsed = TIMES[page]
            _set_review_paused(true)
            return
        page += 1
        if page >= PAGES.size():
            set_process(false)
            queue_free()
        else:
            _scene()
func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        queue_free()

# Review mode is opt-in. Normal playback and Esc/Pomiń remain unchanged.
func _build_review_controls() -> void:
    review_toggle = Button.new()
    review_toggle.text = "Przegląd fragmentów"
    add_child(review_toggle)
    review_toggle.position = Vector2(40, 100)
    review_toggle.pressed.connect(_toggle_review)
    review_controls = HBoxContainer.new()
    add_child(review_controls)
    review_controls.position = Vector2(40, 148)
    review_controls.add_theme_constant_override("separation", 8)
    _review_button("◀ Fragment", func(): _review_page(-1))
    _review_button("Fragment ▶", func(): _review_page(1))
    _review_button("◀ Ujęcie", func(): _review_shot(-1))
    _review_button("Ujęcie ▶", func(): _review_shot(1))
    _review_button("Odtwórz / pauza", func(): _set_review_paused(not review_paused))
    _review_button("Od początku", _replay_fragment)
    review_status = Label.new()
    add_child(review_status)
    review_status.position = Vector2(40, 194)
    review_status.add_theme_font_size_override("font_size", 21)
    _sync_review()

func _review_button(label: String, action: Callable) -> void:
    var button := Button.new()
    button.text = label
    review_controls.add_child(button)
    button.pressed.connect(action)

func _toggle_review() -> void:
    review_mode = not review_mode
    _set_review_paused(review_mode)

func _set_review_paused(value: bool) -> void:
    review_paused = value if review_mode else false
    narration.stream_paused = review_paused
    _sync_review()

func _sync_review() -> void:
    if review_controls == null:
        return
    review_controls.visible = review_mode
    review_status.visible = review_mode
    review_toggle.text = "Zakończ przegląd" if review_mode else "Przegląd fragmentów"
    narration.stream_paused = review_mode and review_paused
    _update_review_status()

func _shot_index() -> int:
    var index := 0
    for i in range(LOKI_SHOTS.size()):
        if elapsed >= LOKI_SHOTS[i]:
            index = i
    return index

func _update_review_status() -> void:
    if review_status == null or not review_mode:
        return
    var shot := "Kamera sceny"
    if page == 4:
        shot = "%d/4 — %s" % [_shot_index() + 1, LOKI_SHOT_NAMES[_shot_index()]]
    review_status.text = "Fragment %d/6 · %s · %.1f s%s" % [page + 1, shot, elapsed, " · PAUZA" if review_paused else ""]

func _review_page(direction: int) -> void:
    if not review_mode:
        return
    page = clampi(page + direction, 0, PAGES.size() - 1)
    review_paused = true
    _scene()

func _review_shot(direction: int) -> void:
    if not review_mode or page != 4:
        return
    var index := clampi(_shot_index() + direction, 0, LOKI_SHOTS.size() - 1)
    elapsed = LOKI_SHOTS[index] + 0.1
    _set_review_paused(true)
    if narration.playing and narration.stream != null:
        narration.seek(minf(elapsed, narration.stream.get_length()))
        narration.stream_paused = true
    _update_camera()
    _update_review_status()

func _replay_fragment() -> void:
    if not review_mode:
        return
    review_paused = false
    _scene()
