extends Control

const HEADINGS = ["GINNUNGAGAP","NARODZINY YMIRA","STWORZENIE ŚWIATA","ASGARD","LOKI","RAGNARÖK"]
const LOKI_PRISON := "res://assets/packs/default/landmarks/loki_prison/loki_prison.tscn"
const TIMES = [20.0,16.0,20.0,24.0,20.0,20.0]
const Factory = preload("res://scripts/character_factory.gd")
const LokiScene = preload("res://scripts/intro_loki.gd")
const Story = preload("res://scripts/intro_story.gd")
const Sound = preload("res://scripts/intro_sound.gd")
const SHOT_STARTS = Story.STARTS
var narration: AudioStreamPlayer
var page := 0
var elapsed := 0.0
var stage: Node3D
var camera: Camera3D
var caption: Label
var heading: Label
var review_mode := false
var review_paused := false
var review_controls: HBoxContainer
var review_status: Label
var review_toggle: Button
var loki_set: Node3D
var shot_root: Node3D
var active_shot := -1
var scene_light: DirectionalLight3D
var scene_environment: Environment
var sfx: AudioStreamPlayer
var final_title: TextureRect
var intro_sky: Sky
var caption_backdrop: ColorRect
const SHOT_CAPTIONS = [
    [
        "Przed narodzinami świata istniała otchłań Ginnungagap.",
        "Z Niflheimu ku otchłani płynęły lodowate wody Élivágar.",
        "Z Muspelheimu nadciągał żar zdolny roztopić pradawny lód.",
        "Gdy spotkały się mróz i żar, w topniejącym lodzie przebudziło się życie.",
    ],
    [
        "Z odwilży wyłonił się Ymir, najdawniejszy z olbrzymów.",
        "Od Ymira wywodził się ród olbrzymów mrozu.",
        "Mleko pierwotnej krowy Audhumli podtrzymywało życie Ymira.",
        "Liżąc słony lód, Audhumla odsłoniła Búriego, przodka bogów.",
    ],
    [
        "Wnukowie Búriego — Odyn, Wili i We — położyli kres życiu Ymira.",
        "Kości pokonanego olbrzyma dały początek górom.",
        "Z ciała Ymira bogowie ukształtowali ziemię.",
        "Krew dała początek wodom, a czaszka stała się sklepieniem nieba.",
    ],
    [
        "Asowie obrali Asgard za swoją siedzibę.",
        "Bifröst otworzył drogę między światem ludzi a siedzibą bogów.",
        "W Walhalli Einherjar przygotowywali się na ostatnią bitwę.",
        "Yggdrasil, drzewo świata, rozpościerał konary nad dziewięcioma krainami.",
    ],
    [
        "Po śmierci Baldra bogowie uwięzili Lokiego.",
        "Skrępowany Loki nie mógł uciec przed swym losem.",
        "W pradawnej opowieści Sigyn chroniła go przed jadem węża.",
        "Więzy pękają. Fenrir i Jörmungandr, potomstwo Lokiego, zwiastują zagładę.",
    ],
    [
        "Brzmi Gjallarhorn Heimdalla. Wojownicy Odyna stają do walki.",
        "Thrym gromadzi olbrzymów mrozu. Z północy nadciąga jego armia.",
        "Surtr niesie z Muspelheimu ogień, który strawi dawny świat.",
        "Nadchodzi Ragnarök. Bogowie stają do walki z losem, a za kresem świata czeka nowy początek.",
    ],
]
func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var cover := ColorRect.new()
    cover.color = Color.BLACK
    add_child(cover)
    cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var view := SubViewportContainer.new()
    add_child(view)
    view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    view.stretch = true
    var vp := SubViewport.new()
    vp.size = Vector2i(1440,900)
    if Story.VFX.volumetric():
        var quality := Story.VFX.quality()
        # Preserve the output/UI resolution. Render only the 3D image at reduced scale.
        vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
        vp.scaling_3d_scale = 0.67
        vp.msaa_3d = Viewport.MSAA_DISABLED
        vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
        match quality:
            "ultra":
                RenderingServer.environment_set_volumetric_fog_volume_size(160,80)
                vp.scaling_3d_scale = 1.0
                vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
            "high":
                RenderingServer.environment_set_volumetric_fog_volume_size(128,64)
                vp.scaling_3d_scale = 0.77
            "balanced":
                RenderingServer.environment_set_volumetric_fog_volume_size(112,56)
                vp.scaling_3d_scale = 0.70
            _:
                RenderingServer.environment_set_volumetric_fog_volume_size(96,48)
        RenderingServer.environment_set_volumetric_fog_filter_active(true)
        print("INTRO_PROFILE ",quality," scale=",vp.scaling_3d_scale)
    vp.own_world_3d = true
    view.add_child(vp)
    stage = Node3D.new()
    vp.add_child(stage)
    narration = AudioStreamPlayer.new()
    add_child(narration)
    sfx = AudioStreamPlayer.new()
    sfx.volume_db = -15.0
    add_child(sfx)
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
    final_title = TextureRect.new()
    final_title.texture = preload("res://assets/packs/default/intro/ragnarok_wordmark.svg")
    final_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    final_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    var logo_mat := ShaderMaterial.new()
    logo_mat.shader = preload("res://scripts/shaders/intro_wordmark.gdshader")
    final_title.material = logo_mat
    add_child(final_title)
    final_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    final_title.offset_left = 100
    final_title.offset_right = -100
    final_title.offset_top = 150
    final_title.offset_bottom = -220
    final_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    final_title.hide()
    _build_review_controls()
    _scene()
