extends Control
## Grywalny prototyp. Reguly walki i rozmieszczenie SA TYMCZASOWE.
const COLS := 16
const ROWS := 11
const RADIUS := 36.0
const DX := 62.35
const DY := 54.0
const ORIGIN := Vector2(42, 116)
const BLUE := Color("#6ab9e8")
const GOLD := Color("#f0be59")
const COUNTER_TOP := "res://assets/packs/default/board/counters/counter_top.png"
const DARK := Color("#07121e")
var pieces: Array[Dictionary] = []
var current_side := 1
var solo := true
var difficulty := 1
var free_disengage := true
var disengage_picker: OptionButton
var difficulty_picker: OptionButton
var attack_phase := false
var advanced := true
var ai_busy := false
var ai_delay := 0.35
var game_started := false
var intro_active := false
@export var play_intro_on_start := true
var control_panel: PanelContainer
var board_music: AudioStreamPlayer
const HELA_DEFAULT_HOME := Vector2i(8, 5)
var hela_home := HELA_DEFAULT_HOME
var hela_active := false
var hela_steps := 0
var hela_delay := 0.0
var hela_pending_roll := 0
var hela_modified := false
var hela_manual: CheckButton
var hela_choices: HBoxContainer
var hela_minus: Button
var hela_plus: Button
const Rules = preload("res://scripts/encore_rules.gd")
var mode_picker: OptionButton
var rule_picker: OptionButton
var chosen := -1
var turn_number := 1
var game_over := false
var battle_active := false
const BattleView = preload("res://scripts/battle_view.gd")
var log_lines: Array[String] = []
var button_end: Button
var button_new: Button
var button_save: Button
var button_load: Button
var status_label: Label
var hover_hex := Vector2i(-1, -1)
var counter_top: Texture2D

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS
    if ResourceLoader.exists(COUNTER_TOP, "Texture2D"):
        counter_top = load(COUNTER_TOP) as Texture2D
    _setup_controls()
    board_music = AudioStreamPlayer.new()
    add_child(board_music)
    board_music.stream = preload("res://scripts/audio_factory.gd").sound("music")
    board_music.volume_db = -14
    new_game()
    # Do not let Chaos AI move before the player chooses a mode and starts.
    game_started = false
    if play_intro_on_start:
        intro_active = true
        control_panel.hide()
        var intro = preload("res://scripts/intro.gd").new()
        intro.tree_exited.connect(_intro_finished)
        add_child(intro)
    else:
        board_music.play()
    _refresh()

func _intro_finished() -> void:
    if is_queued_for_deletion() or not is_inside_tree():
        return
    intro_active = false
    control_panel.show()
    board_music.play()
    _refresh()

func _on_mode_selected(index: int) -> void:
    solo = index == 0
    ai_delay = 0.35
    chosen = -1
    _refresh()

