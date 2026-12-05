extends Node3D


func _ready() -> void:
	var near_mesh := $Model/PrisonNear as MeshInstance3D
	var far_mesh := $Model/PrisonFar as MeshInstance3D
	near_mesh.visibility_range_end = 24.0
	far_mesh.visibility_range_begin = 24.0

	const CHAINS_SCENE := "res://assets/packs/default/landmarks/loki_chains/loki_chains.tscn"
	if ResourceLoader.exists(CHAINS_SCENE, "PackedScene"):
		var chains_scene := load(CHAINS_SCENE) as PackedScene
		if chains_scene:
			var chains := chains_scene.instantiate() as Node3D
			chains.position = Vector3(-0.26, 1.136, -0.45)
			chains.rotation_degrees.y = -13.0
			chains.scale = Vector3.ONE * 0.74
			add_child(chains)
