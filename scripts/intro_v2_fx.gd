extends RefCounted
## Original intro particles, using Godot 4.5 built-ins only.
## GPU only; no CPU particle fallback. Compatibility baseline with optional lower budget.
static var soft: Texture2D

static func texture() -> Texture2D:
    if soft != null:
        return soft
    var image := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
    for y in range(32):
        for x in range(32):
            var d := Vector2((float(x)-15.5)/15.5,(float(y)-15.5)/15.5).length()
            var a := pow(clampf(1.0-d,0.0,1.0),1.6)
            image.set_pixel(x,y,Color(1,1,1,a))
    soft = ImageTexture.create_from_image(image)
    return soft

static func budget() -> float:
    var name := (RenderingServer.get_video_adapter_name()+" "+RenderingServer.get_video_adapter_vendor()).to_lower()
    var requested := OS.get_environment("RAGNAROK_PARTICLES").to_lower()
    if DisplayServer.get_name()=="headless" or requested=="off" or "llvmpipe" in name or "softpipe" in name or "swiftshader" in name or name.strip_edges().is_empty():
        return 0.0
    if requested=="high":
        return 1.0
    if requested!="low" and ("intel" in name and "arc" in name):
        return 0.7
    if requested=="low" or "intel" in name or "vega" in name or "radeon graphics" in name or "radeon(tm) graphics" in name or "gtx" in name:
        return 0.35
    return 0.7

static func emit(parent: Node3D, label: String, pos: Vector3, extent: Vector3, tint: Color, amount: int, size: float, velocity: Vector3, life: float = 5.0) -> Node3D:
    var ratio := budget()
    var mesh := QuadMesh.new()
    mesh.size = Vector2.ONE*size
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    mat.albedo_texture = texture()
    mat.albedo_color = tint
    mat.disable_fog = true
    mesh.material = mat
    if ratio<=0.0:
        # A small fixed set of soft quads, no per-particle simulation.
        var layer := Node3D.new()
        layer.name = label
        parent.add_child(layer)
        layer.position = pos
        if size>=0.5:
            for i in range(5):
                var puff := MeshInstance3D.new()
                puff.mesh = mesh
                layer.add_child(puff)
                puff.position = Vector3(sin(float(i)*2.4)*extent.x,cos(float(i)*1.8)*extent.y,sin(float(i)*1.5)*extent.z)
        return layer
    var p := GPUParticles3D.new()
    p.name = label
    p.amount = clampi(roundi(float(amount)*ratio),1,320)
    p.lifetime = life
    p.preprocess = life
    p.fixed_fps = 24
    p.local_coords = true
    p.visibility_aabb = AABB(-extent-Vector3.ONE*(size+velocity.length()*life), (extent+Vector3.ONE*(size+velocity.length()*life))*2.0)
    var process := ParticleProcessMaterial.new()
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = extent
    process.direction = velocity.normalized() if velocity.length()>0.01 else Vector3.UP
    process.spread = 28.0
    process.gravity = Vector3.ZERO
    process.initial_velocity_min = velocity.length()*0.35
    process.initial_velocity_max = velocity.length()
    process.scale_min = 0.55
    process.scale_max = 1.4
    p.process_material = process
    p.draw_pass_1 = mesh
    parent.add_child(p)
    p.position = pos
    p.emitting = true
    return p

static func vortex(parent: Node3D, label: String, pos: Vector3, hot: bool) -> Node3D:
    var group := Node3D.new()
    group.name = label
    parent.add_child(group)
    group.position = pos
    var tint := Color(1.0,0.28,0.035,0.46) if hot else Color(0.65,0.84,1.0,0.32)
    for i in range(3):
        var a := float(i)*TAU/3.0
        emit(group,"Cloud%d"%i,Vector3(cos(a)*2.3,float(i)*0.8,sin(a)*2.3),Vector3(2.4,1.5,2.4),tint,200,3.8,Vector3(0,0.35,0),5.0)
    if hot:
        emit(group,"EmberCore",Vector3.ZERO,Vector3(3,2,3),Color(1,0.72,0.18,0.92),210,0.16,Vector3(0,1.2,0),3.0)
    return group

static func bolt(parent: Node3D, label: String, a: Vector3, b: Vector3) -> Node3D:
    # Thin jagged geometry for a legible arc, plus GPU sparks.
    var group := Node3D.new()
    group.name = label
    parent.add_child(group)
    var previous := a
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color("#d5faff")
    for i in range(1,9):
        var f := float(i)/8.0
        var next := a.lerp(b,f)+Vector3(sin(float(i)*8.1),cos(float(i)*5.3),sin(float(i)*4.7))*sin(f*PI)*0.25
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.023
        mesh.bottom_radius = 0.023
        mesh.radial_segments = 5
        mesh.height = previous.distance_to(next)
        var line := MeshInstance3D.new()
        line.mesh = mesh
        line.material_override = mat
        group.add_child(line)
        line.position = (previous+next)*0.5
        line.quaternion = Quaternion(Vector3.UP,(next-previous).normalized())
        previous = next
    emit(group,"ArcSparks",b,Vector3(0.3,0.3,0.3),Color(0.7,0.9,1,1),50,0.09,Vector3(0,0.4,0),0.7)
    return group