func _setup_controls() -> void:
    var panel := PanelContainer.new()
    control_panel = panel
    panel.position = Vector2(1045, 96)
    panel.custom_minimum_size = Vector2(365, 630)
    add_child(panel)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 13)
    panel.add_child(stack)
    var title := Label.new()
    title.text = "VIKING GODS"
    title.add_theme_font_size_override("font_size", 25)
    stack.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "Wersja 0.1  |  prototyp zasad"
    stack.add_child(subtitle)
    status_label = Label.new()
    status_label.custom_minimum_size.y = 95
    status_label.add_theme_font_size_override("font_size", 18)
    stack.add_child(status_label)
    mode_picker = OptionButton.new()
    mode_picker.add_item("1 gracz — Asgard kontra komputer")
    mode_picker.add_item("2 graczy — lokalnie")
    stack.add_child(mode_picker)
    mode_picker.item_selected.connect(_on_mode_selected)
    difficulty_picker = OptionButton.new()
    for level in ["Łatwy", "Normalny", "Trudny", "Ekspert"]:
        difficulty_picker.add_item(level)
    difficulty_picker.select(1)
    stack.add_child(difficulty_picker)
    disengage_picker = OptionButton.new()
    disengage_picker.add_item("Wycofanie: według trudności")
    disengage_picker.add_item("Swobodne wycofanie")
    disengage_picker.add_item("Oryginalna blokada ruchu")
    stack.add_child(disengage_picker)
    rule_picker = OptionButton.new()
    rule_picker.add_item("Encore rozszerzone")
    rule_picker.add_item("Encore podstawowe")
    stack.add_child(rule_picker)
    hela_manual = CheckButton.new()
    hela_manual.text = "Chaos: wybór korekty Heli"
    hela_manual.tooltip_text = "Opcjonalnie wybierz -1, 0 lub +1 po rzucie Heli; jedna korekta na rundę."
    stack.add_child(hela_manual)
    hela_choices = HBoxContainer.new()
    stack.add_child(hela_choices)
    hela_minus = _new_button(hela_choices, "−1")
    hela_minus.pressed.connect(_resolve_hela_roll.bind(-1))
    var unchanged := _new_button(hela_choices, "Bez zmiany")
    unchanged.pressed.connect(_resolve_hela_roll.bind(0))
    hela_plus = _new_button(hela_choices, "+1")
    hela_plus.pressed.connect(_resolve_hela_roll.bind(1))
    hela_choices.hide()
    button_end = _new_button(stack, "Koniec fazy")
    button_end.pressed.connect(end_turn)
    button_new = _new_button(stack, "Nowa gra")
    button_new.pressed.connect(new_game)
    button_save = _new_button(stack, "Zapisz gre")
    button_save.pressed.connect(save_game)
    button_load = _new_button(stack, "Wczytaj gre")
    button_load.pressed.connect(load_game)
    var combat_help := _new_button(stack, "Tabela walki")
    combat_help.tooltip_text = "Encore: K6 i roznica sil. BP/AP: pokonany, BU/AU: ucieczka, DRAW: remis."
    var terrain_help := _new_button(stack, "Legenda")
    terrain_help.tooltip_text = "Zolty: rownina\nZielony: las\nNiebieski: rzeka\nBrazowy: wzgorza\nJasnoniebieski: lodowiec\nPomaranczowy: most\nNiebieskie zetony: Odin\nZlote zetony: Loki"
    var note := Label.new()
    note.text = "KLIKNIJ ZETON, POTEM HEKS.\nZielony = ruch (do 2 pol).\nCzerwony = atak (sasiednie pole).\n\nEncore: czesciowa implementacja."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(note)

func _new_button(parent: Node, title: String) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size.y = 44
    parent.add_child(b)
    return b

func new_game() -> void:
    if intro_active or hela_active or battle_active or ai_busy:
        return
    game_started = true
    ai_delay = 0.35
    hela_home = HELA_DEFAULT_HOME
    hela_steps = 0
    hela_pending_roll = 0
    hela_modified = false
    pieces.clear()
    solo = mode_picker.selected == 0
    difficulty = difficulty_picker.selected
    free_disengage = disengage_picker.selected == 1 or (disengage_picker.selected == 0 and difficulty <= 1)
    advanced = rule_picker.selected == 0
    current_side = 1
    attack_phase = false
    turn_number = 1
    chosen = -1
    game_over = false
    _add_piece("Odin", 0, 4, Vector2i(1, 7))
    _add_piece("Thor", 0, 5, Vector2i(3, 8))
    _add_piece("Dwalin", 0, 2, Vector2i(2, 6))
    _add_piece("Freke/Gere", 0, 2, Vector2i(5, 8))
    _add_piece("Wojownicy", 0, 1, Vector2i(4, 9))
    _add_piece("Wojownicy", 0, 1, Vector2i(1, 9))
    _add_piece("Yggdrasill", 0, 4, Vector2i(2, 9))
    _add_piece("Loki", 1, 4, Vector2i(13, 7))
    _add_piece("Fenris", 1, 4, Vector2i(12, 8))
    _add_piece("Garm", 1, 4, Vector2i(14, 8))
    _add_piece("Lodowy gigant", 1, 2, Vector2i(12, 1))
    _add_piece("Plomienny gigant", 1, 2, Vector2i(14, 6))
    _add_piece("Plomienny gigant", 1, 2, Vector2i(13, 9))
    _add_piece("Hela", 2, 0, hela_home)
    log_lines = ["Nowa gra. Ruch Chaosu.", "Rozstawienie jest pogladowe."]
    _apply_hela_hazards()
    _refresh()

func _add_piece(label: String, team: int, strength: int, pos: Vector2i) -> void:
    pieces.append({"label": label, "team": team, "power": strength, "q": pos.x, "r": pos.y, "acted": false})

func _center(cell: Vector2i) -> Vector2:
    return ORIGIN + Vector2(cell.x * DX + float(cell.y % 2) * DX * 0.5, cell.y * DY)

