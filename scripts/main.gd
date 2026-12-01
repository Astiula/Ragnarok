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
const DARK := Color("#07121e")
var pieces: Array[Dictionary] = []
var current_side := 0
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

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS
    _setup_controls()
    new_game()
    var intro = preload("res://scripts/intro.gd").new()
    add_child(intro)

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
    subtitle.text = "Wersja 0.1  |  prototyp zasad"
    stack.add_child(subtitle)
    status_label = Label.new()
    status_label.custom_minimum_size.y = 95
    status_label.add_theme_font_size_override("font_size", 18)
    stack.add_child(status_label)
    button_end = _new_button(stack, "Koniec tury")
    button_end.pressed.connect(end_turn)
    button_new = _new_button(stack, "Nowa gra")
    button_new.pressed.connect(new_game)
    button_save = _new_button(stack, "Zapisz gre")
    button_save.pressed.connect(save_game)
    button_load = _new_button(stack, "Wczytaj gre")
    button_load.pressed.connect(load_game)
    var combat_help := _new_button(stack, "Tabela walki")
    combat_help.tooltip_text = "Tabela prototypu (nie TSR)\nK6 + sila ataku - sila obrony >= 5: obronca pokonany.\nPonizej 5: atak odparty."
    var terrain_help := _new_button(stack, "Legenda")
    terrain_help.tooltip_text = "Zolty: rownina\nZielony: las\nNiebieski: rzeka\nBrazowy: wzgorza\nJasnoniebieski: lodowiec\nPomaranczowy: most\nNiebieskie zetony: Odin\nZlote zetony: Loki"
    var note := Label.new()
    note.text = "KLIKNIJ ZETON, POTEM HEKS.\nZielony = ruch (do 2 pol).\nCzerwony = atak (sasiednie pole).\n\nWalka i teren: PROWIZORYCZNE.\nBez AI i bez pelnych zasad TSR."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(note)

func _new_button(parent: Node, title: String) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size.y = 44
    parent.add_child(b)
    return b

func new_game() -> void:
    pieces.clear()
    current_side = 0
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
    _add_piece("Hela", 2, 0, Vector2i(8, 5))
    log_lines = ["Nowa gra. Ruch Odina.", "Rozstawienie jest pogladowe."]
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
    if p.acted or int(p.team) != current_side or p.label == "Yggdrasill":
        return result
    var start := Vector2i(int(p.q), int(p.r))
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
    if battle_active:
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
    if cell.x < 0:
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
    elif int(pieces[occupant].team) != current_side and int(pieces[occupant].team) != 2:
        if _distance(Vector2i(int(selected.q), int(selected.r)), cell) == 1 and not selected.acted:
            _combat(chosen, occupant)
            chosen = -1
    _refresh()

func _combat(attacker: int, defender: int) -> void:
    var a: Dictionary = pieces[attacker]
    var d: Dictionary = pieces[defender]
    var roll := randi_range(1, 6)
    var score := int(a.power) - int(d.power) + roll
    battle_active = true
    var battle := BattleView.new()
    add_child(battle)
    battle.finished.connect(func(): battle_active = false)
    battle.play(a, d, score >= 5)
    # TYMCZASOWA tabela: NIE jest to wynik z TSR.
    if score >= 5:
        _add_log("%s pokonuje %s (k%d, suma %d)" % [a.label, d.label, roll, score])
        var defeated := str(d.label)
        pieces.remove_at(defender)
        if defender < attacker:
            attacker -= 1
        pieces[attacker].acted = true
        if defeated == "Loki":
            _win(0)
        elif defeated == "Yggdrasill":
            _win(1)
    else:
        _add_log("%s odpiera atak %s (k%d, suma %d)" % [d.label, a.label, roll, score])
        pieces[attacker].acted = true

func _win(team: int) -> void:
    game_over = true
    _add_log("KONIEC GRY: wygrywa %s" % ("Odin" if team == 0 else "Loki"))

func end_turn() -> void:
    if game_over:
        return
    current_side = 1 - current_side
    if current_side == 0:
        turn_number += 1
    for i in range(pieces.size()):
        if int(pieces[i].team) == current_side:
            pieces[i].acted = false
    chosen = -1
    _add_log("Tura %d: %s" % [turn_number, "Odin" if current_side == 0 else "Loki"])
    _refresh()

func _add_log(line: String) -> void:
    log_lines.push_front(line)
    if log_lines.size() > 5:
        log_lines.resize(5)

func _refresh() -> void:
    var side := "ODIN" if current_side == 0 else "LOKI"
    var info := "Kolejka: %s\nTura: %d" % [side, turn_number]
    if chosen >= 0 and chosen < pieces.size():
        info += "\nWybrano: %s (sila %d)" % [pieces[chosen].label, pieces[chosen].power]
    if game_over:
        info += "\nKONIEC ROZGRYWKI"
    status_label.text = info
    button_end.disabled = game_over
    queue_redraw()

func save_game() -> void:
    var data := {"pieces": pieces, "side": current_side, "turn": turn_number, "over": game_over}
    var file := FileAccess.open("user://viking_save.json", FileAccess.WRITE)
    if file == null:
        _add_log("Nie udalo sie zapisac gry.")
        return
    file.store_string(JSON.stringify(data))
    file.close()
    _add_log("Zapisano gre.")
    _refresh()

func load_game() -> void:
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
    current_side = int(parsed.get("side", 0))
    turn_number = int(parsed.get("turn", 1))
    game_over = bool(parsed.get("over", false))
    chosen = -1
    _add_log("Wczytano gre.")
    _refresh()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1422"))
    draw_string(ThemeDB.fallback_font, Vector2(45, 54), "VIKING GODS  •  RAGNAROK", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("#f5d490"))
    draw_string(ThemeDB.fallback_font, Vector2(47, 82), "Prototyp gry dla dwoch osob — zasady w trakcie rekonstrukcji", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b5bfd0"))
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
