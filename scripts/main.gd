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
var free_disengage := false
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
const HEIMDALL_BASE := Vector2i(9,7)
const CONNECTOR := Vector2i(11,8)
const RIVER_BOUNDARY := [6,6,7,7,6,6,5,5,6,6,6]
var heimdall_home := HEIMDALL_BASE
var collapsed: Array[Vector2i] = []
var bridge_active := false
var bridge_remaining := 0
var attackers: Array[Dictionary] = []
var retreat_queue: Array[Dictionary] = []
var retreat_side := -1
var storm_target: Dictionary = {}
var storm_button: Button
var storm_select := false
var setup_picker: CheckButton
var setup_active := false
var setup_side := 1
var winner := -1
const SAVE_PATH := "user://ragnarok_r2_1_v1.json"
var hela_traces: Array[Dictionary] = []
const R2 = preload("res://scripts/r2_combat.gd")
var command_points: Array[int] = [5,5]
var heal_button: Button
var skill_heal_button: Button
var heal_source: Dictionary = {}
var pool_queue: Array[Dictionary] = []
var pool_amount := 0
var pool_side := -1
var pool_heal := false
var pending_retreat: Array[Dictionary] = []
var pending_retreat_side := -1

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
    attackers.clear()
    storm_select = false
    _refresh()

func _setup_controls() -> void:
    var panel := PanelContainer.new()
    control_panel = panel
    panel.position = Vector2(1045, 96)
    panel.custom_minimum_size = Vector2(365, 630)
    add_child(panel)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 7)
    panel.add_child(stack)
    var title := Label.new()
    title.text = "RAGNAROK"
    title.add_theme_font_size_override("font_size", 25)
    stack.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "Plansza testowa zasad"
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
    disengage_picker.add_item("Blokada ruchu przy wrogu")
    stack.add_child(disengage_picker)
    disengage_picker.hide()
    rule_picker = OptionButton.new()
    rule_picker.add_item("Zasady rozszerzone")
    rule_picker.add_item("Zasady podstawowe")
    stack.add_child(rule_picker)
    setup_picker = CheckButton.new()
    setup_picker.text = "Ręczne rozstawienie"
    stack.add_child(setup_picker)
    storm_button = _new_button(stack, "Burza Freya")
    storm_button.pressed.connect(func():
        storm_select = not storm_select
        _refresh()
    )
    storm_button.hide()
    heal_button = _new_button(stack,"Leczenie: 1 PŻ / 2 PD")
    heal_button.pressed.connect(func():
        if chosen >= 0 and chosen < pieces.size():
            _command_heal(pieces[chosen])
        _refresh()
    )
    skill_heal_button = _new_button(stack,"Zdolność leczenia")
    skill_heal_button.pressed.connect(func():
        if chosen >= 0 and chosen < pieces.size():
            var p := pieces[chosen]
            if p.label == "Yggdrasill":
                _support_heal(p,{})
            elif p.label == "Walkirie":
                heal_source = p
        _refresh()
    )
    heal_button.hide()
    skill_heal_button.hide()
    hela_manual = CheckButton.new()
    hela_manual.text = "Chaos: wybór korekty Heli"
    hela_manual.button_pressed = true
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
    combat_help.tooltip_text = "Wynik = ATK − OBR + modyfikatory + K6\n≤0: atakujący −2 PŻ, odwrót\n1–2: atakujący −1 PŻ, odwrót\n3–4: obie strony −1 PŻ\n5–6: obrońca −1 PŻ\n7–8: obrońca −2 PŻ, odwrót\n9–10: obrońca −3 PŻ, odwrót\n11+: obrońca −4 PŻ, odwrót\nZwycięzca odzyskuje 1–2 PŻ (maks. 2 na rundę)."

    var terrain_help := _new_button(stack, "Legenda")
    terrain_help.tooltip_text = "Zolty: rownina\nZielony: las\nNiebieski: rzeka\nBrazowy: wzgorza\nJasnoniebieski: lodowiec\nPomaranczowy: most\nNiebieskie zetony: Odin\nZlote zetony: Loki"
    var note := Label.new()
    note.text = "Ruch: wybierz postać i pole. Atak: zaznacz kilku sojuszników, następnie wroga. Odwrót i rozpad: wybierz zaznaczone pola."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(note)

func _new_button(parent: Node, title: String) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size.y = 34
    parent.add_child(b)
    return b