func _hex_at(mouse: Vector2) -> Vector2i:
    var best := Vector2i(-1, -1)
    var dist := 99999.0
    for r in range(ROWS):
        for q in range(COLS):
            var d := _center(Vector2i(q, r)).distance_to(mouse)
            if d < dist:
                dist = d
                best = Vector2i(q, r)
    if dist <= RADIUS:
        return best
    return Vector2i(-1, -1)

func _axial(cell: Vector2i) -> Vector2i:
    return Vector2i(cell.x - (cell.y - (cell.y & 1)) / 2, cell.y)

func _distance(a: Vector2i, b: Vector2i) -> int:
    var x := _axial(a)
    var y := _axial(b)
    var dq := x.x - y.x
    var dr := x.y - y.y
    return maxi(absi(dq), maxi(absi(dr), absi(dq + dr)))

func _occupied(cell: Vector2i) -> int:
    for i in range(pieces.size()):
        if Vector2i(int(pieces[i].q), int(pieces[i].r)) == cell:
            return i
    return -1

func _terrain(cell: Vector2i) -> String:
    if cell.y <= 2 and cell.x >= 9 and cell.x <= 12:
        return "lodowiec"
    if cell.x >= 12 and cell.y >= 3 and cell.y <= 6:
        return "las"
    if cell.x >= 3 and cell.x <= 6 and cell.y >= 5 and cell.y <= 7:
        return "las"
    if (cell.x >= 3 and cell.x <= 5 and cell.y <= 3) or (cell.y >= 8 and cell.x >= 6 and cell.x <= 10):
        return "wzgorza"
    if cell.x >= 11 and cell.y >= 9:
        return "most"
    if absf(float(cell.x) - (3.3 + sin(float(cell.y) * 0.7) * 1.1)) < 0.42:
        return "rzeka"
    return "rownina"

func _movement_cells(piece_index: int) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    if piece_index < 0 or piece_index >= pieces.size():
        return result
    var p := pieces[piece_index]
    if attack_phase or p.acted or int(p.team) != current_side or p.label == "Yggdrasill":
        return result
    var start := Vector2i(int(p.q), int(p.r))
    if not free_disengage and _enemy_near(start, current_side):
        return result
    var frontier: Array[Vector2i] = [start]
    var costs := {start: 0}
    while not frontier.is_empty():
        var pos: Vector2i = frontier.pop_front()
        for row in range(maxi(0, pos.y - 1), mini(ROWS, pos.y + 2)):
            for col in range(maxi(0, pos.x - 1), mini(COLS, pos.x + 2)):
                var nxt := Vector2i(col, row)
                if _distance(pos, nxt) != 1 or costs.has(nxt) or _occupied(nxt) >= 0:
                    continue
                var cost: int = int(costs[pos]) + 1
                if cost > 2:
                    continue
                costs[nxt] = cost
                result.append(nxt)
                if not _hela_lethal(nxt, str(p.label)) and not _enemy_near(nxt,current_side) and not Rules.terrain_stops(str(p.label),_terrain(nxt),advanced) and not (_terrain(nxt) == "rzeka" and Rules.river_limits(str(p.label),advanced)):
                    frontier.append(nxt)
    return result

const LORE = {"Odin":"Bóg mądrości, poezji i czarów, znawca run. Oddał oko za łyk z krynicy Mimira. Włada oszczepem Gungnir.","Thor":"Syn Odyna, bóg piorunów. Włada Mjolnirem i nieustannie walczy z gigantami.","Tyr":"Bóg wojny. Stracił dłoń podczas pętania Fenrisa.","Heimdall":"Strażnik Tęczowego Mostu. Jego niezwykły słuch pozwala wykryć nawet najcichsze zagrożenie.","Loki":"Bóg psot i figli. Wygnany z Asgardu i przykuty do skały. Ojciec Heli, Fenrisa i Jormungandra.","Hela":"Bogini umarłych, potomkini Lokiego.","Fenris":"Potężny wilk, potomstwo Lokiego. Podczas pętania odgryzł dłoń Tyra.","Jormangandr":"Wąż, potomstwo Lokiego, uczestnik Ragnaröku.","Surtur":"Przywódca płomiennych gigantów podczas Ragnaröku.","Thrym":"Przywódca lodowych gigantów podczas Ragnaröku.","Yggdrasill":"Drzewo Życia. Jego korzenie sięgają pod całym światem, a konary rozciągają się nad nim.","Dwalin":"Krasnolud, twórca oszczepu Gungnir.","Wojownicy":"Poległych wielkich wojowników Walkirie i Odyn zabierają do Asgardu, gdzie przygotowują się do dalszej walki.","Plomienny gigant":"Giganci z południa, prowadzeni przez Surtura podczas Ragnaröku.","Lodowy gigant":"Giganci z północy, prowadzeni przez Thryma podczas Ragnaröku.","Walkirie":"Wybierają poległych wojowników i zabierają ich do Asgardu."}
var lore_popup: AcceptDialog
func _show_lore(index: int) -> void:
    if index < 0:
        return
    var p: Dictionary = pieces[index]
    if not is_instance_valid(lore_popup):
        lore_popup = AcceptDialog.new()
        add_child(lore_popup)
    lore_popup.title = str(p.label)
    lore_popup.dialog_text = "Siła: " + (str(p.power) if int(p.team) != 2 else "—") + "\n\n" + str(LORE.get(str(p.label), "Brak opisu tej postaci w dostarczonym tekście."))
    lore_popup.popup_centered(Vector2i(580,240))

