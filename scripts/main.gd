extends Control
## Grywalny prototyp. Reguly walki i rozmieszczenie SA TYMCZASOWE.
const BoardData = preload("res://scripts/board_30x30.gd")
const RainbowBridge = preload("res://scripts/rainbow_bridge.gd")
var bridge := RainbowBridge.new()
const COLS := BoardData.COLS
const ROWS := BoardData.ROWS
# Fit the 30x30 coordinate grid above the existing game log.
const RADIUS := 13.0
const DX := RADIUS * 1.7320508075688772
const DY := RADIUS * 1.5
const ORIGIN := Vector2(192, 116)
const SAVE_PATH := "user://ragnarok_rainbow_bridge_v1.json"
var intro_overlay: Control
const BLUE := Color("#6ab9e8")
const GOLD := Color("#f0be59")
const COUNTER_TOP := "res://assets/packs/default/board/counters/counter_top.png"
const ABILITY_MARKERS := "res://assets/packs/default/effects/ability_markers/ability_markers.tscn"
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
var ability_markers: Node2D

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS
    if ResourceLoader.exists(COUNTER_TOP, "Texture2D"):
        counter_top = load(COUNTER_TOP) as Texture2D
    if ResourceLoader.exists(ABILITY_MARKERS, "PackedScene"):
        var marker_scene := load(ABILITY_MARKERS) as PackedScene
        if marker_scene != null:
            ability_markers = marker_scene.instantiate() as Node2D
            ability_markers.set("hex_radius", RADIUS)
            add_child(ability_markers)
    _setup_controls()
    var music := AudioStreamPlayer.new()
    add_child(music)
    music.stream = preload("res://scripts/audio_factory.gd").sound("music")
    music.volume_db = -14
    new_game()
    if DisplayServer.get_name() != "headless" and OS.get_environment("RAGNAROK_SKIP_INTRO") != "1":
        # Load the only cinematic on demand so headless art checks need not
        # initialize its Forward+ resources. Never fall back to the old intro.
        var cinematic := load("res://scripts/intro.gd") as Script
        if cinematic != null and cinematic.can_instantiate():
            intro_overlay = cinematic.new() as Control
        if intro_overlay != null:
            intro_overlay.tree_exited.connect(func():
                if is_instance_valid(music) and music.is_inside_tree():
                    music.play())
            add_child(intro_overlay)
        else:
            push_error("Latest cinematic cannot be instantiated; check Godot 4.7.2 and import log.")
            _add_log("Błąd nowego intro — sprawdź log Godot.")
            _refresh()
            music.play()
    else:
        music.play()

func _setup_controls() -> void:
    var panel := PanelContainer.new()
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
    subtitle.text = "Plansza 30 × 30  |  prototyp zasad"
    stack.add_child(subtitle)
    status_label = Label.new()
    status_label.custom_minimum_size.y = 120
    status_label.add_theme_font_size_override("font_size", 18)
    stack.add_child(status_label)
    mode_picker = OptionButton.new()
    mode_picker.add_item("1 gracz — Asgard kontra komputer")
    mode_picker.add_item("2 graczy — lokalnie")
    stack.add_child(mode_picker)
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
    terrain_help.tooltip_text = "Zolty: rownina\nZielony: las\nNiebieski: rzeka\nBrazowy: wzgorza\nJasnoniebieski: lodowiec\nPomaranczowy: Tęczowy Most\nJasnożółty: łącznik\nCiemne tło: otchłań\nNiebieskie zetony: Odin\nZlote zetony: Loki"
    var note := Label.new()
    note.text = "KLIKNIJ ZETON, POTEM HEKS.\nNiebieski = ruch (do 2 pol).\nCzerwony = atak (sasiednie pole).\n\nEncore: czesciowa implementacja."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(note)

func _new_button(parent: Node, title: String) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size.y = 44
    parent.add_child(b)
    return b