func new_game() -> void:
    if intro_active or hela_active or bridge_active or battle_active or ai_busy or not retreat_queue.is_empty() or pool_amount>0:
        return
    game_started = true
    ai_delay = 0.35
    hela_steps = 0
    hela_pending_roll = 0
    hela_modified = false
    collapsed.clear()
    hela_traces.clear()
    bridge_active = false
    bridge_remaining = 0
    attackers.clear()
    retreat_queue.clear()
    storm_target = {}
    storm_select = false
    winner = -1
    command_points = [5,5]
    heal_source = {}
    pool_queue.clear()
    pool_amount = 0
    pending_retreat.clear()
    pieces.clear()
    solo = mode_picker.selected == 0
    difficulty = difficulty_picker.selected
    free_disengage = false
    advanced = rule_picker.selected == 0
    current_side = 1
    attack_phase = false
    turn_number = 1
    chosen = -1
    game_over = false
    setup_active = setup_picker.button_pressed
    setup_side = 0 if solo else 1
    var candidates: Array[Vector2i] = []
    for r in range(ROWS):
        for q in range(COLS):
            var cell := Vector2i(q,r)
            if _valid_cell(cell) and _distance(cell, HELA_DEFAULT_HOME) <= 1:
                candidates.append(cell)
    hela_home = candidates.pick_random()
    candidates.clear()
    for r in range(ROWS):
        for q in range(COLS):
            var cell := Vector2i(q,r)
            if _valid_cell(cell) and _distance(cell,HEIMDALL_BASE) <= 1 and _distance(cell,hela_home) >= 2:
                candidates.append(cell)
    heimdall_home = candidates.pick_random()
    _add_piece("Hela",2,0,hela_home)
    _add_piece("Heimdall",0,4,heimdall_home)
    _add_piece("Yggdrasill",0,4,Vector2i(2,9))
    var asgard := [["Odin",4],["Thor",5],["Frey",3],["Magni",3],["Modi",3],["Tyr",3],["Vidar",3],["Dwalin",2],["Freke/Gere",2],["Forseti",2],["Sif",2],["Uller",2],["Walkirie",1]]
    for i in range(6):
        asgard.append(["Wojownicy",1])
    var west: Array[Vector2i] = []
    var ice: Array[Vector2i] = []
    var bridge: Array[Vector2i] = []
    for r in range(ROWS):
        for q in range(COLS):
            var cell := Vector2i(q,r)
            if not _valid_cell(cell) or _occupied(cell) >= 0 or _hela_lethal(cell,"unit"):
                continue
            if _terrain(cell) == "most":
                bridge.append(cell)
            elif _terrain(cell) == "lodowiec":
                ice.append(cell)
            elif _west(cell):
                west.append(cell)
    west.sort_custom(func(a: Vector2i,b: Vector2i): return _distance(a,Vector2i(3,6)) < _distance(b,Vector2i(3,6)))
    bridge.sort_custom(func(a: Vector2i,b: Vector2i): return _distance(a,CONNECTOR) < _distance(b,CONNECTOR))
    for unit in asgard:
        _add_piece(unit[0],0,unit[1],west.pop_front())
    var chaos := [["Loki",4],["Fenris",4],["Garm",4],["Jormungandr",5],["Surtur",3]]
    for i in range(6):
        chaos.append(["Plomienny gigant",2])
    for unit in chaos:
        _add_piece(unit[0],1,unit[1],bridge.pop_front())
    _add_piece("Thyrm",1,3,ice.pop_front())
    for i in range(6):
        _add_piece("Lodowy gigant",1,2,ice.pop_front())
    log_lines = ["Nowa gra. Ruch Chaosu.", "40 postaci; Burza Freya jest znacznikiem."]
    _mark_rest_danger()
    _refresh()

func _is_bridge(cell: Vector2i) -> bool:
    return cell.x >= 12 and cell.x < COLS and cell.y >= 7 and cell.y < ROWS

func _valid_cell(cell: Vector2i) -> bool:
    if cell.x < 0 or cell.x >= COLS or cell.y < 0 or cell.y >= ROWS or cell in collapsed:
        return false
    if cell == CONNECTOR:
        return true
    if cell.y == 6 and cell.x >= 11:
        return false
    if cell.y >= 7 and cell.x == 11:
        return false
    return true

func _west(cell: Vector2i) -> bool:
    return cell.x < RIVER_BOUNDARY[cell.y]

func _crosses_river(a: Vector2i,b: Vector2i) -> bool:
    return _valid_cell(a) and _valid_cell(b) and _distance(a,b) == 1 and _west(a) != _west(b)

func _neighbors(cell: Vector2i) -> Array[Vector2i]:
    var odd := cell.y & 1
    return [cell+Vector2i(odd,-1),cell+Vector2i(1,0),cell+Vector2i(odd,1),cell+Vector2i(odd-1,1),cell+Vector2i(-1,0),cell+Vector2i(odd-1,-1)]

func _setup_zone(p: Dictionary,cell: Vector2i) -> bool:
    if not _valid_cell(cell) or _hela_lethal(cell,str(p.label)):
        return false
    if p.label in ["Hela","Heimdall","Yggdrasill"]:
        return false
    if int(p.team) == 0:
        return _west(cell)
    if p.label in ["Thyrm","Lodowy gigant"]:
        return _terrain(cell) == "lodowiec"
    return _is_bridge(cell)

func _setup_click(cell: Vector2i) -> void:
    if not _valid_cell(cell):
        return
    var index := _occupied(cell)
    if chosen >= 0 and chosen < pieces.size():
        var p := pieces[chosen]
        if _setup_zone(p,cell):
            if index < 0:
                p.q = cell.x
                p.r = cell.y
                chosen = -1
            elif index != chosen and int(pieces[index].team) == setup_side and _setup_zone(pieces[index],_pos(p)):
                var old := _pos(p)
                pieces[index].q = old.x
                pieces[index].r = old.y
                p.q = cell.x
                p.r = cell.y
                chosen = -1
                _refresh()
                return
    if index >= 0 and int(pieces[index].team) == setup_side and _setup_zone(pieces[index],cell):
        chosen = index
    _refresh()

func _add_piece(label: String, team: int, strength: int, pos: Vector2i) -> void:
    var p := {"label": label, "team": team, "power": strength, "q": pos.x, "r": pos.y, "acted": false}
    R2.init_unit(p)
    p["heal_ready"] = 1
    pieces.append(p)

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
    if dist <= RADIUS and (_valid_cell(best) or bridge_active):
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
    if _is_bridge(cell):
        return "most"
    return "rownina"

