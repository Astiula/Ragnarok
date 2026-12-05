extends Node3D


func _ready() -> void:
	var near_mesh := $Model/PrisonNear as MeshInstance3D
	var far_mesh := $Model/PrisonFar as MeshInstance3D
	near_mesh.visibility_range_end = 24.0
	far_mesh.visibility_range_begin = 24.0