func _scene() -> void:
    for child in stage.get_children():
        stage.remove_child(child)
        child.queue_free()
    shot_root = null
    loki_set = null
    active_shot = -1
    elapsed = 0.0
    final_title.hide()
    caption_backdrop.color = Color(0,0,0,0.82) if page==0 else Color(0.02,0.03,0.06,0.8)
    caption_backdrop.offset_top = -155 if page == 4 else -220
    caption.offset_top = -140 if page == 4 else -200
    heading.text = HEADINGS[page]
    caption.text = SHOT_CAPTIONS[page][0]
    narration.stop()
    narration.stream = null
    var base := "res://assets/packs/default/intro/scene_%02d" % (page+1)
    if ResourceLoader.exists(base+".ogg"):
        narration.stream = load(base+".ogg") as AudioStream
        narration.play()
    sfx.stop()
    camera = Camera3D.new()
    stage.add_child(camera)
    camera.current = true
    camera.near = 0.05
    camera.far = 250.0
    scene_light = DirectionalLight3D.new()
    stage.add_child(scene_light)
    scene_light.shadow_enabled = page!=0
    scene_light.directional_shadow_max_distance = 55.0 if page>=2 else 32.0
    var world_env := WorldEnvironment.new()
    scene_environment = Environment.new()
    world_env.environment = scene_environment
    intro_sky = Story.VFX.make_sky()
    # No sky resource participates in primordial-space lighting.
    if page!=0:
        scene_environment.sky = intro_sky
    scene_environment.background_mode = Environment.BG_SKY if page in [2,3] else Environment.BG_COLOR
    if page==0:
        scene_environment.background_color = Color.BLACK
        scene_environment.background_energy_multiplier = 1.0
    scene_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    scene_environment.fog_enabled = not Story.VFX.volumetric()
    if Story.VFX.volumetric():
        scene_environment.volumetric_fog_enabled = true
        scene_environment.volumetric_fog_density = 0.0 if page<=1 else 0.012
        scene_environment.volumetric_fog_length = 32.0 if page<=1 else 72.0
        scene_environment.volumetric_fog_detail_spread = 1.6
        scene_environment.volumetric_fog_anisotropy = 0.35
        scene_environment.volumetric_fog_ambient_inject = 0.20
        scene_environment.volumetric_fog_gi_inject = 0.0
        scene_environment.volumetric_fog_temporal_reprojection_enabled = true
        scene_environment.volumetric_fog_temporal_reprojection_amount = 0.55 if page<=1 else 0.72
        scene_environment.glow_enabled = true
        scene_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
        # FogVolume must be composited over the black sky, not masked out by it.
        scene_environment.volumetric_fog_sky_affect = 1.0
        var quality := Story.VFX.quality()
        scene_environment.ssao_enabled = page>=2 and quality in ["high","ultra"]
        scene_environment.ssao_intensity = 1.0
        scene_environment.ssr_enabled = page==2 and quality in ["high","ultra"]
        scene_environment.ssr_max_steps = 32
        scene_environment.ssil_enabled = false
        scene_environment.glow_intensity = 0.45
        if page==0:
            scene_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
            scene_environment.glow_enabled = false
            scene_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
            scene_environment.volumetric_fog_ambient_inject = 0.0
            scene_environment.volumetric_fog_emission = Color.BLACK
            scene_environment.volumetric_fog_temporal_reprojection_enabled = false
    stage.add_child(world_env)
    _update_camera()
    _sync_review()
    # Keep the entire intro opaque across cuts; never reveal the gameplay board.
    modulate.a = 1.0