func _movement_cells(piece_index: int) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    if piece_index < 0 or piece_index >= pieces.size():
        return result
    var p := pieces[piece_index]
    if attack_phase or p.acted or int(p.team) != current_side or p.label == "Yggdrasill" or p == storm_target:
        return result
    var start := _pos(p)
    if _enemy_near(start,current_side):
        return result
    if advanced and p.label == "Freke/Gere":
        for r in range(ROWS):
            for q in range(COLS):
                var cell := Vector2i(q,r)
                if _valid_cell(cell) and _occupied(cell) < 0 and _distance(start,cell) <= 5:
                    result.append(cell)
        return result
    var limit := R2.movement(p)
    var frontier: Array[Vector2i] = [start]
    var costs := {start: 0}
    while not frontier.is_empty():
        var pos: Vector2i = frontier.pop_front()
        for nxt in _neighbors(pos):
            if not _valid_cell(nxt) or nxt == start:
                continue
            var occupant := _occupied(nxt)
            if occupant >= 0 and int(pieces[occupant].team) != current_side:
                continue
            var cost: int = int(costs[pos]) + 1
            if cost > limit:
                continue
            var river := _crosses_river(pos,nxt) and Rules.river_limits(str(p.label),advanced)
            if river and cost != 1:
                continue
            var stops := river or _enemy_near(nxt,current_side) or Rules.terrain_stops(str(p.label),_terrain(nxt),advanced) or _hela_lethal(nxt,str(p.label))
            if occupant < 0 and nxt not in result:
                result.append(nxt)
            if not stops and cost < limit and (not costs.has(nxt) or cost < int(costs[nxt])):
                costs[nxt] = cost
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
    lore_popup.dialog_text = "PŻ: %d/%d | ATK: %d | OBR: %d" % [p.hp,p.max_hp,R2.attack(p,turn_number),R2.defense(p)] + "\n\n" + str(LORE.get(str(p.label), "Brak opisu tej postaci w dostarczonym tekście."))
    lore_popup.popup_centered(Vector2i(580,240))

func _input(event: InputEvent) -> void:
    if intro_active or not game_started or hela_active or ai_busy or battle_active or (solo and current_side == 1 and not setup_active and retreat_queue.is_empty() and not bridge_active and pool_amount==0):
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
        if game_over or event.position.x > 1044:
            return
        _click_board(_hex_at(event.position))

func _click_board(cell: Vector2i) -> void:
    if intro_active or not game_started or hela_active or ai_busy or battle_active or game_over or cell.x < 0:
        return
    if setup_active:
        _setup_click(cell)
        return
    if bridge_active:
        if not solo:
            _collapse_bridge(cell)
        return
    if pool_amount > 0:
        var index := _occupied(cell)
        if index >= 0 and not (solo and pool_side == 1):
            _allocate_pool(pieces[index])
        return
    if not retreat_queue.is_empty():
        if not (solo and retreat_side == 1):
            _retreat_to(cell)
        return
    if not _valid_cell(cell) or (solo and current_side == 1):
        return
    var occupant := _occupied(cell)
    if not heal_source.is_empty():
        if occupant >= 0:
            _support_heal(heal_source,pieces[occupant])
        heal_source = {}
        _refresh()
        return
    if attack_phase:
        if occupant < 0:
            return
        var p := pieces[occupant]
        if int(p.team) == current_side and not p.acted and p.label != "Yggdrasill":
            if p in attackers:
                attackers.erase(p)
            else:
                attackers.append(p)
            chosen = occupant
        elif int(p.team) == 1-current_side and not attackers.is_empty():
            _combat_group(attackers.duplicate(),p)
            attackers.clear()
            chosen = -1
        _refresh()
        return
    if storm_select and chosen >= 0 and occupant >= 0:
        if _use_storm(pieces[chosen],pieces[occupant]):
            chosen = -1
            storm_select = false
            _refresh()
            return
    if occupant >= 0 and int(pieces[occupant].team) == current_side and not pieces[occupant].acted:
        chosen = occupant
        storm_select = false
        _refresh()
        return
    if chosen < 0:
        return
    if occupant == -1 and cell in _movement_cells(chosen):
        var selected := pieces[chosen]
        selected.q = cell.x
        selected.r = cell.y
        selected.acted = true
        selected.rest_blocked = true
        _add_log("%s: ruch" % selected.label)
        chosen = -1
        storm_select = false
        _apply_hela_hazards()
    _refresh()

func _use_storm(frey: Dictionary,target: Dictionary) -> bool:
    if not advanced or attack_phase or frey.label != "Frey" or frey.acted or int(frey.team) != current_side or int(target.team) != 1-current_side or _distance(_pos(frey),_pos(target)) > 5:
        return false
    frey.acted = true
    frey.rest_blocked = true
    storm_target = target
    _add_log("Burza Freya: %s nie może się poruszyć w następnej fazie ruchu." % target.label)
    return true

func _pos(p: Dictionary) -> Vector2i:
    return Vector2i(int(p.q),int(p.r))

func _enemy_near(cell: Vector2i, side: int) -> bool:
    for p in pieces:
        if int(p.team) == 1-side and _distance(cell,_pos(p)) == 1:
            return true
    return false

func _remove_piece(p: Dictionary) -> void:
    pieces.erase(p)
    chosen = -1
    attackers.erase(p)
    if p == storm_target:
        storm_target = {}
    if p.label == "Loki":
        _win(0)
    elif p.label == "Yggdrasill":
        _win(1)

func _retreat_options(p: Dictionary) -> Array[Vector2i]:
    var options: Array[Vector2i] = []
    var safe: Array[Vector2i] = []
    for cell in _neighbors(_pos(p)):
        if not _valid_cell(cell) or _occupied(cell) >= 0:
            continue
        options.append(cell)
        if not _enemy_near(cell,int(p.team)):
            safe.append(cell)
    return safe if not safe.is_empty() else options

func _queue_retreat(group: Array[Dictionary], side: int) -> void:
    retreat_queue = group.duplicate()
    retreat_side = side
    _prepare_retreat()

