extends Node2D

var selection := Vector2.ZERO
var moves := PackedVector2Array()
var targets := PackedVector2Array()

func show_cells(origin: Vector2, movement: PackedVector2Array, attack: PackedVector2Array) -> void:
    selection = origin
    moves = movement
    targets = attack
    show()
    queue_redraw()

func _draw() -> void:
    if not visible:
        return
    _ring(selection, 30.0, Color("#ffe39a"))
    for center in moves:
        var diamond := PackedVector2Array([
            center + Vector2(0, -11), center + Vector2(9, 0),
            center + Vector2(0, 11), center + Vector2(-9, 0),
            center + Vector2(0, -11)
        ])
        draw_colored_polygon(diamond.slice(0, 4), Color("#153a33"))
        draw_polyline(diamond, Color("#92ffd7"), 2.0, true)
    for center in targets:
        var tint := Color("#ffa0a0")
        for quadrant in range(4):
            var angle := float(quadrant) * PI / 2.0
            draw_arc(center, 27.0, angle + 0.14, angle + PI / 2.0 - 0.14, 12, Color("#401519"), 6.0, true)
            draw_arc(center, 27.0, angle + 0.14, angle + PI / 2.0 - 0.14, 12, tint, 2.5, true)

func _ring(center: Vector2, radius: float, tint: Color) -> void:
    draw_arc(center, radius, 0.0, TAU, 48, Color("#302617"), 6.0, true)
    draw_arc(center, radius, 0.0, TAU, 48, tint, 2.5, true)