func _load_shot(index: int) -> void:
    if shot_root != null and is_instance_valid(shot_root):
        # The four Loki frames share the same rock and enclosure.
        if page != 4:
            stage.remove_child(shot_root)
            shot_root.queue_free()
            shot_root = null
    active_shot = index
    caption.text = SHOT_CAPTIONS[page][index]
    if shot_root == null:
        shot_root = Story.build(stage,page,index)
        if page == 4:
            loki_set = shot_root
            Factory.box(shot_root,Vector3(0,-0.35,0),Vector3(64,0.7,64),Color("#39463a"))
    scene_light.rotation_degrees = Vector3(-35,-35,0)
    scene_light.light_color = Color("#d7e4f2")
    scene_light.light_energy = 1.4
    scene_environment.background_color = Color.BLACK if page==0 else Story.SKY[page]
    scene_environment.ambient_light_color = Color("#9ba9bd")
    scene_environment.ambient_light_energy = 0.6
    scene_environment.fog_light_color = Story.SKY[page]
    scene_environment.fog_density = 0.022
    if page == 0:
        scene_light.light_color = Color("#ffd097") if index==2 else Color("#9ecdeb")
        scene_light.light_energy = 0.0
        scene_environment.fog_enabled = false
        scene_environment.background_color = Color.BLACK
        scene_environment.ambient_light_color = Color.BLACK
        scene_environment.ambient_light_energy = 0.0
        scene_environment.fog_density = 0.0
    elif page == 1 and index==0:
        scene_environment.fog_density = 0.075
    elif page == 3:
        scene_light.rotation_degrees = Vector3(-28,-49,0)
        scene_light.light_color = Color("#ffe4ba")
        scene_light.light_energy = 2.0
        scene_environment.ambient_light_color = Color("#afc3df")
        scene_environment.ambient_light_energy = 0.32
        if Story.VFX.volumetric():
            scene_environment.volumetric_fog_density = 0.0 if index==0 else 0.008
            scene_environment.volumetric_fog_length = 88.0
    elif page == 4:
        scene_light.rotation_degrees = Vector3(-32,38,0)
        scene_light.light_color = Color("#a6c4df")
        scene_light.light_energy = 0.9
        scene_environment.ambient_light_energy = 0.38
        scene_environment.fog_light_color = Color("#667b81")
        scene_environment.fog_density = 0.035
    elif page == 5:
        scene_light.light_color = Color("#d0d5ed")
        scene_light.light_energy = 1.15
        scene_environment.fog_density = 0.028
    sfx.stop()
    if not (review_mode and review_paused):
        sfx.stream = Sound.cue(str(Story.CUES[page][index]))
        sfx.play()