func new_game() -> void:
    if ai_busy or battle_active:
        return
    pieces.clear()
    bridge.configure(randi_range(0, RainbowBridge.CONNECTORS.size()-1))
    hover_hex = Vector2i(-1,-1)
    solo = mode_picker.selected == 0
    difficulty = difficulty_picker.selected
    free_disengage = disengage_picker.selected == 1 or (disengage_picker.selected == 0 and difficulty <= 1)
    advanced = rule_picker.selected == 0
    current_side = 1
    attack_phase = false
    turn_number = 1
    chosen = -1
    game_over = false
    var starts := bridge.island.duplicate()
    starts.sort_custom(func(a: Vector2i,b: Vector2i): return _distance(a,bridge.connector) < _distance(b,bridge.connector))
    var island_index := 0
    for spawn in BoardData.STARTS:
        var cell := Vector2i(int(spawn.q),int(spawn.r))
        if int(spawn.team) == 1 and str(spawn.label) != "Lodowy gigant":
            cell = starts[island_index]
            island_index += 1
        _add_piece(str(spawn.label),int(spawn.team),int(spawn.power),cell)
    log_lines = ["Nowa gra. Ruch Chaosu.", "Tęczowy Most: wariant %d. Dwie tury ochronne." % (bridge.variant+1)]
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
    if bridge.valid(best) and Geometry2D.is_point_in_polygon(mouse, _hex_corners(_center(best), RADIUS)):
        return best
    return Vector2i(-1, -1)

func _hex_corners(center: Vector2, radius: float) -> PackedVector2Array:
    var corners := PackedVector2Array()
    for k in range(6):
        var angle := deg_to_rad(float(60 * k - 90))
        corners.append(center + Vector2(cos(angle), sin(angle)) * radius)
    return corners

func _neon_hex(center: Vector2, tint: Color, strength: float = 1.0) -> void:
    var corners := _hex_corners(center, RADIUS * 0.94)
    corners.append(corners[0])
    draw_polyline(corners, Color(tint, 0.15 * strength), 5.0, true)
    draw_polyline(corners, Color(tint, 0.45 * strength), 2.8, true)
    draw_polyline(corners, Color(tint, strength), 1.25, true)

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
    if not bridge.valid(cell):
        return "void"
    if cell == bridge.connector:
        return "lacznik"
    if cell in bridge.island:
        return "most"
    var terrain := BoardData.terrain(cell)
    return "rownina" if terrain == "most" else terrain

func _collapse_after_round(completed_round: int) -> void:
    var removed := bridge.collapse(completed_round)
    if removed.is_empty():
        return
    chosen = -1
    hover_hex = Vector2i(-1,-1)
    _add_log("Tęczowy Most: rozpad %d pól; pozostało %d." % [removed.size(),bridge.remaining().size()])
    for p in pieces.duplicate():
        if _pos(p) in removed:
            _add_log("%s: utracony w odchłani." % p.label)
            _remove_piece(p)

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
                if not bridge.valid(nxt) or _distance(pos, nxt) != 1 or costs.has(nxt) or _occupied(nxt) >= 0:
                    continue
                var cost: int = int(costs[pos]) + 1
                if cost > 2:
                    continue
                costs[nxt] = cost
                result.append(nxt)
                if not _enemy_near(nxt,current_side) and not Rules.terrain_stops(str(p.label),_terrain(nxt),advanced) and not (_terrain(nxt) == "rzeka" and Rules.river_limits(str(p.label),advanced)):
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
    if is_instance_valid(intro_overlay):
        return
    if battle_active or (solo and current_side == 1):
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
    if not bridge.valid(cell):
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
    elif _can_attack(selected, pieces[occupant]):
        _combat(chosen, occupant)
        chosen = -1
    _refresh()

func _pos(p: Dictionary) -> Vector2i:
    return Vector2i(int(p.q),int(p.r))

func _can_attack(attacker: Dictionary, defender: Dictionary) -> bool:
    return (
        attack_phase and not attacker.acted and attacker.label != "Yggdrasill"
        and int(defender.team) == 1 - current_side
        and _distance(_pos(attacker), _pos(defender)) <= Rules.attack_range(str(attacker.label), advanced)
    )

func _show_board_markers() -> bool:
    return not game_over and not battle_active and chosen >= 0 and chosen < pieces.size()

func _update_ability_markers() -> void:
    if ability_markers == null:
        return
    if not _show_board_markers():
        ability_markers.hide()
        return
    var moves := PackedVector2Array()
    for cell in _movement_cells(chosen):
        moves.append(_center(cell))
    var selected := pieces[chosen]
    var targets := PackedVector2Array()
    for defender in pieces:
        if _can_attack(selected, defender):
            targets.append(_center(_pos(defender)))
    ability_markers.show_cells(_center(_pos(selected)), moves, targets)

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
            if not bridge.valid(cell) or _distance(cell,_pos(p)) != 1 or _occupied(cell) >= 0:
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
        battle.finished.connect(func(): battle_active = false)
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

func _win(team: int) -> void:
    game_over = true
    _add_log("KONIEC GRY: wygrywa %s" % ("Odin" if team == 0 else "Loki"))

