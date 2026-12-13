extends RefCounted
## Core mechanic: one of five positions, exactly one connector, irreversible collapse.
const COLS := 30
const ROWS := 30
const MAIN_BOUNDS := [Vector2i(4,23),Vector2i(3,24),Vector2i(1,27),Vector2i(0,28),Vector2i(1,28),Vector2i(0,29),Vector2i(0,29),Vector2i(1,28),Vector2i(1,28),Vector2i(0,29),Vector2i(0,28),Vector2i(0,28),Vector2i(1,28),Vector2i(0,29),Vector2i(0,28),Vector2i(0,28),Vector2i(0,20),Vector2i(0,20),Vector2i(0,20),Vector2i(1,20),Vector2i(0,20),Vector2i(0,20),Vector2i(1,20),Vector2i(1,20),Vector2i(2,20),Vector2i(1,20),Vector2i(1,20),Vector2i(2,20),Vector2i(3,19),Vector2i(4,19)]
const ISLAND_BOUNDS := [Vector2i(23,26),Vector2i(22,27),Vector2i(22,28),Vector2i(22,28),Vector2i(22,28),Vector2i(22,27),Vector2i(22,27),Vector2i(23,26),Vector2i(24,25)]
const CONNECTORS := [Vector2i(26,16),Vector2i(25,16),Vector2i(24,16),Vector2i(21,23),Vector2i(21,26)]
# Axial translations preserve every adjacency when moving the island.
const OFFSETS := [Vector2i(1,-2),Vector2i(1,-2),Vector2i(1,-2),Vector2i(0,0),Vector2i(-1,2)]
var variant := -1
var connector := Vector2i(-1,-1)
var island: Array[Vector2i] = []
var collapsed: Array[Vector2i] = []
var last_completed_round := 0

static func axial(cell: Vector2i) -> Vector2i:
    return Vector2i(cell.x - floori(float(cell.y) / 2.0), cell.y)

static func distance(a: Vector2i, b: Vector2i) -> int:
    var d := axial(a) - axial(b)
    return maxi(absi(d.x), maxi(absi(d.y), absi(d.x+d.y)))

static func neighbors(cell: Vector2i) -> Array[Vector2i]:
    var odd := cell.y & 1
    return [cell+Vector2i(odd,-1),cell+Vector2i(1,0),cell+Vector2i(odd,1),cell+Vector2i(odd-1,1),cell+Vector2i(-1,0),cell+Vector2i(odd-1,-1)]

static func mainland(cell: Vector2i) -> bool:
    if cell.x < 0 or cell.x >= COLS or cell.y < 0 or cell.y >= ROWS:
        return false
    var bounds: Vector2i = MAIN_BOUNDS[cell.y]
    return cell.x >= bounds.x and cell.x <= bounds.y

func configure(index: int) -> void:
    assert(index >= 0 and index < CONNECTORS.size())
    variant = index
    connector = CONNECTORS[index]
    last_completed_round = 0
    collapsed.clear()
    island.clear()
    var offset: Vector2i = OFFSETS[index]
    for i in range(ISLAND_BOUNDS.size()):
        var bounds: Vector2i = ISLAND_BOUNDS[i]
        for q in range(bounds.x, bounds.y+1):
            var a := axial(Vector2i(q,i+19)) + offset
            island.append(Vector2i(a.x + floori(float(a.y)/2.0), a.y))

func valid(cell: Vector2i) -> bool:
    if cell.x < 0 or cell.x >= COLS or cell.y < 0 or cell.y >= ROWS:
        return false
    return cell not in collapsed and (mainland(cell) or cell == connector or cell in island)

func remaining() -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    for cell in island:
        if cell not in collapsed:
            result.append(cell)
    return result

func collapse(completed_round: int) -> Array[Vector2i]:
    var removed: Array[Vector2i] = []
    if completed_round <= last_completed_round:
        return removed
    last_completed_round = completed_round
    if completed_round <= 2:
        return removed
    var left := remaining()
    if left.is_empty():
        return removed
    left.shuffle()
    var ranks := {}
    for i in range(left.size()):
        ranks[left[i]] = i
    left.sort_custom(func(a: Vector2i,b: Vector2i):
        var da := distance(a,connector)
        var db := distance(b,connector)
        return da > db if da != db else int(ranks[a]) < int(ranks[b]))
    for i in range(mini(3,left.size())):
        removed.append(left[i])
    if left.size() <= 3:
        removed.append(connector)
    collapsed.append_array(removed)
    return removed

func snapshot() -> Dictionary:
    var removed: Array = []
    for cell in collapsed:
        removed.append([cell.x,cell.y])
    return {"variant":variant,"collapsed":removed,"completed_round":last_completed_round}

# Load into a fresh object; caller replaces live state only after validation.
func restore(data: Variant) -> bool:
    if not (data is Dictionary) or not (data.get("collapsed") is Array):
        return false
    var index := int(data.get("variant",-1))
    var completed := int(data.get("completed_round",-1))
    if index < 0 or index >= CONNECTORS.size() or completed < 0:
        return false
    configure(index)
    last_completed_round = completed
    for entry in data["collapsed"]:
        if not (entry is Array) or entry.size() != 2:
            return false
        var cell := Vector2i(int(entry[0]),int(entry[1]))
        if (cell not in island and cell != connector) or cell in collapsed:
            return false
        collapsed.append(cell)
    var left := remaining()
    if left.is_empty() != (connector in collapsed):
        return false
    if island.size()-left.size() != mini(island.size(),maxi(0,completed-2)*3):
        return false
    for a in collapsed:
        if a == connector:
            continue
        for b in left:
            if distance(a,connector) < distance(b,connector):
                return false
    return true