func _prepare_retreat() -> void:
    while not retreat_queue.is_empty() and not game_over:
        var p: Dictionary = retreat_queue[0]
        if not pieces.has(p):
            retreat_queue.pop_front()
        elif p.label == "Yggdrasill" or _retreat_options(p).is_empty():
            _add_log("%s: brak odwrotu, −2 PŻ" % p.label)
            _damage(p,2)
            retreat_queue.pop_front()
        else:
            break
    if game_over:
        retreat_queue.clear()
    if retreat_queue.is_empty():
        retreat_side = -1
    _refresh()

func _retreat_to(cell: Vector2i) -> void:
    if retreat_queue.is_empty():
        return
    var p := retreat_queue[0]
    if cell not in _retreat_options(p):
        return
    p.q = cell.x
    p.r = cell.y
    p.rest_blocked = true
    retreat_queue.pop_front()
    _apply_hela_hazards()
    _prepare_retreat()

func _combat(attacker: int,defender: int) -> void:
    var group: Array[Dictionary] = [pieces[attacker]]
    _combat_group(group,pieces[defender])

func _attack_difference(group: Array[Dictionary], d: Dictionary) -> int:
    var total := 0
    var modifier := -1 if _terrain(_pos(d)) == "las" else 0
    var directions: Array[Vector2i] = []
    for a in group:
        total += R2.attack(a,turn_number)
        if _terrain(_pos(a)) == "wzgorza" and _terrain(_pos(d)) != "wzgorza":
            modifier += 1
        if _west(_pos(a)) != _west(_pos(d)):
            modifier -= 1
        var offset := _axial(_pos(a))-_axial(_pos(d))
        if _distance(_pos(a),_pos(d)) == 1:
            directions.append(offset)
        if advanced:
            for supporter in pieces:
                if supporter != a and supporter.team == a.team and _distance(_pos(supporter),_pos(a)) == 1:
                    if supporter.label in ["Odin","Modi"] or (supporter.label=="Surtur" and a.label=="Plomienny gigant") or (supporter.label=="Thyrm" and a.label=="Lodowy gigant"):
                        modifier += 1
    for direction in directions:
        if -direction in directions:
            modifier += 2
            break
    return total-R2.defense(d)+clampi(modifier,-4,4)

func _damage(p: Dictionary, amount: int) -> void:
    if not pieces.has(p) or int(p.team)==2 or amount<=0:
        return
    p.rest_blocked = true
    p.hp = maxi(0,int(p.hp)-amount)
    if p.hp == 0:
        _remove_piece(p)

func _mark_rest_danger() -> void:
    for p in pieces:
        if int(p.team) in [0,1] and _enemy_near(_pos(p),int(p.team)):
            p.rest_blocked = true

func _rest_end_round() -> void:
    _mark_rest_danger()
    for p in pieces:
        if not p.rest_blocked:
            var healed := R2.recover(p,1,false)
            if healed>0:
                _add_log("%s: odpoczynek +%d PŻ" % [p.label,healed])
        p.rest_blocked = false
        p.battle_healed = 0
    _mark_rest_danger()

func _can_command_heal(p: Dictionary) -> bool:
    return pieces.has(p) and int(p.team)==current_side and p.label!="Yggdrasill" and int(p.hp)<int(p.max_hp) and int(p.hp)>0 and not _enemy_near(_pos(p),current_side) and command_points[current_side]>=2 and not attack_phase and not game_over and not setup_active and not hela_active and not bridge_active and pool_amount==0 and retreat_queue.is_empty()

func _command_heal(p: Dictionary) -> bool:
    if not _can_command_heal(p):
        return false
    var gain := R2.recover(p,1,false)
    if gain==0:
        return false
    command_points[current_side] -= 2
    _add_log("%s: leczenie +1 PŻ (2 PD)" % p.label)
    return true

func _can_support(p: Dictionary) -> bool:
    return pieces.has(p) and int(p.team)==current_side and p.label in ["Yggdrasill","Walkirie"] and not attack_phase and not p.acted and turn_number>=int(p.get("heal_ready",1)) and command_points[current_side]>=(3 if p.label=="Yggdrasill" else 2) and not game_over and not setup_active and not hela_active and not bridge_active and pool_amount==0 and retreat_queue.is_empty()

func _support_heal(source: Dictionary,target: Dictionary) -> bool:
    if not _can_support(source):
        return false
    var healed := 0
    if source.label=="Yggdrasill":
        for p in pieces:
            if p!=source and p.team==source.team and _distance(_pos(source),_pos(p))==1:
                healed += R2.recover(p,1,false)
    elif pieces.has(target) and target.team==source.team and _distance(_pos(source),_pos(target))<=2:
        healed = R2.recover(target,2,false)
    if healed==0:
        return false
    command_points[current_side] -= 3 if source.label=="Yggdrasill" else 2
    source.heal_ready = turn_number+3
    source.acted = true
    source.rest_blocked = true
    _add_log("%s: leczenie +%d PŻ" % [source.label,healed])
    return true

func _pool_eligible(p: Dictionary) -> bool:
    return pieces.has(p) and p in pool_queue and int(p.hp)>0 and (not pool_heal or (p.label!="Yggdrasill" and int(p.hp)<int(p.max_hp) and int(p.battle_healed)<2))

func _allocate_pool(p: Dictionary) -> void:
    if pool_amount<=0 or not _pool_eligible(p) or game_over:
        return
    if pool_heal:
        var gain := R2.recover(p,1,true)
        _add_log("%s: zwycięstwo +%d PŻ" % [p.label,gain])
    else:
        _damage(p,1)
    pool_amount -= 1
    _continue_resolution()