func _input(event: InputEvent) -> void:
    if intro_active or not game_started or hela_active or ai_busy or battle_active or (solo and current_side == 1):
        return
    if is_instance_valid(lore_popup) and lore_popup.visible:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
        _show_lore(_occupied(_hex_at(event.position)))
        return
    if event is InputEventMouseMotion:
        hover_hex = _hex_at(event.position)
        queue_redraw()
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if game_over or event.position.x > 1030:
            return
        _click_board(_hex_at(event.position))

func _click_board(cell: Vector2i) -> void:
    if intro_active or not game_started or hela_active or ai_busy or battle_active or game_over or (solo and current_side == 1) or cell.x < 0:
        return
    var occupant := _occupied(cell)
    if occupant >= 0 and int(pieces[occupant].team) == current_side and not pieces[occupant].acted:
        chosen = occupant
        _refresh()
        return
    if chosen < 0:
        return
    var selected: Dictionary = pieces[chosen]
    if occupant == -1:
        if cell in _movement_cells(chosen):
            pieces[chosen].q = cell.x
            pieces[chosen].r = cell.y
            pieces[chosen].acted = true
            _add_log("%s: ruch na (%d, %d)" % [selected.label, cell.x, cell.y])
            chosen = -1
            _apply_hela_hazards()
    elif int(pieces[occupant].team) != current_side and int(pieces[occupant].team) != 2:
        if attack_phase and _distance(Vector2i(int(selected.q), int(selected.r)), cell) <= Rules.attack_range(str(selected.label),advanced) and not selected.acted and selected.label != "Yggdrasill":
            _combat(chosen, occupant)
            chosen = -1
    _refresh()

func _pos(p: Dictionary) -> Vector2i:
    return Vector2i(int(p.q),int(p.r))

func _enemy_near(cell: Vector2i, side: int) -> bool:
    for p in pieces:
        if int(p.team) == 1-side and _distance(cell,_pos(p)) == 1:
            return true
    return false

func _remove_piece(p: Dictionary) -> void:
    pieces.erase(p)
    if p.label == "Loki":
        _win(0)
    elif p.label == "Yggdrasill":
        _win(1)

func _retreat(p: Dictionary) -> void:
    var options: Array[Vector2i] = []
    var safe: Array[Vector2i] = []
    for y in range(ROWS):
        for x in range(COLS):
            var cell := Vector2i(x,y)
            if _distance(cell,_pos(p)) != 1 or _occupied(cell) >= 0:
                continue
            options.append(cell)
            if not _enemy_near(cell,int(p.team)):
                safe.append(cell)
    if not safe.is_empty():
        options = safe
    if options.is_empty():
        _remove_piece(p)
    else:
        p.q = options[0].x
        p.r = options[0].y
        _apply_hela_hazards()