func end_turn() -> void:
    if game_over or battle_active or ai_busy:
        return
    if not attack_phase:
        attack_phase = true
    else:
        attack_phase = false
        current_side = 1-current_side
        if current_side == 1:
            _collapse_after_round(turn_number)
            if not game_over:
                turn_number += 1
    for p in pieces:
        if int(p.team) == current_side:
            p.acted = false
    chosen = -1
    _refresh()

func _process(_delta: float) -> void:
    if is_instance_valid(intro_overlay) or not solo or current_side != 1 or game_over or battle_active or ai_busy:
        return
    ai_busy = true
    await get_tree().create_timer(0.35).timeout
    if not solo or current_side != 1 or game_over:
        ai_busy = false
        return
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
            var goal := BoardData.map_legacy(Vector2i(2,9))
            for d in pieces:
                if d.label == "Yggdrasill":
                    goal = _pos(d)
            var best := _pos(p)
            var options := _movement_cells(idx)
            if difficulty == 0 and not options.is_empty() and _pos(p) not in bridge.island and _pos(p) != bridge.connector:
                best = options.pick_random()
            else:
                for cell in options:
                    if _ai_move_score(cell,goal,p) > _ai_move_score(best,goal,p):
                        best = cell
            p.q = best.x
            p.r = best.y
            p.acted = true
    ai_busy = false
    end_turn()

func _ai_move_score(cell: Vector2i, goal: Vector2i, p: Dictionary) -> float:
    if _pos(p) in bridge.island or _pos(p) == bridge.connector:
        if RainbowBridge.mainland(cell):
            return 100.0 - float(_distance(cell,goal))
        return -float(_distance(cell,bridge.connector))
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
    var side := "ODIN" if current_side == 0 else "LOKI"
    var info := "%s — %s\nRunda: %d" % [side, "atak" if attack_phase else "ruch", turn_number]
    var remaining := bridge.remaining().size()
    var phase := "zniknął" if remaining == 0 else ("ochrona: %d tur" % (3-turn_number) if turn_number <= 2 else "rozpad: 3/turę")
    info += "\nMost: %d pól | %s" % [remaining,phase]
    if chosen >= 0 and chosen < pieces.size():
        info += "\nWybrano: %s (sila %d)" % [pieces[chosen].label, pieces[chosen].power]
    if game_over:
        info += "\nKONIEC ROZGRYWKI"
    status_label.text = info
    button_end.disabled = game_over or (solo and current_side == 1)
    _update_ability_markers()
    queue_redraw()

func save_game() -> void:
    if ai_busy or battle_active:
        return
    var data := {"bridge":bridge.snapshot(), "board_columns": COLS, "board_rows": ROWS, "pieces": pieces, "side": current_side, "turn": turn_number, "over": game_over, "solo": solo, "difficulty": difficulty, "free_disengage": free_disengage, "disengage_option": disengage_picker.selected, "advanced": advanced, "attack_phase": attack_phase}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        _add_log("Nie udalo sie zapisac gry.")
        return
    file.store_string(JSON.stringify(data))
    file.close()
    _add_log("Zapisano gre.")
    _refresh()