# GPU-rendered, bounded cloud sheet. No CPU particle simulation or external art.
static func genesis_veil(parent: Node3D, label: String, hot: bool, pos: Vector3, size: Vector2, density: float, seed: float) -> void:
    var node := MeshInstance3D.new()
    node.name = label
    var quad := QuadMesh.new()
    quad.size = size
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://scripts/shaders/intro_genesis.gdshader")
    mat.set_shader_parameter("hot",hot)
    mat.set_shader_parameter("density",density)
    mat.set_shader_parameter("seed",seed)
    node.mesh = quad
    node.material_override = mat
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    node.position = pos

static func genesis(world: Node3D, shot: int) -> void:
    emit(world,"CosmicDust",Vector3(0,6,-18),Vector3(26,12,6),Color(0.65,0.83,1,0.8),240,0.11,Vector3(0.08,0.03,0),12.0)
    if shot != 2:
        var cold_x := -5.0 if shot==3 else 0.0
        vortex(world,"IceVortex",Vector3(cold_x,1,-1),false)
        genesis_veil(world,"IceVeil",false,Vector3(cold_x,2,-1.7),Vector2(15,10),0.32 if shot==0 else 0.84,1.7)
        genesis_veil(world,"IceVeilFront",false,Vector3(cold_x,2,1.5),Vector2(12,9),0.19 if shot==0 else 0.48,9.3)
    if shot >= 2:
        var hot_x := 5.0 if shot==3 else 0.0
        vortex(world,"FireVortex",Vector3(hot_x,1,-1),true)
        genesis_veil(world,"FireVeil",true,Vector3(hot_x,2,-1.5),Vector2(14,11),0.86,3.2)
        genesis_veil(world,"FireVeilFront",true,Vector3(hot_x,2,1.1),Vector2(12,9),0.55,11.8)
    if shot==3:
        genesis_veil(world,"CollisionSteam",false,Vector3(0,2,2.0),Vector2(8,7),0.0,17.0)
        emit(world,"CollisionSparks",Vector3(0,2,0),Vector3(2,2,2),Color(1,0.8,0.35,0.9),200,0.13,Vector3(0,1.4,0),2.5)
        bolt(world,"CollisionBolt",Vector3(-3,4,0),Vector3(3,1,0))
        bolt(world,"CollisionBoltSecond",Vector3(-2.6,1,0.6),Vector3(2.4,4,0.6))

static func genesis_sample(world: Node3D, shot: int, t: float) -> void:
    for label in ["IceVeil","IceVeilFront","FireVeil","FireVeilFront","CollisionSteam"]:
        var veil := world.get_node_or_null(label) as MeshInstance3D
        if veil==null:
            continue
        var mat := veil.material_override as ShaderMaterial
        mat.set_shader_parameter("phase",t)
        if shot==3:
            if label=="CollisionSteam":
                mat.set_shader_parameter("density",smoothstep(0.32,0.95,t)*0.82)
                veil.scale = Vector3.ONE*lerpf(0.6,1.4,t)
            else:
                var side := -1.0 if label.begins_with("Ice") else 1.0
                veil.position.x = side*lerpf(5.0,0.5,t)
                veil.scale = Vector3.ONE*lerpf(0.85,1.15,t)
    var arc := world.get_node_or_null("CollisionBoltSecond") as Node3D
    if arc!=null:
        arc.visible = t>0.24 and sin(t*TAU*3.0+2.1)>0.88

