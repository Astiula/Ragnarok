extends Camera3D
@export var pan_speed: float = 12.0
@export var rotation_speed: float = 1.5
@export var zoom_speed: float = 2.0
var target := Vector3.ZERO
var yaw := 0.0
var distance := 22.0
var elevation := 0.95
func _ready() -> void:
    _update_camera()
func _process(delta: float) -> void:
    var movement := Vector2.ZERO
    if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
        movement.y -= 1
    if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
        movement.y += 1
    if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
        movement.x -= 1
    if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
        movement.x += 1
    var rotated := movement.normalized().rotated(-yaw)
    target += Vector3(rotated.x,0,rotated.y) * pan_speed * delta * distance / 22.0
    if Input.is_physical_key_pressed(KEY_Q):
        yaw += rotation_speed * delta
    if Input.is_physical_key_pressed(KEY_E):
        yaw -= rotation_speed * delta
    _update_camera()
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            distance = maxf(4.0, distance - zoom_speed)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            distance = minf(65.0, distance + zoom_speed)
func _update_camera() -> void:
    position = target + Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))*distance
    look_at(target,Vector3.UP)
