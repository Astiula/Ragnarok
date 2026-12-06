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
    var spark := label in ["CosmicDust","IceCrystals","Embers","CollisionSparks","ArcSparks"]
    mesh.size = Vector2(size*0.48,size*1.7) if spark else Vector2.ONE*size
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    mat.albedo_texture = texture()
    mat.albedo_color = tint
    mat.disable_fog = not spark
    if spark:
        mat.emission_enabled = true
        mat.emission = Color(tint.r,tint.g,tint.b)
        mat.emission_energy_multiplier = 1.15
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
    p.amount = clampi(roundi(float(amount)*ratio),1,480 if spark else 320)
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
    process.scale_max = 1.15 if spark else 1.4
    if spark:
        process.angle_min = -180.0
        process.angle_max = 180.0
        process.angular_velocity_min = -25.0
        process.angular_velocity_max = 25.0
        process.radial_accel_min = -0.15
        process.radial_accel_max = 0.1
        var fade := Gradient.new()
        fade.set_color(0,Color(1,1,1,1))
        fade.set_color(1,Color(1,1,1,0))
        var ramp := GradientTexture1D.new()
        ramp.gradient = fade
        process.color_ramp = ramp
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
    var group := Node3D.new()
    group.name = label
    parent.add_child(group)
    var direction := (b-a).normalized()
    var right := direction.cross(Vector3.BACK).normalized()
    if right.length_squared()<0.01:
        right = direction.cross(Vector3.RIGHT).normalized()
    var normal := right.cross(direction).normalized()
    var line := MeshInstance3D.new()
    line.name = "LightningShader"
    var mesh := QuadMesh.new()
    mesh.size = Vector2(maxf(0.12,a.distance_to(b)*0.44),a.distance_to(b))
    line.mesh = mesh
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://scripts/shaders/intro_lightning_cc0.gdshader")
    mat.set_shader_parameter("seed",float(label.hash()%97)*0.13)
    line.material_override = mat
    line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    group.add_child(line)
    line.transform = Transform3D(Basis(right,direction,normal),(a+b)*0.5)
    emit(group,"ArcSparks",b,Vector3(0.3,0.3,0.3),Color(0.7,0.9,1,1),80,0.022,Vector3(0,0.4,0),0.7)
    return group

static func sample_bolt(arc: Node3D, seconds: float, visible_now: bool) -> void:
    arc.visible = visible_now
    var plane := arc.get_node("LightningShader") as MeshInstance3D
    var mat := plane.material_override as ShaderMaterial
    mat.set_shader_parameter("phase",seconds)
    mat.set_shader_parameter("pulse",0.85+0.15*sin(seconds*37.0))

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

# The two palettes share exactly the same licensed fire algorithm.
static func volumetric() -> bool:
    return RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"

static func fog_material(node: Node3D) -> ShaderMaterial:
    if node is FogVolume:
        return (node as FogVolume).material as ShaderMaterial
    if node is MeshInstance3D:
        return (node as MeshInstance3D).material_override as ShaderMaterial
    return null

static func fog_light(parent: Node3D, label: String, pos: Vector3, tint: Color, power: float, reach: float) -> OmniLight3D:
    var lamp := OmniLight3D.new()
    lamp.name = label
    lamp.light_color = tint
    lamp.light_energy = power
    lamp.light_volumetric_fog_energy = 1.6
    lamp.omni_range = reach
    lamp.shadow_enabled = true
    parent.add_child(lamp)
    lamp.position = pos
    return lamp

static func genesis_fog(parent: Node3D, label: String, frost: bool, pos: Vector3, size: Vector2, alpha: float, seed: float, tilt: float) -> void:
    if volumetric():
        var cloud := FogVolume.new()
        cloud.name = label
        cloud.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
        cloud.size = Vector3(size.x,size.y,minf(size.x*0.65,10.0))
        var volume_mat := ShaderMaterial.new()
        volume_mat.shader = load("res://scripts/shaders/intro_volume.gdshader") as Shader
        volume_mat.set_shader_parameter("frost",frost)
        volume_mat.set_shader_parameter("opacity",alpha)
        volume_mat.set_shader_parameter("seed",seed)
        volume_mat.set_shader_parameter("scroll_speed",0.20 if frost else 0.28)
        cloud.material = volume_mat
        parent.add_child(cloud)
        cloud.position = pos
        cloud.rotation.z = tilt
        return
    var node := MeshInstance3D.new()
    node.name = label
    var quad := QuadMesh.new()
    quad.size = size
    node.mesh = quad
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://scripts/shaders/intro_mist_mit.gdshader")
    mat.set_shader_parameter("frost",frost)
    mat.set_shader_parameter("opacity",alpha)
    mat.set_shader_parameter("seed",seed)
    mat.set_shader_parameter("octaves",4 if budget()<0.7 else 5)
    mat.set_shader_parameter("scroll_speed",0.20 if frost else 0.28)
    node.material_override = mat
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    node.position = pos
    node.rotation.z = tilt