func _continue_resolution() -> void:
    if game_over:
        pool_amount = 0
        pool_queue.clear()
        pending_retreat.clear()
        _refresh()
        return
    var eligible: Array[Dictionary] = []
    for p in pool_queue:
        if _pool_eligible(p):
            eligible.append(p)
    if pool_amount>0 and not eligible.is_empty():
        if eligible.size()==1:
            _allocate_pool(eligible[0])
        else:
            _refresh()
        return
    pool_amount = 0
    pool_queue.clear()
    if not pending_retreat.is_empty():
        var group := pending_retreat.duplicate()
        pending_retreat.clear()
        _queue_retreat(group,pending_retreat_side)
    if not game_over:
        _apply_hela_hazards()
    _refresh()

func _combat_group(group: Array[Dictionary], d: Dictionary, forced_roll: int = 0, animate: bool = true) -> bool:
    if group.is_empty() or not attack_phase or game_over or not pieces.has(d) or int(d.team) != 1-current_side or not retreat_queue.is_empty() or pool_amount>0:
        return false
    var unique: Array[Dictionary] = []
    for a in group:
        if a in unique or not pieces.has(a) or int(a.team) != current_side or a.acted or int(a.range)==0 or _distance(_pos(a),_pos(d)) > int(a.range):
            _add_log("Każdy atakujący musi być w zasięgu i nie może walczyć drugi raz.")
            return false
        unique.append(a)
    var roll := forced_roll if forced_roll in range(1,7) else randi_range(1,6)
    var score := _attack_difference(group,d)+roll
    var result := R2.resolve(score)
    for a in group:
        a.acted = true
        a.rest_blocked = true
    d.rest_blocked = true
    _add_log("Atak %d / %s: K6=%d, wynik=%d, straty %d/%d PŻ" % [group.size(),d.label,roll,score,result.a,result.d])
    if not ai_busy and animate:
        battle_active = true
        var battle := BattleView.new()
        add_child(battle)
        battle.finished.connect(func():
            battle_active = false
            _refresh()
        )
        var visual_a := group[0].duplicate()
        visual_a["terrain"] = _terrain(_pos(group[0]))
        visual_a["roll"] = roll
        visual_a["result"] = "BP" if int(result.d)>=int(d.hp) else ("BU" if result.retreat=="d" else ("AU" if result.retreat=="a" else "DRAW"))
        battle.play(visual_a,d.duplicate(),result.winner=="a")
    _damage(d,int(result.d))
    if game_over:
        _refresh()
        return true
    pending_retreat.clear()
    if result.retreat=="a":
        pending_retreat = group.duplicate()
        pending_retreat_side = 1-current_side
    elif result.retreat=="d" and pieces.has(d):
        pending_retreat = [d]
        pending_retreat_side = current_side
    if result.winner=="d" and pieces.has(d):
        var gain := R2.recover(d,int(result.heal),true)
        if gain>0:
            _add_log("%s: zwycięstwo +%d PŻ" % [d.label,gain])
    pool_queue = group.duplicate()
    pool_heal = result.winner=="a"
    pool_side = current_side
    pool_amount = int(result.heal) if pool_heal else int(result.a)
    _continue_resolution()
    return true

func _win(team: int) -> void:
    if game_over:
        return
    game_over = true
    winner = team
    _add_log("KONIEC GRY: wygrywa %s" % ("Asgard" if team == 0 else "Chaos"))

func end_turn() -> void:
    if intro_active or not game_started or game_over or battle_active or hela_active or bridge_active or ai_busy or not retreat_queue.is_empty() or pool_amount>0:
        return
    if setup_active:
        chosen = -1
        if setup_side == 1:
            setup_side = 0
        else:
            setup_active = false
            for p in pieces:
                p.rest_blocked = false
            _mark_rest_danger()
        _refresh()
        return
    if solo and current_side == 1:
        return
    _advance_phase()

func _advance_phase() -> void:
    chosen = -1
    attackers.clear()
    storm_select = false
    heal_source = {}
    ai_delay = 0.35
    if not attack_phase:
        if not storm_target.is_empty() and int(storm_target.team) == current_side:
            storm_target = {}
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

func _mark_hela_trace(cell: Vector2i) -> void:
    if not _valid_cell(cell):
        return
    for trace in hela_traces:
        if int(trace.q)==cell.x and int(trace.r)==cell.y and int(trace.round)==turn_number+1:
            return
    hela_traces.append({"q":cell.x,"r":cell.y,"round":turn_number+1})

func _is_hela_trace(cell: Vector2i, round_number: int) -> bool:
    for trace in hela_traces:
        if int(trace.q)==cell.x and int(trace.r)==cell.y and int(trace.round)==round_number:
            return true
    return false

func _apply_hela_curses() -> void:
    var hela := _hela_piece()
    for p in pieces.duplicate():
        if int(p.team)==2 or _hela_immune(str(p.label)):
            continue
        if _is_hela_trace(_pos(p),turn_number) and int(p.get("hela_trace_damage_round",0))!=turn_number:
            p.hela_trace_damage_round = turn_number
            _add_log("Ślad Heli: %s traci 1 PŻ." % p.label)
            _damage(p,1)
            if game_over:
                return
            if not pieces.has(p):
                continue
        if (hela_active or bridge_active) and not hela.is_empty() and _distance(_pos(p),_pos(hela))==2:
            if int(p.get("hela_curse_round",0))!=turn_number+1:
                p.hela_curse_round = turn_number+1
                _add_log("Klątwa Heli: %s, -1 ATK w następnej rundzie." % p.label)