static func decorate(world: Node3D, page: int, shot: int) -> void:
    match page:
        0:
            genesis(world,shot)
        1:
            var mist := vortex(world,"IceVortex",Vector3(0,1,2),false)
            if shot==3:
                mist.scale = Vector3(1.3,0.35,1.3)
            bolt(world,"BirthBolt",Vector3(-5,8,-1),Vector3(2,0,1))
        2:
            if shot==3:
                emit(world,"DawnLight",Vector3(0,8,-35),Vector3(35,8,12),Color(1,0.75,0.35,0.18),130,2.0,Vector3(0,0.15,0),8.0)
        3:
            emit(world,"CelestialClouds",Vector3(0,9,-18),Vector3(35,4,8),Color(1,0.92,0.76,0.16),95,5.5,Vector3(0.18,0.04,0),12.0)
            emit(world,"DivineAura",Vector3(0,1,-10),Vector3(24,5,21),Color(1,0.80,0.36,0.8),290,0.24,Vector3(0,0.38,0),7.0)
            if shot==0:
                emit(world,"IslandStars",Vector3(0,10,-55),Vector3(70,35,10),Color(0.6,0.84,1,0.8),320,0.15,Vector3(0,0.01,0),12.0)
        4:
            emit(world,"ForestMist",Vector3(0,0.45,0),Vector3(9,0.4,8),Color(0.58,0.76,0.78,0.15),45,1.6,Vector3(0.27,0,0))
            var loki := world.get_node("SeatedLoki") as Node3D
            for suffix in ["L","R"]:
                var cuff := loki.get_node("Cuff"+suffix) as Node3D
                var arc := bolt(cuff,"ChainArc",Vector3(0,0,0),Vector3(0.28,0.55,0.12))
                arc.hide()
        5:
            if shot==1:
                emit(world,"Blizzard",Vector3(4,4,-1),Vector3(13,5,10),Color(0.77,0.92,1,0.9),250,0.16,Vector3(-2,-0.8,0.3))
                emit(world,"ColdHaze",Vector3(4,0.6,-1),Vector3(10,0.7,7),Color(0.6,0.8,1,0.23),60,2.1,Vector3(-0.6,0.03,0))
            elif shot==2:
                emit(world,"FireEmbers",Vector3(0,2,-1),Vector3(12,2,9),Color(1,0.4,0.04,0.9),230,0.2,Vector3(0.35,1.8,0))
                emit(world,"HeatHaze",Vector3(0,1,-1),Vector3(9,0.5,8),Color(1,0.38,0.12,0.14),55,2.3,Vector3(0,0.6,0))
                for child in world.get_children():
                    if child is Node3D and str(child.name).begins_with("FlameGiant"):
                        emit(child,"BodyFlames",Vector3(0,1.2,0),Vector3(0.5,1.1,0.4),Color(1,0.43,0.08,0.52),32,0.46,Vector3(0,0.9,0),2.2)
            else:
                emit(world,"BattleDust",Vector3(0,0.3,0),Vector3(18,0.3,12),Color(0.7,0.72,0.65,0.15),70,1.5,Vector3(0.55,0.04,0))

static func sample(world: Node3D, page: int, shot: int, t: float) -> void:
    if page==0:
        genesis_sample(world,shot,t)
    for label in ["IceVortex","FireVortex"]:
        var node := world.get_node_or_null(label) as Node3D
        if node!=null:
            node.rotation.y = t*2.7*(1.0 if label=="IceVortex" else -1.0)
            if page==0 and shot==3:
                node.position.x = lerpf(-5.0 if label=="IceVortex" else 5.0,0.0,t)
                node.scale = Vector3.ONE*lerpf(0.8,1.35,t)
            elif page==1 and shot==3:
                node.scale = Vector3(1.3,lerpf(0.35,0.12,t),1.3)
    for label in ["BirthBolt","CollisionBolt"]:
        var arc := world.get_node_or_null(label) as Node3D
        if arc!=null:
            arc.visible = (shot!=3 or page==0 or t<0.35) and sin(t*TAU*3.0)>0.88
    if page==4:
        var loki := world.get_node("SeatedLoki") as Node3D
        for suffix in ["L","R"]:
            var arc := loki.get_node("Cuff"+suffix+"/ChainArc") as Node3D
            arc.visible = shot==3 and t>0.08 and t<0.78 and sin(t*TAU*4.0)>0.35

static func make_sky() -> Sky:
    var shader := Shader.new()
    shader.code = """shader_type sky;
uniform float daylight : hint_range(0.0,1.0) = 0.0;
uniform float cosmic : hint_range(0.0,1.0) = 0.0;
uniform float divine : hint_range(0.0,1.0) = 0.0;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void sky() {
    vec3 dir = normalize(EYEDIR);
    float h = max(dir.y,0.0);
    vec3 night = mix(vec3(0.08,0.12,0.23),vec3(0.008,0.015,0.045),h);
    vec3 day = mix(vec3(0.91,0.83,0.66),vec3(0.15,0.40,0.74),pow(h,0.55));
    vec3 col = mix(night,day,daylight);
    vec2 grid = SKY_COORDS * vec2(640.0,320.0);
    float stars = step(0.992,hash(floor(grid))) * (1.0-smoothstep(0.06,0.33,length(fract(grid)-0.5)));
    col += vec3(0.72,0.85,1.0)*stars*(1.0-daylight);
    float nebula = pow(max(0.0,sin(dir.x*7.0+sin(dir.z*6.0))*cos(dir.y*5.0)),3.0);
    col += vec3(0.17,0.08,0.35)*nebula*cosmic;
    float sun = pow(max(dot(dir,normalize(vec3(-0.35,0.32,-0.8))),0.0),180.0);
    col += vec3(1.0,0.69,0.28)*sun*(daylight+divine);
    col += vec3(0.23,0.14,0.035)*divine*pow(1.0-h,2.0);
    COLOR = col;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    var sky := Sky.new()
    sky.sky_material = mat
    return sky
