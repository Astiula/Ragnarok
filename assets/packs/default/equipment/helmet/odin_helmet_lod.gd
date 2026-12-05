extends MeshInstance3D

@export var levels: Array[Mesh]
@export var medium_distance := 3.0
@export var far_distance := 7.0
@export var hysteresis := 0.25

var active_level := 0

func _ready() -> void:
    mesh = levels[0]
    _process(0.0)

func _process(_delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return
    var distance := global_position.distance_to(camera.global_position)
    var medium_limit := medium_distance + (hysteresis if active_level == 0 else -hysteresis)
    var far_limit := far_distance + (hysteresis if active_level < 2 else -hysteresis)
    var target := 0 if distance < medium_limit else (1 if distance < far_limit else 2)
    if target != active_level:
        active_level = target
        mesh = levels[target]