func _apply_hela_hazards() -> void:
    _mark_rest_danger()
    if game_over:
        return
    for p in pieces.duplicate():
        if _hela_lethal(_pos(p), str(p.label)):
            _add_log("Hela eliminuje: %s" % p.label)
            _remove_piece(p)
            if game_over:
                return
    _apply_hela_curses()

# Fixed board directions, independent of camera: NE, E, SE, SW, W, NW.
func _hela_destination(cell: Vector2i, die: int) -> Vector2i:
    var odd := cell.y & 1
    var offsets: Array[Vector2i] = [Vector2i(odd,-1), Vector2i(1,0), Vector2i(odd,1), Vector2i(odd-1,1), Vector2i(-1,0), Vector2i(odd-1,-1)]
    var target := cell + offsets[die-1]
    if not _valid_cell(target):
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
    _mark_hela_trace(_pos(hela))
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
    if game_over:
        _refresh()
        return
    bridge_active = true
    bridge_remaining = mini(2,_bridge_cells().size())
    if bridge_remaining == 0:
        _next_round()
    else:
        _add_log("Chaos wybiera dwa pola mostu do usunięcia.")
        _refresh()

func _bridge_cells() -> Array[Vector2i]:
    var cells: Array[Vector2i] = []
    for r in range(7,ROWS):
        for q in range(12,COLS):
            var cell := Vector2i(q,r)
            if _valid_cell(cell):
                cells.append(cell)
    return cells

func _collapse_bridge(cell: Vector2i) -> void:
    if not bridge_active or game_over or cell not in _bridge_cells():
        return
    collapsed.append(cell)
    var index := _occupied(cell)
    if index >= 0:
        _add_log("Odchłań pochłania %s" % pieces[index].label)
        if pieces[index].label=="Hela":
            pieces[index].q = hela_home.x
            pieces[index].r = hela_home.y
            _apply_hela_hazards()
        else:
            _remove_piece(pieces[index])
    bridge_remaining -= 1
    if game_over:
        bridge_active = false
    elif bridge_remaining == 0:
        _next_round()
    _refresh()

func _next_round() -> void:
    bridge_active = false
    bridge_remaining = 0
    current_side = 1
    attack_phase = false
    _rest_end_round()
    turn_number += 1
    for i in range(hela_traces.size()-1,-1,-1):
        var trace: Dictionary = hela_traces[i]
        if int(trace.round)<turn_number or not _valid_cell(Vector2i(int(trace.q),int(trace.r))):
            hela_traces.remove_at(i)
    for side in range(2):
        var income := 4
        for p in pieces:
            if int(p.team)==side and p.label==("Odin" if side==0 else "Loki"):
                income += 1
        command_points[side] = mini(8,command_points[side]+income)
    for p in pieces:
        if int(p.team) == current_side:
            p.acted = false
    _apply_hela_hazards()
    ai_delay = 0.35
    _refresh()

func _process(delta: float) -> void:
    if intro_active or not game_started or battle_active or setup_active or game_over:
        return
    if pool_amount>0:
        if solo and pool_side==1:
            var candidates: Array[Dictionary] = []
            for p in pool_queue:
                if _pool_eligible(p):
                    candidates.append(p)
            candidates.sort_custom(func(a: Dictionary,b: Dictionary): return int(a.hp)<int(b.hp) if pool_heal else int(a.hp)>int(b.hp))
            if not candidates.is_empty():
                _allocate_pool(candidates[0])
            else:
                _continue_resolution()
        return
    if not retreat_queue.is_empty():
        if solo and retreat_side == 1:
            var p := retreat_queue[0]
            var options := _retreat_options(p)
            options.sort_custom(func(a: Vector2i,b: Vector2i): return int(_hela_lethal(a,str(p.label))) > int(_hela_lethal(b,str(p.label))))
            if not options.is_empty():
                _retreat_to(options[0])
        return
    if hela_active:
        _tick_hela(delta)
        return
    if bridge_active:
        if solo:
            var options := _bridge_cells()
            options.sort_custom(func(a: Vector2i,b: Vector2i): return _bridge_score(a) > _bridge_score(b))
            if not options.is_empty():
                _collapse_bridge(options[0])
        return
    if not solo or current_side != 1 or ai_busy:
        ai_delay = 0.35
        return
    ai_delay -= delta
    if ai_delay > 0.0:
        return
    ai_busy = true
    if attack_phase:
        for d in pieces.duplicate():
            if int(d.team) != 0:
                continue
            var group: Array[Dictionary] = []
            for p in pieces:
                if int(p.team) == 1 and not p.acted and _distance(_pos(p),_pos(d)) <= int(p.range):
                    group.append(p)
            if not group.is_empty():
                _combat_group(group,d)
                break
        if game_over:
            ai_busy = false
            _refresh()
            return
        ai_busy = false
        for p in pieces:
            if not p.acted and int(p.team) == 1:
                for d in pieces:
                    if int(d.team) == 0 and _distance(_pos(p),_pos(d)) <= int(p.range):
                        _refresh()
                        return
        if retreat_queue.is_empty() and pool_amount==0 and not game_over:
            _advance_phase()
        else:
            _refresh()
        return
    var snapshot := pieces.duplicate()
    for p in snapshot:
        if game_over:
            break
        if not pieces.has(p) or int(p.team) != 1 or p.acted:
            continue
        if int(p.hp)<int(p.max_hp) and not _is_bridge(_pos(p)) and not _enemy_near(_pos(p),1):
            _command_heal(p)
            if R2.heavy(p) and not p.rest_blocked and not _hela_lethal(_pos(p),str(p.label)):
                continue
        var goal := Vector2i(2,9)
        for d in pieces:
            if d.label == "Yggdrasill":
                goal = _pos(d)
        if _is_bridge(_pos(p)):
            goal = CONNECTOR
        var best := _pos(p)
        var options := _movement_cells(pieces.find(p))
        if difficulty == 0 and not options.is_empty():
            best = options.pick_random()
        else:
            for cell in options:
                if _ai_move_score(cell,goal,p) > _ai_move_score(best,goal,p):
                    best = cell
        if best != _pos(p):
            p.rest_blocked = true
        p.q = best.x
        p.r = best.y
        p.acted = true
        _apply_hela_hazards()
    ai_busy = false
    if not game_over:
        _advance_phase()
    else:
        _refresh()