func _combat(attacker: int, defender: int) -> void:
    var a: Dictionary = pieces[attacker]
    var d: Dictionary = pieces[defender]
    var roll := randi_range(1,6)
    var dice_audio := AudioStreamPlayer.new()
    add_child(dice_audio)
    dice_audio.stream = preload("res://scripts/audio_factory.gd").sound("dice")
    dice_audio.finished.connect(dice_audio.queue_free)
    dice_audio.play()
    var support: Array[String] = []
    for p in pieces:
        if p != a and p.team == a.team and _distance(_pos(p),_pos(a)) == 1:
            support.append(str(p.label))
    var score: int = Rules.attack_power(str(a.label),int(a.power),str(d.label),_terrain(_pos(a)),_terrain(_pos(d)) == "rzeka",advanced,support)-int(d.power)
    var result: String = Rules.outcome(score,roll,str(d.label),advanced)
    a.acted = true
    _add_log("%s / %s: K6=%d, %s" % [a.label,d.label,roll,result])
    if not ai_busy:
        battle_active = true
        var battle := BattleView.new()
        add_child(battle)
        battle.finished.connect(func():
            battle_active = false
            _refresh()
        )
        var visual_a := a.duplicate()
        visual_a["terrain"] = _terrain(_pos(a))
        visual_a["roll"] = roll
        visual_a["result"] = result
        battle.play(visual_a,d,result == "BP")
    match result:
        "BP": _remove_piece(d)
        "AP": _remove_piece(a)
        "BU": _retreat(d)
        "AU": _retreat(a)
    if not game_over:
        _apply_hela_hazards()

func _win(team: int) -> void:
    game_over = true
    _add_log("KONIEC GRY: wygrywa %s" % ("Odin" if team == 0 else "Loki"))

func end_turn() -> void:
    if intro_active or not game_started or game_over or battle_active or hela_active or ai_busy or (solo and current_side == 1):
        return
    _advance_phase()

func _advance_phase() -> void:
    chosen = -1
    ai_delay = 0.35
    if not attack_phase:
        attack_phase = true
    elif current_side == 0:
        _start_hela_phase()
        return
    else:
        attack_phase = false
        current_side = 0
    for p in pieces:
        if int(p.team) == current_side:
            p.acted = false
    _refresh()

func _hela_piece() -> Dictionary:
    for p in pieces:
        if p.label == "Hela":
            return p
    return {}

func _hela_immune(label: String) -> bool:
    return label in ["Hela", "Loki", "Yggdrasill", "Yggdrasil"]

func _hela_lethal(cell: Vector2i, label: String) -> bool:
    if label == "Hela":
        return false
    # Rule 6.8 applies to the starting hex even when Hela is elsewhere.
    if cell == hela_home:
        return true
    if _hela_immune(label):
        return false
    var hela := _hela_piece()
    return not hela.is_empty() and _distance(cell, _pos(hela)) <= 1

func _apply_hela_hazards() -> void:
    if game_over:
        return
    for p in pieces.duplicate():
        if _hela_lethal(_pos(p), str(p.label)):
            _add_log("Hela eliminuje: %s" % p.label)
            _remove_piece(p)
            if game_over:
                return

# Fixed board directions, independent of camera: NE, E, SE, SW, W, NW.
func _hela_destination(cell: Vector2i, die: int) -> Vector2i:
    var odd := cell.y & 1
    var offsets: Array[Vector2i] = [Vector2i(odd,-1), Vector2i(1,0), Vector2i(odd,1), Vector2i(odd-1,1), Vector2i(-1,0), Vector2i(odd-1,-1)]
    var target := cell + offsets[die-1]
    if target.x < 0 or target.x >= COLS or target.y < 0 or target.y >= ROWS:
        return hela_home
    return target

func _hela_die_allowed(cell: Vector2i, die: int) -> bool:
    if die < 1 or die > 6:
        return false
    var target := _hela_destination(cell, die)
    for p in pieces:
        if str(p.label) in ["Loki", "Yggdrasill", "Yggdrasil"] and _pos(p) == target:
            return false
    return true

func _start_hela_phase() -> void:
    hela_active = true
    hela_steps = 0
    hela_delay = 0.45
    hela_pending_roll = 0
    hela_modified = false
    _add_log("Faza Heli: trzy rzuty.")
    _apply_hela_hazards()
    _refresh()

func _resolve_hela_roll(adjustment: int) -> void:
    if not hela_active or hela_pending_roll == 0:
        return
    var hela := _hela_piece()
    if hela.is_empty():
        _finish_hela_phase()
        return
    if absi(adjustment) > 1 or (adjustment != 0 and hela_modified):
        return
    var die := hela_pending_roll + adjustment
    if not _hela_die_allowed(_pos(hela), die):
        return
    if adjustment != 0:
        hela_modified = true
    var target := _hela_destination(_pos(hela), die)
    _add_log("Hela %d/3: K6=%d, kierunek %d" % [hela_steps+1, hela_pending_roll, die])
    hela.q = target.x
    hela.r = target.y
    hela_steps += 1
    hela_pending_roll = 0
    hela_delay = 0.55
    _apply_hela_hazards()
    _refresh()