static func genesis(world: Node3D, shot: int) -> void:
    emit(world,"CosmicDust",Vector3(0,6,-18),Vector3(26,12,6),Color(0.65,0.83,1,0.48),160,0.027,Vector3(0.08,0.03,0),12.0)
    if shot != 2:
        var cold_x := -4.5 if shot==3 else 0.0
        # Keep the established group name for review; small flakes, no round cloud sprites.
        var ice := Node3D.new()
        ice.name = "IceVortex"
        world.add_child(ice)
        ice.position = Vector3(cold_x,1,-1)
        emit(ice,"IceCrystals",Vector3(0,2,0),Vector3(4,3,2),Color(0.65,0.86,1,0.88),440,0.025,Vector3(0,0.45,0),4.0)
        genesis_fog(world,"IceVeil",true,Vector3(cold_x,2,-3.0),Vector2(21,13),0.25 if shot==0 else 0.82,1.7,0.10)
        genesis_fog(world,"IceVeilFront",true,Vector3(cold_x,2.4,-0.5),Vector2(17,12),0.22 if shot==0 else 0.78,9.3,-0.12)
        if shot!=0:
            genesis_fog(world,"IceFlameSide",true,Vector3(cold_x-1.7,1.6,1.0),Vector2(14,10),0.58,22.0,0.38)
    if shot >= 2:
        var hot_x := 4.5 if shot==3 else 0.0
        var flame := Node3D.new()
        flame.name = "FireVortex"
        world.add_child(flame)
        flame.position = Vector3(hot_x,1,-1)
        emit(flame,"Embers",Vector3(0,2,0),Vector3(4,3,2),Color(1,0.55,0.13,0.94),480,0.029,Vector3(0,1.5,0),3.0)
        genesis_fog(world,"FireVeil",false,Vector3(hot_x,2.1,-1.7),Vector2(19,13),0.88,3.2,0.12)
        genesis_fog(world,"FireVeilFront",false,Vector3(hot_x+1.6,1.6,1.0),Vector2(14,11),0.70,11.8,-0.38)
    if volumetric():
        if shot!=2:
            fog_light(world,"ColdScattering",Vector3(-5 if shot==3 else -2,5,-4),Color("#8bcaff"),3.2,21.0)
        if shot>=2:
            fog_light(world,"HotScattering",Vector3(5 if shot==3 else 2,3,-4),Color("#ff9342"),4.5,20.0)
    if shot==3:
        if volumetric():
            fog_light(world,"CollisionFlash",Vector3(0,3,0),Color("#d6efff"),0.0,16.0)
        genesis_fog(world,"CollisionSteam",true,Vector3(0,2,2.0),Vector2(12,10),0.82,17.0,0.0)
        var steam := world.get_node("CollisionSteam") as Node3D
        var steam_mat := fog_material(steam)
        steam_mat.set_shader_parameter("neutral",true)
        steam_mat.set_shader_parameter("density",0.0)
        emit(world,"CollisionSparks",Vector3(0,2,0),Vector3(2,2,2),Color(1,0.8,0.35,0.9),400,0.032,Vector3(0,1.4,0),2.5)
        bolt(world,"CollisionBolt",Vector3(-3,4,0),Vector3(3,1,0))
        bolt(world,"CollisionBoltSecond",Vector3(-2.6,1,0.6),Vector3(2.4,4,0.6))

