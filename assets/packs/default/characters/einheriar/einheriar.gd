extends Node3D
## Einheriar's equipment attaches to the fitted skeleton in bone-local space.
const LOD_MESHES := [&"EinheriarBody", &"EinheriarLOD1", &"EinheriarLOD2", &"EinheriarLOD3", &"EinheriarLOD4"]
const LOD_SWITCHES := [4.0, 7.0, 12.0, 20.0]

const SOCKET_BONES := {
    &"HeadSocket": &"Head",
    &"LeftHandSocket": &"Hand.L",
    &"RightHandSocket": &"Hand.R",
    &"BackSocket": &"Chest",
}

@onready var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

func _ready() -> void:
    for tier in LOD_MESHES.size():
        var mesh := find_child(LOD_MESHES[tier], true, false) as MeshInstance3D
        if tier > 0:
            mesh.visibility_range_begin = LOD_SWITCHES[tier - 1]
        if tier < LOD_SWITCHES.size():
            mesh.visibility_range_end = LOD_SWITCHES[tier]

    var player := find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    for clip in ["idle", "walk"]:
        player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    for socket_name: StringName in SOCKET_BONES:
        var socket := BoneAttachment3D.new()
        socket.name = socket_name
        socket.bone_name = SOCKET_BONES[socket_name]
        skeleton.add_child(socket)

func attachment(socket_name: StringName) -> BoneAttachment3D:
    if SOCKET_BONES.has(socket_name):
        return skeleton.get_node_or_null(NodePath(socket_name)) as BoneAttachment3D
    return null