func _update_camera() -> void:
    if camera == null or not is_instance_valid(camera):
        return
    var index := Story.index_at(page,elapsed)
    if index != active_shot:
        _load_shot(index)
    Story.sample(shot_root,page,index,elapsed)
    Story.frame_camera(camera,page,index,elapsed)
    final_title.visible = page==5 and index==3 and elapsed>=17.0
    final_title.modulate.a = clampf((elapsed-17.0)/1.2,0,1) if final_title.visible else 0.0
    var sky_mat := intro_sky.sky_material as ShaderMaterial
    var daylight := clampf((elapsed-15.0)/5.0,0.0,1.0) if page==2 else (1.0 if page==3 and index!=0 else 0.0)
    # Do not invalidate the sky/radiance cubemap every frame on unchanged shots.
    var sky_day := roundf(daylight*16.0)/16.0
    var cosmic := 1.0 if page==0 or (page==3 and index==0) else 0.0
    var divine := 1.0 if page==3 else 0.0
    for entry in [["daylight",sky_day],["cosmic",cosmic],["divine",divine]]:
        if not is_equal_approx(float(sky_mat.get_shader_parameter(entry[0])),float(entry[1])):
            sky_mat.set_shader_parameter(entry[0],entry[1])
    if page==2:
        if Story.VFX.volumetric():
            scene_environment.volumetric_fog_density = lerpf(0.016,0.005,daylight)
        scene_light.light_energy = lerpf(0.28,1.65,daylight)
        scene_light.light_color = Color("#8ba8e9").lerp(Color("#ffe2b0"),daylight)
        scene_environment.ambient_light_energy = lerpf(0.22,0.72,daylight)
        scene_environment.fog_light_color = Color("#222b47").lerp(Color("#a8c7d9"),daylight)
    if final_title.visible:
        (final_title.material as ShaderMaterial).set_shader_parameter("phase",elapsed-17.0)
    if page==0:
        scene_environment.fog_density = 0.0
    elif page==1:
        scene_environment.fog_density = lerpf(0.085,0.018,Story.fraction(page,index,elapsed)) if index==3 else 0.060
        if index!=3 or Story.fraction(page,index,elapsed)<0.35:
            scene_light.light_energy = 1.1+1.6*maxf(0.0,sin(Story.fraction(page,index,elapsed)*TAU*3.0-0.2))
    elif page==3 and index==0:
        scene_environment.fog_density = 0.004
    elif page==4 and Story.VFX.volumetric():
        scene_environment.volumetric_fog_density = 0.009 if index<3 else 0.022

func _process(delta: float) -> void:
    if review_mode and review_paused:
        return
    elapsed += delta
    _update_camera()
    if review_mode:
        _update_review_status()
    if elapsed >= TIMES[page] and not narration.playing:
        if review_mode:
            elapsed = TIMES[page]
            _set_review_paused(true)
            return
        page += 1
        if page >= SHOT_CAPTIONS.size():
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
    sfx.stream_paused = review_paused
    _sync_review()

func _sync_review() -> void:
    if review_controls == null:
        return
    review_controls.visible = review_mode
    review_status.visible = review_mode
    review_toggle.text = "Zakończ przegląd" if review_mode else "Przegląd fragmentów"
    narration.stream_paused = review_mode and review_paused
    sfx.stream_paused = review_mode and review_paused
    _update_review_status()

func _shot_index() -> int:
    return Story.index_at(page,elapsed)

func _update_review_status() -> void:
    if review_status == null or not review_mode:
        return
    var index := _shot_index()
    review_status.text = "Fragment %d/6 · %s — %s · %.1f s%s" % [page+1,Story.code(page,index),Story.NAMES[page][index],elapsed," · PAUZA" if review_paused else ""]

func _review_page(direction: int) -> void:
    if not review_mode:
        return
    page = clampi(page + direction, 0, SHOT_CAPTIONS.size() - 1)
    review_paused = true
    _scene()

func _review_shot(direction: int) -> void:
    if not review_mode:
        return
    var index := _shot_index() + direction
    if index < 0 and page > 0:
        _review_page(-1)
        index = 3
    elif index > 3 and page < SHOT_CAPTIONS.size()-1:
        _review_page(1)
        index = 0
    index = clampi(index,0,3)
    _seek_shot(index,0.1)

func _seek_shot(index: int, fraction: float = 0.5) -> void:
    index = clampi(index,0,3)
    var start := float(Story.STARTS[page][index])
    elapsed = lerpf(start,Story.shot_end(page,index),clampf(fraction,0.0,0.999))
    _set_review_paused(true)
    if narration.playing and narration.stream != null:
        narration.seek(minf(elapsed,narration.stream.get_length()))
        narration.stream_paused = true
    _update_camera()
    _update_review_status()

func _replay_fragment() -> void:
    if not review_mode:
        return
    review_paused = false
    _scene()
