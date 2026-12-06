extends RefCounted
## Original intro particles, using Godot 4.5 built-ins only.
## Fixed budgets, CPU particles for Compatibility; no external packs.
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

static func emit(parent: Node3D, label: String, pos: Vector3, extent: Vector3, tint: Color, amount: int, size: float, velocity: Vector3, life: float = 5.0) -> CPUParticles3D:
    var p := CPUParticles3D.new()
    p.name = label
    p.amount = clampi(amount,1,260)
    p.lifetime = life
    p.preprocess = life
    p.fixed_fps = 24
    p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    p.emission_box_extents = extent
    p.direction = velocity.normalized() if velocity.length()>0.01 else Vector3.UP
    p.spread = 28.0
    p.gravity = Vector3.ZERO
    p.initial_velocity_min = velocity.length()*0.35
    p.initial_velocity_max = velocity.length()
    p.scale_amount_min = 0.5
    p.scale_amount_max = 1.3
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
    p.mesh = mesh
    parent.add_child(p)
    p.position = pos
    p.emitting = true
    return p

static func decorate(world: Node3D, page: int, shot: int) -> void:
    match page:
        0:
            emit(world,"CosmicDust",Vector3(0,8,-14),Vector3(22,12,8),Color(0.35,0.65,1,0.48),180,0.12,Vector3(0.08,0.03,0),12.0)
            emit(world,"Nebula",Vector3(0,6,-18),Vector3(20,8,7),Color(0.37,0.27,0.75,0.12),50,4.0,Vector3(0.06,0.02,0),12.0)
            if shot==1 or shot==3:
                emit(world,"IceDust",Vector3(-6,3,-2),Vector3(4,3,4),Color(0.65,0.9,1,0.8),100,0.13,Vector3(0.6,-0.5,0))
            if shot==2 or shot==3:
                emit(world,"Embers",Vector3(6,2,-2),Vector3(4,2,4),Color(1,0.38,0.09,0.9),110,0.17,Vector3(-0.2,1.3,0))
        1:
            emit(world,"FrostMist",Vector3(0,0.55,-1),Vector3(9,0.5,6),Color(0.77,0.89,1,0.19),65,1.5,Vector3(0.45,0.02,0))
        3:
            emit(world,"CelestialClouds",Vector3(0,9,-18),Vector3(35,4,8),Color(1,0.92,0.76,0.16),95,5.5,Vector3(0.18,0.04,0),12.0)
            emit(world,"DivineAura",Vector3(0,4,-9),Vector3(23,5,12),Color(1,0.80,0.36,0.8),230,0.22,Vector3(0,0.38,0),7.0)
        4:
            emit(world,"ForestMist",Vector3(0,0.45,0),Vector3(9,0.4,8),Color(0.58,0.76,0.78,0.15),45,1.6,Vector3(0.27,0,0))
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
