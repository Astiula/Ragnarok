extends ConfirmationDialog
const Graphics = preload("res://scripts/graphics_settings.gd")
var preset: OptionButton
var scale: OptionButton
var lod: OptionButton
var aa: OptionButton
var particles: OptionButton
var fps: OptionButton
var shadows: CheckButton
var fog: CheckButton
var status: Label
var updating := false

func _ready() -> void:
    title = "Ustawienia grafiki"
    ok_button_text = "Zastosuj"
    cancel_button_text = "Anuluj"
    transient = true
    exclusive = true
    var stack := VBoxContainer.new()
    add_child(stack)
    stack.custom_minimum_size = Vector2(510, 0)
    preset = _picker(stack, "Profil", ["Niski", "Średni", "Wysoki", "Ultra", "Własny"])
    scale = _picker(stack, "Rozdzielczość 3D", ["67%", "85%", "100%"])
    lod = _picker(stack, "Odległość LOD", ["60%", "80%", "100%", "125%"])
    aa = _picker(stack, "Wygładzanie (Forward+/Mobile)", ["Wył.", "MSAA 2×", "MSAA 4×"])
    particles = _picker(stack, "Cząsteczki", ["Wył.", "Niskie", "Średnie", "Wysokie", "Ultra"])
    fps = _picker(stack, "Limit FPS", ["30", "60", "120", "Bez limitu"])
    shadows = CheckButton.new()
    shadows.text = "Cienie dynamiczne"
    stack.add_child(shadows)
    fog = CheckButton.new()
    fog.text = "Mgła sceny"
    stack.add_child(fog)
    var reset := Button.new()
    reset.text = "Przywróć profil Wysoki"
    stack.add_child(reset)
    reset.pressed.connect(func(): _fill(Graphics.profile("high")))
    status = Label.new()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.text = "Ustawienia obowiązują od następnej sceny 3D; limit FPS od razu. Tekstury zależą od zainstalowanych zasobów."
    stack.add_child(status)
    aa.disabled = RenderingServer.get_current_rendering_method() == "gl_compatibility"
    preset.item_selected.connect(_preset_changed)
    for picker in [scale, lod, aa, particles, fps]:
        picker.item_selected.connect(func(_index: int): _manual())
    shadows.toggled.connect(func(_on: bool): _manual())
    fog.toggled.connect(func(_on: bool): _manual())
    confirmed.connect(_save)
    _fill(Graphics.load_settings())

func _picker(parent: VBoxContainer, title_text: String, options: Array[String]) -> OptionButton:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var label := Label.new()
    label.text = title_text
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(label)
    var picker := OptionButton.new()
    picker.custom_minimum_size.x = 150
    for option in options:
        picker.add_item(option)
    row.add_child(picker)
    return picker

func open_menu() -> void:
    _fill(Graphics.load_settings())
    popup_centered()

func _fill(values: Dictionary) -> void:
    updating = true
    var index := Graphics.PRESETS.find(values["preset"])
    preset.select(index if index >= 0 else 4)
    scale.select(Graphics.SCALES.find(values["scale"]))
    lod.select(Graphics.LODS.find(values["lod"]))
    aa.select(int(values["aa"]))
    particles.select(Graphics.PARTICLES.find(values["particles"]))
    fps.select(Graphics.FPS.find(values["fps"]))
    shadows.set_pressed_no_signal(bool(values["shadows"]))
    fog.set_pressed_no_signal(bool(values["fog"]))
    updating = false

func _preset_changed(index: int) -> void:
    if index < Graphics.PRESETS.size():
        _fill(Graphics.profile(Graphics.PRESETS[index]))

func _manual() -> void:
    if not updating:
        preset.select(4)

func _save() -> void:
    var values := {
        "preset": Graphics.PRESETS[preset.selected] if preset.selected < 4 else "custom",
        "scale": Graphics.SCALES[scale.selected], "lod": Graphics.LODS[lod.selected],
        "aa": aa.selected, "particles": Graphics.PARTICLES[particles.selected],
        "fps": Graphics.FPS[fps.selected], "shadows": shadows.button_pressed, "fog": fog.button_pressed
    }
    if Graphics.save_settings(values) == OK:
        Graphics.apply_global(values)
    else:
        status.text = "Błąd zapisu ustawień. Spróbuj ponownie."
        push_warning(status.text)
        call_deferred("popup_centered")
