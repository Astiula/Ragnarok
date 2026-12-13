extends SceneTree
const Bridge = preload("res://scripts/rainbow_bridge.gd")
const Game = preload("res://scripts/main.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func reachable(board, start: Vector2i, without_connector: bool) -> Dictionary:
    var visited := {start:true}
    var frontier: Array[Vector2i] = [start]
    while not frontier.is_empty():
        var cell: Vector2i = frontier.pop_front()
        for next in Bridge.neighbors(cell):
            if board.valid(next) and not visited.has(next) and not (without_connector and next == board.connector):
                visited[next] = true
                frontier.append(next)
    return visited

func _initialize() -> void:
    for variant in range(Bridge.CONNECTORS.size()):
        var board := Bridge.new()
        board.configure(variant)
        check(board.island.size() == 49, "same island size")
        check(not Bridge.mainland(board.connector) and board.connector not in board.island and board.valid(board.connector), "distinct valid connector")
        var island_reach := reachable(board,board.island[0],true)
        check(island_reach.size() == board.island.size(), "connected island with no direct mainland access")
        check(reachable(board,board.island[0],false).has(Vector2i(15,10)), "single connector reaches mainland")
        for cell in board.island:
            check(board.valid(cell) and not Bridge.mainland(cell),"valid distinct island")
        check(board.collapse(1).is_empty() and board.collapse(2).is_empty(),"two full protected rounds")
        var round_number := 3
        while not board.remaining().is_empty():
            var before := board.remaining()
            var removed := board.collapse(round_number)
            var remaining := board.remaining()
            check(before.size()-remaining.size() == mini(3,before.size()),"three farthest orange cells")
            for cell in removed:
                check(not board.valid(cell),"removed cell becomes abyss")
                if cell == board.connector:
                    check(remaining.is_empty(),"connector disappears last")
                else:
                    for survivor in remaining:
                        check(Bridge.distance(cell,board.connector)>=Bridge.distance(survivor,board.connector),"distance priority")
            check(board.collapse(round_number).is_empty(),"cannot collapse twice in a round")
            var restored := Bridge.new()
            check(restored.restore(JSON.parse_string(JSON.stringify(board.snapshot()))),"JSON round trip")
            check(restored.remaining() == remaining and restored.connector == board.connector,"save preserves exact layout")
            round_number += 1
        check(not board.valid(board.connector) and board.collapse(round_number).is_empty(),"complete collapse")
    _test_game_phases(false)
    _test_game_phases(true)
    print("Rainbow Bridge geometry, collapse and phase integration: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)

# Exercise the real game phase transition and casualty handling in both modes.
# Do not run _ready, start AI timers or touch the player's saved files.
func _test_game_phases(solo_mode: bool) -> void:
    var game := Game.new()
    game._setup_controls()
    game.mode_picker.select(0 if solo_mode else 1)
    game.new_game()
    check(game.solo == solo_mode,"requested mode")
    var occupied := {}
    for p in game.pieces:
        var cell := game._pos(p)
        check(game.bridge.valid(cell) and not occupied.has(cell),"valid unique initial placements")
        occupied[cell] = true
    game.pieces.clear()
    game.bridge.configure(3)
    for cell in game.bridge.island:
        game._add_piece("Test unit",0,1,cell)
    game._add_piece("Connector unit",1,1,game.bridge.connector)
    game._add_piece("Mainland unit",0,1,Vector2i(15,10))
    for round_number in range(1,20):
        var before := game.bridge.remaining().size()
        for phase in range(3):
            game.end_turn()
            check(game.bridge.remaining().size() == before,"no collapse during an incomplete full round")
        game.end_turn()
        var expected := before if round_number <= 2 else maxi(0,before-3)
        check(game.bridge.remaining().size() == expected,"collapse after both factions")
        check(game.turn_number == round_number+1,"full turn counter")
        for p in game.pieces:
            check(game.bridge.valid(game._pos(p)),"all units on abyss eliminated")
        check(game.pieces.size() == expected+1+(0 if expected == 0 else 1),"exact casualty count including final connector")
    check(game.pieces.size() == 1 and game.pieces[0].label == "Mainland unit","mainland unit survives final collapse")
    game.free()