static func genesis_sample(world: Node3D, shot: int, t: float) -> void:
    for label in ["IceVeil","IceVeilFront","IceFlameSide","FireVeil","FireVeilFront","CollisionSteam"]:
        var veil := world.get_node_or_null(label) as Node3D
        if veil==null:
            continue
        var mat := fog_material(veil)
        mat.set_shader_parameter("phase",t*5.0)
        if volumetric():
            mat.set_shader_parameter("flash",maxf(0.0,sin(t*TAU*3.0))*0.6 if shot==3 else 0.0)
        if shot==3:
            if label=="CollisionSteam":
                mat.set_shader_parameter("density",smoothstep(0.20,0.92,t)*0.92)
                veil.scale = Vector3.ONE*lerpf(0.6,1.4,t)
            else:
                var side := -1.0 if label.begins_with("Ice") else 1.0
                var offset := -1.7 if label=="IceFlameSide" else (1.6 if label=="FireVeilFront" else 0.0)
                veil.position.x = side*lerpf(4.5,0.65,t)+offset
                veil.scale = Vector3.ONE*lerpf(0.85,1.15,t)
    var flash_lamp := world.get_node_or_null("CollisionFlash") as OmniLight3D
    if flash_lamp!=null:
        flash_lamp.light_energy = 5.0*pow(maxf(0.0,sin(t*TAU*3.0)),12.0)
    var arc := world.get_node_or_null("CollisionBoltSecond") as Node3D
    if arc!=null:
        sample_bolt(arc,t*5.0,t>0.24 and sin(t*TAU*3.0+2.1)>0.88)

static func decorate(world: Node3D, page: int, shot: int) -> void:
    match page:
        0:
            genesis(world,shot)
        1:
            var mist := Node3D.new()
            mist.name = "IceVortex"
            world.add_child(mist)
            mist.position = Vector3(0,2,3.0)
            genesis_fog(mist,"BirthMistBack",true,Vector3(-1,0,-1.5),Vector2(18,9),0.65,5.2,0.05)
            genesis_fog(mist,"BirthMistFront",true,Vector3(1,0.8,1.5),Vector2(15,8),0.54,12.7,-0.12)
            if volumetric():
                fog_light(world,"BirthFlash",Vector3(-2,5,1),Color("#d2ebff"),1.0,18.0)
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
            if volumetric():
                genesis_fog(world,"ForestMist",true,Vector3(0,0.9,0),Vector2(35,3.2),0.38,4.7,0.0)
            else:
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
            if page==0:
                node.rotation.y = t*2.7*(1.0 if label=="IceVortex" else -1.0)
            if page==0 and shot==3:
                node.position.x = lerpf(-5.0 if label=="IceVortex" else 5.0,0.0,t)
                node.scale = Vector3.ONE*lerpf(0.8,1.35,t)
            elif page==1:
                for layer in node.get_children():
                    if layer is MeshInstance3D or layer is FogVolume:
                        var mat := fog_material(layer as Node3D)
                        mat.set_shader_parameter("phase",(float(shot)+t)*4.0)
                        mat.set_shader_parameter("density",lerpf(0.80,0.08,t) if shot==3 else 0.85)
                if shot==3:
                    node.position.y = lerpf(2.0,0.6,t)
                    node.scale = Vector3(1.3,lerpf(1.0,0.35,t),1.3)
    var birth_flash := world.get_node_or_null("BirthFlash") as OmniLight3D
    if birth_flash!=null:
        birth_flash.light_energy = (0.5+5.0*pow(maxf(0.0,sin(t*TAU*3.0)),12.0)) if shot!=3 or t<0.35 else 0.0
    for label in ["BirthBolt","CollisionBolt"]:
        var arc := world.get_node_or_null(label) as Node3D
        if arc!=null:
            sample_bolt(arc,t*5.0,(shot!=3 or page==0 or t<0.35) and sin(t*TAU*3.0)>0.88)
    if page==4:
        if volumetric():
            fog_material(world.get_node("ForestMist") as Node3D).set_shader_parameter("phase",(float(shot)+t)*4.0)
        var loki := world.get_node("SeatedLoki") as Node3D
        for suffix in ["L","R"]:
            var arc := loki.get_node("Cuff"+suffix+"/ChainArc") as Node3D
            sample_bolt(arc,t*8.0,shot==3 and t>0.08 and t<0.78 and sin(t*TAU*4.0)>0.35)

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
    col += vec3(0.72,0.85,1.0)*stars*(1.0-daylight)*(1.0-cosmic);
    // No colored nebula in primordial space.
    col = mix(col,vec3(0.0),cosmic);
    col += vec3(0.56,0.65,0.78)*stars*cosmic*0.34;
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
