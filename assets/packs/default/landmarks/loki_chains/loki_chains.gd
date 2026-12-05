extends Node3D


func _ready() -> void:
	var near_mesh := $Model/ChainsNear as MeshInstance3D
	var far_mesh := $Model/ChainsFar as MeshInstance3D
	near_mesh.visibility_range_end = 16.0
	far_mesh.visibility_range_begin = 16.0
	var proxy := $Collision/Proxy as CollisionShape3D
	proxy.shape = far_mesh.mesh.create_trimesh_shape()