func _hela_score(cell: Vector2i) -> int:
    var score := 0
    for p in pieces:
        if not _hela_immune(str(p.label)) and _distance(cell, _pos(p)) <= 1:
            score += 1 if int(p.team) == 0 else -1
    return score

func _tick_hela(delta: float) -> void:
    if game_over or hela_steps >= 3 or _hela_piece().is_empty():
        _finish_hela_phase()
        return
    if hela_pending_roll != 0:
        return
    hela_delay -= delta
    if hela_delay > 0.0:
        return
    var cell := _pos(_hela_piece())
    var allowed: Array[int] = []
    for die in range(1,7):
        if _hela_die_allowed(cell,die):
            allowed.append(die)
    if allowed.is_empty():
        _add_log("Hela: brak legalnego kierunku.")
        _finish_hela_phase()
        return
    # Uniformly choosing a permitted face is equivalent to rerolling forbidden faces.
    hela_pending_roll = int(allowed.pick_random())
    if not hela_modified and not solo and hela_manual.button_pressed:
        _refresh()
        return
    var adjustment := 0
    if solo and not hela_modified:
        var best := _hela_score(_hela_destination(cell, hela_pending_roll))
        for candidate in [-1,1]:
            if _hela_die_allowed(cell, hela_pending_roll + candidate):
                var score := _hela_score(_hela_destination(cell, hela_pending_roll + candidate))
                if score > best:
                    best = score
                    adjustment = candidate
    _resolve_hela_roll(adjustment)

func _finish_hela_phase() -> void:
    hela_active = false
    hela_pending_roll = 0
    if not game_over:
        current_side = 1
        attack_phase = false
        turn_number += 1
        for p in pieces:
            if int(p.team) == current_side:
                p.acted = false
    ai_delay = 0.35
    _refresh()

func _process(delta: float) -> void:
    if intro_active or not game_started or battle_active:
        return
    if hela_active:
        _tick_hela(delta)
        return
    if not solo or current_side != 1 or game_over or ai_busy:
        ai_delay = 0.35
        return
    ai_delay -= delta
    if ai_delay > 0.0:
        return
    ai_busy = true
    var snapshot := pieces.duplicate()
    for p in snapshot:
        if game_over:
            break
        if not pieces.has(p) or int(p.team) != 1 or p.acted:
            continue
        var idx := pieces.find(p)
        if attack_phase:
            for d in pieces.duplicate():
                if int(d.team) == 0 and _distance(_pos(p),_pos(d)) <= Rules.attack_range(str(p.label),advanced):
                    _combat(idx,pieces.find(d))
                    break
        else:
            var goal := Vector2i(2,9)
            for d in pieces:
                if d.label == "Yggdrasill":
                    goal = _pos(d)
            var best := _pos(p)
            var options := _movement_cells(idx)
            if difficulty == 0 and not options.is_empty():
                best = options.pick_random()
            else:
                for cell in options:
                    if _ai_move_score(cell,goal,p) > _ai_move_score(best,goal,p):
                        best = cell
            p.q = best.x
            p.r = best.y
            p.acted = true
            _apply_hela_hazards()
    ai_busy = false
    if not game_over:
        _advance_phase()
    else:
        _refresh()

func _ai_move_score(cell: Vector2i, goal: Vector2i, p: Dictionary) -> float:
    var score := -float(_distance(cell,goal))
    if difficulty >= 2:
        for other in pieces:
            if other == p:
                continue
            if int(other.team) == 1 and _distance(cell,_pos(other)) == 1:
                score += 0.35
            if int(other.team) == 2 and _distance(cell,_pos(other)) <= 2:
                score -= 4.0
            if difficulty == 3 and int(other.team) == 0 and _distance(cell,_pos(other)) == 1:
                score += 0.25 * (int(p.power)-int(other.power))
    return score

func _add_log(line: String) -> void:
    log_lines.push_front(line)
    if log_lines.size() > 5:
        log_lines.resize(5)

