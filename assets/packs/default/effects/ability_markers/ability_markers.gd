extends Node2D
## Neon follows the occupied hex, not the unit's circular base.
var selection := Vector2.ZERO
var moves := PackedVector2Array()
var targets := PackedVector2Array()
var hex_radius := 36.0

func show_cells(origin: Vector2, movement: PackedVector2Array, attack: PackedVector2Array) -> void:
    selection = origin
    moves = movement
    targets = attack
    show()
    queue_redraw()

func _draw() -> void:
    if not visible:
        return
    for center in moves:
        _hex(center, Color("#49c6ff"), 0.40, 0.12)
    for center in targets:
        _hex(center, Color("#ff5555"), 0.9, 0.08)
    _hex(selection, Color("#56e5ff"), 1.0, 0.0)

func _hex(center: Vector2, tint: Color, intensity: float, fill_alpha: float) -> void:
    var points := PackedVector2Array()
    for k in range(6):
        var angle := deg_to_rad(float(k * 60 - 90))
        points.append(center + Vector2(cos(angle), sin(angle)) * hex_radius * 0.94)
    if fill_alpha > 0.0:
        draw_colored_polygon(points, Color(tint, fill_alpha))
    points.append(points[0])
    var width := maxf(1.0, hex_radius / 13.0)
    draw_polyline(points, Color(tint, 0.12 * intensity), 5.0 * width, true)
    draw_polyline(points, Color(tint, 0.38 * intensity), 2.8 * width, true)
    draw_polyline(points, Color(tint, intensity), 1.25 * width, true)