func load_game() -> void:
    if ai_busy or battle_active:
        return
    if not FileAccess.file_exists(SAVE_PATH):
        _add_log("Brak zapisu Tęczowego Mostu. Starsze zapisy zachowano osobno.")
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
    if int(parsed.get("board_columns", 0)) != COLS or int(parsed.get("board_rows", 0)) != ROWS or not (parsed["pieces"] is Array):
        _add_log("Zapis nie odpowiada planszy 30×30.")
        _refresh()
        return
    var restored := RainbowBridge.new()
    if not restored.restore(parsed.get("bridge")):
        _add_log("Bledny zapis Tęczowego Mostu.")
        _refresh()
        return
    var loaded: Array = parsed["pieces"]
    var checked: Array[Dictionary] = []
    var occupied := {}
    for p in loaded:
        if not (p is Dictionary and p.has("label") and p.has("q") and p.has("r") and p.has("power") and p.has("team")):
            _add_log("Bledny zapis jednostek.")
            _refresh()
            return
        var cell := Vector2i(int(p.q), int(p.r))
        if not restored.valid(cell) or occupied.has(cell):
            _add_log("Bledne pole jednostki w zapisie.")
            _refresh()
            return
        occupied[cell] = true
        checked.append(p)
    bridge = restored
    pieces = checked
    hover_hex = Vector2i(-1,-1)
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
    _refresh()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1422"))
    draw_string(ThemeDB.fallback_font, Vector2(45, 54), "VIKING GODS  •  RAGNAROK", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("#f5d490"))
    draw_string(ThemeDB.fallback_font, Vector2(47, 82), "30 × 30 • Tęczowy Most — główna mechanika gry", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b5bfd0"))
    for row in range(ROWS):
        for col in range(COLS):
            var cell := Vector2i(col, row)
            if not bridge.valid(cell):
                continue
            var center := _center(cell)
            var corners := _hex_corners(center, RADIUS)
            var type := _terrain(cell)
            var base := Color("#cba85b")
            match type:
                "las": base = Color("#477c52")
                "wzgorza": base = Color("#96764d")
                "rzeka": base = Color("#367eaf")
                "lodowiec": base = Color("#b3dfea")
                "most": base = Color("#c77735")
                "lacznik": base = Color("#e8cf8c")
            draw_colored_polygon(corners, base)
            for k in range(6):
                draw_line(corners[k], corners[(k + 1) % 6], Color("#27353a"), 0.8)
            if type == "las":
                draw_circle(center + Vector2(0, -1.5), 4.5, Color("#244b38"))
                draw_circle(center + Vector2(-2.5, 0), 3.0, Color("#2d6943"))
            elif type == "lodowiec":
                draw_line(center + Vector2(-5, 4), center + Vector2(0, -5), Color("#ecfaff"), 1.2)
                draw_line(center + Vector2(0, -5), center + Vector2(5, 4), Color("#ecfaff"), 1.2)
            elif type == "wzgorza":
                draw_line(center + Vector2(-6, 4), center + Vector2(-1, -4), Color("#dfc59c"), 1.2)
                draw_line(center + Vector2(-1, -4), center + Vector2(6, 4), Color("#dfc59c"), 1.2)
    # Coordinate ticks confirm actual 30 columns and 30 rows.
    for q in range(COLS):
        draw_string(ThemeDB.fallback_font, _center(Vector2i(q, 0)) + Vector2(-5, -17), str(q+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b5bfd0"))
    for r in range(ROWS):
        draw_string(ThemeDB.fallback_font, Vector2(156, _center(Vector2i(0, r)).y + 3), str(r+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#b5bfd0"))
    if ability_markers == null and _show_board_markers():
        var selected := pieces[chosen]
        _neon_hex(_center(_pos(selected)), Color("#4cdeff"))
        for cell in _movement_cells(chosen):
            _neon_hex(_center(cell), Color("#4cdeff"), 0.45)
        for defender in pieces:
            if _can_attack(selected, defender):
                _neon_hex(_center(_pos(defender)), Color("#ff5555"))
    for p in pieces:
        var team: int = int(p.team)
        var location := _center(Vector2i(int(p.q), int(p.r)))
        var tint := BLUE if team == 0 else (GOLD if team == 1 else Color("#bc9cc7"))
        if counter_top != null:
            var footprint := Rect2(location - Vector2(9, 9), Vector2(18, 18))
            draw_texture_rect(counter_top, Rect2(footprint.position + Vector2(1, 1), footprint.size), false, Color(0, 0, 0, 0.42))
            draw_texture_rect(counter_top, footprint, false, tint.darkened(0.38))
        else:
            draw_circle(location + Vector2(1, 2), 9.5, Color(0, 0, 0, 0.42))
            draw_circle(location, 9.5, Color("#1b2834"))
            draw_arc(location, 9.5, 0, TAU, 24, tint, 1.2)
            draw_circle(location, 7.0, tint.darkened(0.55))
        var letter := str(p.label).substr(0, 2).to_upper()
        draw_string(ThemeDB.fallback_font, location + Vector2(-6, 0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
        draw_string(ThemeDB.fallback_font, location + Vector2(-2.5, 8), str(p.power) if team != 2 else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff1bb"))
        if p.acted:
            draw_line(location + Vector2(-6, -6), location + Vector2(6, 6), Color(0.8, 0.8, 0.8, 0.65), 1)
    if hover_hex.x >= 0:
        var outline := _hex_corners(_center(hover_hex), RADIUS * 0.95)
        outline.append(outline[0])
        draw_polyline(outline, Color(1, 1, 1, 0.55), 1.0, true)
    draw_rect(Rect2(24, 704, 1000, 170), Color("#152235"), true)
    draw_string(ThemeDB.fallback_font, Vector2(40, 740), "DZIENNIK ROZGRYWKI", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e8cb85"))
    for n in range(log_lines.size()):
        draw_string(ThemeDB.fallback_font, Vector2(45, 767 + 19 * n), log_lines[n], HORIZONTAL_ALIGNMENT_LEFT, 940, 14, Color("#dce4ef"))