func _bridge_score(cell: Vector2i) -> int:
    var score := _distance(cell,CONNECTOR)
    var occupant := _occupied(cell)
    if occupant >= 0:
        score += 100 if int(pieces[occupant].team) == 0 else -100
        if pieces[occupant].label == "Loki":
            score -= 10000
    return score

func _ai_move_score(cell: Vector2i, goal: Vector2i, p: Dictionary) -> float:
    var score := -float(_distance(cell,goal))
    if _hela_lethal(cell,str(p.label)):
        score -= 100.0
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
    elif setup_active:
        info = "Rozstawienie: %s" % ("Asgard" if setup_side == 0 else "Chaos")
    elif bridge_active:
        info = "CHAOS — rozpad mostu\nPozostało pól: %d" % bridge_remaining
    elif pool_amount>0:
        info = "%s: rozdziel %d PŻ %s" % ["Asgard" if pool_side==0 else "Chaos",pool_amount,"leczenia" if pool_heal else "obrażeń"]
    elif not retreat_queue.is_empty():
        info = "%s wybiera odwrót:\n%s" % ["Asgard" if retreat_side == 0 else "Chaos",retreat_queue[0].label]
    elif hela_active:
        info = "HELA — ruch %d/3\nRunda: %d" % [mini(hela_steps+1,3), turn_number]
        if hela_pending_roll != 0:
            info += "\nK6 = %d; decyzja Chaosu" % hela_pending_roll
    if chosen >= 0 and chosen < pieces.size():
        var p := pieces[chosen]
        info += "\n%s: %d/%d PŻ\nATK %d | OBR %d" % [p.label,p.hp,p.max_hp,R2.attack(p,turn_number),R2.defense(p)]
        if int(p.get("hela_curse_round",0))==turn_number:
            info += "\nKlątwa Heli: -1 ATK"
        elif int(p.get("hela_curse_round",0))==turn_number+1:
            info += "\nKlątwa Heli: następna runda"
        if not p.rest_blocked and not _enemy_near(_pos(p),int(p.team)) and int(p.hp)<int(p.max_hp) and p.label!="Yggdrasill":
            info += "\nOdpoczynek: możliwy"
    if game_started:
        info += "\nPD: %d" % command_points[current_side]
    if game_over:
        info += "\nWygrywa: %s" % ("Asgard" if winner == 0 else "Chaos")
    status_label.text = info
    var locked := intro_active or hela_active or bridge_active or battle_active or ai_busy or not retreat_queue.is_empty() or pool_amount>0
    var selected: Dictionary = pieces[chosen] if chosen>=0 and chosen<pieces.size() else {}
    heal_button.visible = not locked and not selected.is_empty() and _can_command_heal(selected) and not (solo and current_side==1)
    skill_heal_button.visible = not locked and not selected.is_empty() and _can_support(selected) and not (solo and current_side==1)
    skill_heal_button.text = "Wybierz rannego sojusznika" if not heal_source.is_empty() else "Zdolność leczenia"
    button_end.disabled = not game_started or game_over or locked or (solo and current_side == 1 and not setup_active)
    button_end.text = "Zatwierdź rozstawienie" if setup_active else "Koniec fazy"
    storm_button.visible = advanced and not attack_phase and not locked and not setup_active and chosen >= 0 and chosen < pieces.size() and pieces[chosen].label == "Frey" and not pieces[chosen].acted
    storm_button.text = "Wybierz cel burzy" if storm_select else "Burza Freya"
    if not attackers.is_empty():
        status_label.text += "\nAtakujący: %d" % attackers.size()
    button_new.disabled = locked
    button_load.disabled = locked
    button_save.disabled = locked or not game_started or setup_active
    mode_picker.disabled = locked or setup_active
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
    if intro_active or not game_started or hela_active or bridge_active or setup_active or ai_busy or battle_active or not retreat_queue.is_empty() or pool_amount>0:
        return
    var void_data: Array = []
    for cell in collapsed:
        void_data.append([cell.x,cell.y])
    var data := {"hela_traces":hela_traces,"command_points":command_points,"pieces": pieces, "side": current_side, "turn": turn_number, "over": game_over, "solo": solo, "difficulty": difficulty, "free_disengage": free_disengage, "disengage_option": disengage_picker.selected, "advanced": advanced, "attack_phase": attack_phase, "hela_home_q": hela_home.x, "hela_home_r": hela_home.y, "heimdall_home": [heimdall_home.x,heimdall_home.y], "collapsed": void_data, "storm_index": pieces.find(storm_target), "winner": winner}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        _add_log("Nie udalo sie zapisac gry.")
        return
    file.store_string(JSON.stringify(data))
    file.close()
    _add_log("Zapisano gre.")
    _refresh()

