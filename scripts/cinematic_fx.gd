extends RefCounted
static func atmosphere(world: Node3D, kind: String) -> void:
    var particles := GPUParticles3D.new()
    world.add_child(particles)
    particles.position = Vector3(0,4,0)
    particles.amount = 350 if kind == "snow" else 180
    particles.lifetime = 5.0
    particles.visibility_aabb = AABB(Vector3(-15,-8,-15),Vector3(30,20,30))
    var material := ParticleProcessMaterial.new()
    material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    material.emission_box_extents = Vector3(10,3,8)
    material.direction = Vector3(0.3,-1,0) if kind == "snow" else Vector3(0,1,0)
    material.spread = 25
    material.gravity = Vector3(0,-0.15,0) if kind == "snow" else Vector3(0,0.2,0)
    material.initial_velocity_min = 0.3
    material.initial_velocity_max = 1.8
    particles.process_material = material
    var mesh := QuadMesh.new()
    mesh.size = Vector2(0.07,0.07)
    var surface := StandardMaterial3D.new()
    surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    surface.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    surface.albedo_color = Color("#dceeff") if kind == "snow" else Color("#ff8c35")
    surface.emission_enabled = kind != "snow"
    surface.emission = surface.albedo_color
    mesh.material = surface
    particles.draw_pass_1 = mesh
    particles.emitting = true
static func animate(model: Node, names: Array[String]) -> bool:
    var players := model.find_children("*","AnimationPlayer",true,false)
    for player in players:
        for clip in names:
            if player.has_animation(clip):
                player.play(clip,0.2)
                return true
    return false