func _refresh() -> void:
    var side := "ASGARD" if current_side == 0 else "CHAOS"
    var info := "%s — %s\nRunda: %d" % [side, "atak" if attack_phase else "ruch", turn_number]
    if not game_started:
        info = "Wybierz tryb i kliknij Nowa gra."
    elif hela_active:
        info = "HELA — ruch %d/3\nRunda: %d" % [mini(hela_steps+1,3), turn_number]
        if hela_pending_roll != 0:
            info += "\nK6 = %d; decyzja Chaosu" % hela_pending_roll
    if chosen >= 0 and chosen < pieces.size():
        info += "\nWybrano: %s (sila %d)" % [pieces[chosen].label, pieces[chosen].power]
    if game_over:
        info += "\nKONIEC ROZGRYWKI"
    status_label.text = info
    var locked := intro_active or hela_active or battle_active or ai_busy
    button_end.disabled = not game_started or game_over or locked or (solo and current_side == 1)
    button_new.disabled = locked
    button_load.disabled = locked
    button_save.disabled = locked or not game_started
    mode_picker.disabled = locked
    hela_manual.visible = not solo
    hela_manual.disabled = locked
    hela_choices.visible = hela_active and hela_pending_roll != 0 and not solo
    if hela_choices.visible:
        var hela := _hela_piece()
        if not hela.is_empty():
            hela_minus.disabled = not _hela_die_allowed(_pos(hela), hela_pending_roll-1)
            hela_plus.disabled = not _hela_die_allowed(_pos(hela), hela_pending_roll+1)
    queue_redraw()

func save_game() -> void:
    if intro_active or not game_started or hela_active or ai_busy or battle_active:
        return
    var data := {"pieces": pieces, "side": current_side, "turn": turn_number, "over": game_over, "solo": solo, "difficulty": difficulty, "free_disengage": free_disengage, "disengage_option": disengage_picker.selected, "advanced": advanced, "attack_phase": attack_phase, "hela_home_q": hela_home.x, "hela_home_r": hela_home.y}
    var file := FileAccess.open("user://viking_save.json", FileAccess.WRITE)
    if file == null:
        _add_log("Nie udalo sie zapisac gry.")
        return
    file.store_string(JSON.stringify(data))
    file.close()
    _add_log("Zapisano gre.")
    _refresh()

