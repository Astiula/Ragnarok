extends Node3D
## Metric FK skeleton for skinned humanoids. Call attachment() after _ready.
const SOCKET_BONES := {
    &"HeadSocket": &"Head",
    &"LeftHandSocket": &"Hand.L",
    &"RightHandSocket": &"Hand.R",
    &"BackSocket": &"Chest",
}

@export var show_calibration_mesh := false

@onready var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
@onready var animation_player := find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
@onready var calibration_mesh := find_child("CalibrationMesh", true, false) as MeshInstance3D

func _ready() -> void:
    calibration_mesh.visible = show_calibration_mesh
    for socket_name: StringName in SOCKET_BONES:
        var socket := BoneAttachment3D.new()
        socket.name = socket_name
        socket.bone_name = SOCKET_BONES[socket_name]
        skeleton.add_child(socket)

func attachment(socket_name: StringName) -> BoneAttachment3D:
    if SOCKET_BONES.has(socket_name):
        return skeleton.get_node_or_null(NodePath(socket_name)) as BoneAttachment3D
    return null
