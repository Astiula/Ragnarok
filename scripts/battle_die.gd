extends RigidBody3D

const MODEL = preload("res://assets/packs/default/board/die/die.glb")
const HULL = preload("res://assets/packs/default/board/die/die_collision.tres")
# Outward normals in the imported GLB, indexed by pip count minus one.
const FACES = [Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN]

var landing_start: Quaternion
var landing_height: float

func _init() -> void:
    name = "BattleDie"
    add_child(MODEL.instantiate())
    var collision := CollisionShape3D.new()
    collision.shape = HULL
    add_child(collision)
    physics_material_override = PhysicsMaterial.new()
    physics_material_override.bounce = 0.38
    physics_material_override.friction = 0.65
    contact_monitor = true
    max_contacts_reported = 4
    continuous_cd = true
    angular_damp = 1.0

func launch() -> void:
    position = Vector3(-0.4, 1.75, -0.15)
    rotation = Vector3(0.23, -0.3, 0.18)
    linear_velocity = Vector3(0.9, 0.6, 0.55)
    angular_velocity = Vector3(10, 7, -9)

func present_result(tween: Tween, roll: int) -> void:
    var normal: Vector3 = FACES[clampi(roll, 1, 6) - 1]
    var target := Quaternion(normal, Vector3.UP)
    tween.tween_callback(func():
        freeze = true
        landing_start = basis.get_rotation_quaternion()
        landing_height = position.y
    )
    tween.tween_method(_apply_landing.bind(target), 0.0, 1.0, 0.28)

func _apply_landing(weight: float, target: Quaternion) -> void:
    basis = Basis(landing_start.slerp(target, weight))
    var support := 0.0
    for point in HULL.points:
        support = maxf(support, -(basis * point).y)
    position.y = maxf(lerpf(landing_height, 0.325, weight), support)
