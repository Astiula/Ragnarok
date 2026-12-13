extends SceneTree
const Bridge = preload("res://scripts/rainbow_bridge.gd")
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
    print("Rainbow Bridge geometry and collapse: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
