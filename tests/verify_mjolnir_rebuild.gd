extends SceneTree

const Factory = preload("res://scripts/character_factory.gd")

func _initialize() -> void:
    var thor := Factory.make_character("Thor", 0)
    var weapon := thor.find_child("Weapon", true, false) as Node3D
    var valid := weapon != null
    if valid:
        valid = verify_weapon(weapon)
    thor.free()
    print("Mjolnir rebuild validation passed: ", valid)
    quit(0 if valid else 1)

func verify_weapon(weapon: Node3D) -> bool:
    var visual := weapon.find_child("Mjolnir", true, false) as MeshInstance3D
    var shapes := weapon.find_children("*", "CollisionShape3D", true, false)
    if visual == null or visual.mesh.get_surface_count() != 8 or shapes.size() != 2:
        return false
    var bounds := visual.get_aabb()
    if bounds.size.distance_to(Vector3(0.212101, 0.3434, 0.106001)) > 0.00001:
        return false
    if absf(bounds.end.y - 0.2015) > 0.00001:
        return false
    for shape in shapes:
        if not shape.shape is ConvexPolygonShape3D:
            return false

    var triangles := 0
    var first_lods := 0
    var coarsest_lods := 0
    var surfaces: Array = visual.mesh.get("_surfaces")
    for index in visual.mesh.get_surface_count():
        var material := visual.mesh.surface_get_material(index) as StandardMaterial3D
        if material == null:
            return false
        for texture in [material.albedo_texture, material.normal_texture,
                material.roughness_texture, material.metallic_texture]:
            if texture == null or texture.get_size() != Vector2(1024, 1024):
                return false
        var arrays := visual.mesh.surface_get_arrays(index)
        if arrays[Mesh.ARRAY_TEX_UV].is_empty():
            return false
        var count := int(arrays[Mesh.ARRAY_INDEX].size() / 3)
        var surface: Dictionary = surfaces[index]
        # The serialized LOD array alternates thresholds and packed index buffers.
        var lods: Array = surface.get("lods", [])
        var bytes_per_triangle := 6 if surface.vertex_count <= 65536 else 12
        triangles += count
        first_lods += count if lods.is_empty() else int(lods[1].size() / bytes_per_triangle)
        coarsest_lods += count if lods.is_empty() else int(lods[-1].size() / bytes_per_triangle)
    print("Mjolnir triangle totals: ", [triangles, first_lods, coarsest_lods])
    return triangles == 6682 and first_lods <= 6000 and coarsest_lods < first_lods