func load_game() -> void:
    if intro_active or hela_active or bridge_active or ai_busy or battle_active or not retreat_queue.is_empty() or pool_amount>0:
        return
    if not FileAccess.file_exists(SAVE_PATH):
        _add_log("Nie znaleziono zapisu.")
        _refresh()
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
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
    command_points = [clampi(int(parsed.get("command_points",[5,5])[0]),0,8),clampi(int(parsed.get("command_points",[5,5])[1]),0,8)]
    hela_traces.clear()
    for trace in parsed.get("hela_traces",[]):
        if trace is Dictionary and trace.has("q") and trace.has("r") and trace.has("round"):
            hela_traces.append(trace)
    heal_source = {}
    game_started = true
    setup_active = false
    attackers.clear()
    storm_select = false
    collapsed.clear()
    for cell in parsed.get("collapsed",[]):
        collapsed.append(Vector2i(int(cell[0]),int(cell[1])))
    var home: Array = parsed.get("heimdall_home",[9,7])
    heimdall_home = Vector2i(int(home[0]),int(home[1]))
    winner = int(parsed.get("winner",-1))
    var storm_index := int(parsed.get("storm_index",-1))
    storm_target = pieces[storm_index] if storm_index >= 0 and storm_index < pieces.size() else {}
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
    free_disengage = false
    disengage_picker.select(0)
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
    draw_string(ThemeDB.fallback_font, Vector2(45, 54), "RAGNAROK", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("#f5d490"))
    draw_string(ThemeDB.fallback_font, Vector2(47, 82), "1 lub 2 graczy — plansza testowa mechaniki", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b5bfd0"))
    for row in range(ROWS):
        for col in range(COLS):
            var cell := Vector2i(col, row)
            if not _valid_cell(cell):
                continue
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
            elif cell == heimdall_home:
                base = Color("#527b9e")
            elif cell == CONNECTOR:
                base = Color("#e8cf8c")
            draw_colored_polygon(corners, base)
            if _is_hela_trace(cell,turn_number) or _is_hela_trace(cell,turn_number+1):
                draw_colored_polygon(corners,Color(0.35,0.07,0.52,0.60))
                draw_arc(center,30,0,TAU,32,Color("#df9bff"),3)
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
    for r in range(ROWS):
        for q in range(COLS):
            var a := Vector2i(q,r)
            if not _valid_cell(a):
                continue
            for b in _neighbors(a):
                if _crosses_river(a,b) and _west(a):
                    var mid := (_center(a)+_center(b))*0.5
                    var tangent := (_center(b)-_center(a)).normalized().orthogonal()*RADIUS*0.5
                    draw_line(mid-tangent,mid+tangent,Color("#48b6ef"),5)
    if pool_amount>0:
        for p in pool_queue:
            if _pool_eligible(p):
                draw_arc(_center(_pos(p)),29,0,TAU,32,Color("#88ffb2") if pool_heal else Color("#ff7777"),4)
    if bridge_active:
        for cell in _bridge_cells():
            draw_arc(_center(cell),29,0,TAU,32,Color("#ffb05e"),3)
    if not retreat_queue.is_empty():
        draw_arc(_center(_pos(retreat_queue[0])),30,0,TAU,32,Color.WHITE,4)
        for cell in _retreat_options(retreat_queue[0]):
            draw_circle(_center(cell),13,Color("#f1e28b"))
    for a in attackers:
        if pieces.has(a):
            draw_arc(_center(_pos(a)),30,0,TAU,32,Color("#ffda79"),4)
    if not attackers.is_empty():
        for p in pieces:
            if int(p.team) != 1-current_side:
                continue
            var legal := true
            for a in attackers:
                if _distance(_pos(a),_pos(p)) > int(a.range):
                    legal = false
            if legal:
                draw_arc(_center(_pos(p)),29,0,TAU,32,Color("#ff5555"),3)
    if storm_select and chosen >= 0 and chosen < pieces.size():
        for p in pieces:
            if int(p.team) == 1-current_side and _distance(_pos(pieces[chosen]),_pos(p)) <= 5:
                draw_arc(_center(_pos(p)),29,0,TAU,32,Color("#a3d8ff"),4)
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
            if attack_phase and int(enemy.team) == 1 - current_side and _distance(_pos(selected),_pos(enemy)) <= int(selected.range) and not selected.acted:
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
        var codes := {"Loki":"LK","Lodowy gigant":"LG","Plomienny gigant":"PG","Frey":"FR","Freke/Gere":"FG","Forseti":"FO","Heimdall":"HE","Hela":"HL","Thyrm":"TY","Thor":"TH","Tyr":"TR","Walkirie":"WA","Wojownicy":"WO","Magni":"MA","Modi":"MO"}
        var letter := str(codes.get(p.label,str(p.label).substr(0,2).to_upper()))
        draw_string(ThemeDB.fallback_font, location + Vector2(-12, 3), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
        if chosen >= 0 and chosen < pieces.size() and pieces[chosen] == p:
            draw_string(ThemeDB.fallback_font, location + Vector2(-4, 18), ("%d/%d" % [p.hp,p.max_hp]) if team != 2 else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#fff1bb"))
        if p == storm_target:
            draw_arc(location,25,0,TAU,32,Color("#a3d8ff"),3)
        if p.acted:
            draw_line(location + Vector2(-16, -16), location + Vector2(16, 16), Color(0.8, 0.8, 0.8, 0.65), 2)
    if hover_hex.x >= 0:
        draw_arc(_center(hover_hex), 30, 0, TAU, 40, Color(1, 1, 1, 0.35), 2)
    draw_rect(Rect2(24, 704, 1000, 170), Color("#152235"), true)
    draw_string(ThemeDB.fallback_font, Vector2(40, 740), "DZIENNIK ROZGRYWKI", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e8cb85"))
    for n in range(log_lines.size()):
        draw_string(ThemeDB.fallback_font, Vector2(45, 767 + 19 * n), log_lines[n], HORIZONTAL_ALIGNMENT_LEFT, 940, 14, Color("#dce4ef"))