func load_game() -> void:
    if intro_active or hela_active or ai_busy or battle_active:
        return
    if not FileAccess.file_exists("user://viking_save.json"):
        _add_log("Nie znaleziono zapisu.")
        _refresh()
        return
    var file := FileAccess.open("user://viking_save.json", FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if not (parsed is Dictionary) or not parsed.has("pieces"):
        _add_log("Bledny zapis.")
        _refresh()
        return
    var loaded: Array = parsed["pieces"]
    pieces.clear()
    for p in loaded:
        if p is Dictionary and p.has("label") and p.has("q") and p.has("r") and p.has("power") and p.has("team"):
            pieces.append(p)
    game_started = true
    ai_delay = 0.35
    hela_home = Vector2i(clampi(int(parsed.get("hela_home_q", HELA_DEFAULT_HOME.x)),0,COLS-1), clampi(int(parsed.get("hela_home_r", HELA_DEFAULT_HOME.y)),0,ROWS-1))
    hela_pending_roll = 0
    hela_modified = false
    current_side = int(parsed.get("side", 0))
    turn_number = int(parsed.get("turn", 1))
    game_over = bool(parsed.get("over", false))
    solo = bool(parsed.get("solo",true))
    difficulty = clampi(int(parsed.get("difficulty",1)),0,3)
    difficulty_picker.select(difficulty)
    free_disengage = bool(parsed.get("free_disengage",difficulty <= 1))
    disengage_picker.select(clampi(int(parsed.get("disengage_option",0)),0,2))
    advanced = bool(parsed.get("advanced",true))
    attack_phase = bool(parsed.get("attack_phase",false))
    mode_picker.select(0 if solo else 1)
    rule_picker.select(0 if advanced else 1)
    chosen = -1
    _add_log("Wczytano gre.")
    _apply_hela_hazards()
    _refresh()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1422"))
    if intro_active:
        return
    draw_string(ThemeDB.fallback_font, Vector2(45, 54), "VIKING GODS  •  RAGNAROK", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("#f5d490"))
    draw_string(ThemeDB.fallback_font, Vector2(47, 82), "1 lub 2 graczy — zasady Encore w trakcie integracji", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b5bfd0"))
    for row in range(ROWS):
        for col in range(COLS):
            var cell := Vector2i(col, row)
            var center := _center(cell)
            var corners := PackedVector2Array()
            for k in range(6):
                var angle := deg_to_rad(float(60 * k - 90))
                corners.append(center + Vector2(cos(angle), sin(angle)) * RADIUS)
            var type := _terrain(cell)
            var base := Color("#cba85b")
            match type:
                "las": base = Color("#477c52")
                "wzgorza": base = Color("#96764d")
                "rzeka": base = Color("#367eaf")
                "lodowiec": base = Color("#b3dfea")
                "most": base = Color("#c77735")
            if cell == hela_home:
                base = Color("#24172d")
            draw_colored_polygon(corners, base)
            for k in range(6):
                draw_line(corners[k], corners[(k + 1) % 6], Color("#27353a"), 1.2)
            if type == "las":
                draw_circle(center + Vector2(0, -4), 12, Color("#244b38"))
                draw_circle(center + Vector2(-7, 0), 8, Color("#2d6943"))
            elif type == "lodowiec":
                draw_line(center + Vector2(-13, 12), center + Vector2(1, -13), Color("#ecfaff"), 3)
                draw_line(center + Vector2(1, -13), center + Vector2(13, 12), Color("#ecfaff"), 3)
            elif type == "wzgorza":
                draw_line(center + Vector2(-16, 10), center + Vector2(-3, -9), Color("#dfc59c"), 3)
                draw_line(center + Vector2(-3, -9), center + Vector2(15, 10), Color("#dfc59c"), 3)
    var home_center := _center(hela_home)
    for i in range(6):
        var angle := deg_to_rad(float(i*60-60))
        var mark := home_center + Vector2(cos(angle),sin(angle))*29.0
        draw_string(ThemeDB.fallback_font, mark+Vector2(-3,4), str(i+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ead6fa"))
    if chosen >= 0 and chosen < pieces.size():
        var origin := _center(Vector2i(int(pieces[chosen].q), int(pieces[chosen].r)))
        draw_arc(origin, 30, 0, TAU, 48, Color("#fff9a4"), 4)
        for cell in _movement_cells(chosen):
            draw_circle(_center(cell), 13, Color(0.33, 1.0, 0.56, 0.45))
        var selected: Dictionary = pieces[chosen]
        for enemy in pieces:
            if int(enemy.team) == 1 - current_side and _distance(Vector2i(int(selected.q), int(selected.r)), Vector2i(int(enemy.q), int(enemy.r))) == 1 and not selected.acted:
                draw_arc(_center(Vector2i(int(enemy.q), int(enemy.r))), 27, 0, TAU, 42, Color("#ff5555"), 4)
    for p in pieces:
        var team: int = int(p.team)
        var location := _center(Vector2i(int(p.q), int(p.r)))
        var tint := BLUE if team == 0 else (GOLD if team == 1 else Color("#bc9cc7"))
        if counter_top != null:
            var footprint := Rect2(location - Vector2(21, 21), Vector2(42, 42))
            draw_texture_rect(counter_top, Rect2(footprint.position + Vector2(3, 4), footprint.size), false, Color(0, 0, 0, 0.42))
            draw_texture_rect(counter_top, footprint, false, tint.darkened(0.38))
        else:
            draw_circle(location + Vector2(3, 5), 23, Color(0, 0, 0, 0.42))
            draw_circle(location, 23, Color("#1b2834"))
            draw_arc(location, 23, 0, TAU, 40, tint, 4)
            draw_circle(location, 17, tint.darkened(0.55))
        var letter := str(p.label).substr(0, 2).to_upper()
        draw_string(ThemeDB.fallback_font, location + Vector2(-12, 3), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
        draw_string(ThemeDB.fallback_font, location + Vector2(-4, 18), str(p.power) if team != 2 else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#fff1bb"))
        if p.acted:
            draw_line(location + Vector2(-16, -16), location + Vector2(16, 16), Color(0.8, 0.8, 0.8, 0.65), 2)
    if hover_hex.x >= 0:
        draw_arc(_center(hover_hex), 30, 0, TAU, 40, Color(1, 1, 1, 0.35), 2)
    draw_rect(Rect2(24, 704, 1000, 170), Color("#152235"), true)
    draw_string(ThemeDB.fallback_font, Vector2(40, 740), "DZIENNIK ROZGRYWKI", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e8cb85"))
    for n in range(log_lines.size()):
        draw_string(ThemeDB.fallback_font, Vector2(45, 767 + 19 * n), log_lines[n], HORIZONTAL_ALIGNMENT_LEFT, 940, 14, Color("#dce4ef"))
