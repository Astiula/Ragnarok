extends SceneTree

const Factory = preload("res://scripts/character_factory.gd")

func _initialize() -> void:
    var thor := Factory.make_character("Thor", 0)
    var weapon := thor.find_child("Weapon", true, false) as Node3D
    var visual: MeshInstance3D
    var shapes: Array[Node]
    if weapon != null:
        visual = weapon.find_child("Mjolnir", true, false) as MeshInstance3D
        shapes = weapon.find_children("*", "CollisionShape3D", true, false)
    var valid := visual != null and shapes.size() == 2
    if valid:
        valid = visual.mesh.get_surface_count() == 6 and visual.get_aabb().size.is_equal_approx(Vector3(0.23, 0.334957, 0.092))
        for index in visual.mesh.get_surface_count():
            var material := visual.mesh.surface_get_material(index) as StandardMaterial3D
            valid = valid and material != null and material.albedo_texture != null and material.normal_texture != null and material.roughness_texture != null and material.metallic_texture != null
        for shape in shapes:
            valid = valid and shape.shape is ConvexPolygonShape3D
    print("Mjolnir: ", valid, " visual=", visual, " collision_shapes=", shapes.size())
    thor.free()
    quit(0 if valid else 1)
