extends RefCounted
## Original intro particles, using Godot 4.5 built-ins only.
## GPU only; no CPU particle fallback. Compatibility baseline with optional lower budget.
static var soft: Texture2D
static var spark_hot: Texture2D
static var spark_cold: Texture2D
const CLOUD_NOISE = preload("res://assets/packs/default/intro/intro_cloud_noise.tres")

static func quality() -> String:
    var requested := OS.get_environment("RAGNAROK_INTRO_QUALITY").to_lower()
    return requested if requested in ["vega","balanced","high","ultra"] else "vega"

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

# Tiny tapered emissive marks, not soft circular cloud sprites.
static func spark_texture(hot: bool) -> Texture2D:
    var cached := spark_hot if hot else spark_cold
    if cached!=null:
        return cached
    var image := Image.create_empty(16,32,false,Image.FORMAT_RGBA8)
    for y in range(32):
        for x in range(16):
            var u := (float(x)+0.5)/8.0-1.0
            var v := (float(y)+0.5)/16.0-1.0
            var shape := maxf(absf(u)*1.6+absf(v)*0.85,absf(v))
            var alpha := pow(clampf(1.0-shape,0.0,1.0),0.85)
            var core := clampf(1.0-absf(v+0.35)*1.8,0.0,1.0)
            var tint := Color(1.0,0.74+0.26*core,0.31+0.69*core,alpha) if hot else Color(0.61+0.39*core,0.82+0.18*core,1.0,alpha)
            image.set_pixel(x,y,tint)
    var tex := ImageTexture.create_from_image(image)
    if hot:
        spark_hot = tex
    else:
        spark_cold = tex
    return tex

static func budget() -> float:
    var name := (RenderingServer.get_video_adapter_name()+" "+RenderingServer.get_video_adapter_vendor()).to_lower()
    var requested := OS.get_environment("RAGNAROK_PARTICLES").to_lower()
    if DisplayServer.get_name()=="headless" or requested=="off" or "llvmpipe" in name or "softpipe" in name or "swiftshader" in name or name.strip_edges().is_empty():
        return 0.0
    if requested=="high":
        return 1.0 if quality() in ["high","ultra"] else 0.45
    if requested!="low" and ("intel" in name and "arc" in name):
        return 0.7
    if requested=="low" or "intel" in name or "vega" in name or "radeon graphics" in name or "radeon(tm) graphics" in name or "gtx" in name:
        return 0.35
    return 0.7

static func emit(parent: Node3D, label: String, pos: Vector3, extent: Vector3, tint: Color, amount: int, size: float, velocity: Vector3, life: float = 5.0) -> Node3D:
    var ratio := budget()
    var mesh := QuadMesh.new()
    var spark := label in ["CosmicDust","IceCrystals","Embers","CollisionSparks","ArcSparks","FireEmbers","DivineAura","IslandStars","Blizzard"]
    var rain := label.begins_with("Rain")
    mesh.size = Vector2(0.012,size*1.65) if rain else (Vector2(size*0.48,size*1.7) if spark else Vector2.ONE*size)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if spark else BaseMaterial3D.BILLBOARD_ENABLED
    mat.albedo_texture = spark_texture(tint.r>tint.b) if spark else texture()
    mat.albedo_color = tint
    mat.disable_fog = false
    mat.vertex_color_use_as_albedo = true
    if spark:
        # Unshaded, alpha-masked core; no flat emissive quad or large bloom halo.
        mat.emission_enabled = false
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
    p.amount = clampi(roundi(float(amount)*ratio),1,1400 if rain else (480 if spark else 320))
    p.lifetime = life
    p.preprocess = life
    p.fixed_fps = 24
    p.local_coords = true
    p.visibility_aabb = AABB(-extent-Vector3.ONE*(size+velocity.length()*life), (extent+Vector3.ONE*(size+velocity.length()*life))*2.0)
    var process := ParticleProcessMaterial.new()
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = extent
    process.direction = velocity.normalized() if velocity.length()>0.01 else Vector3.UP
    process.spread = 4.0 if rain else 28.0
    process.gravity = Vector3.ZERO
    process.initial_velocity_min = velocity.length()*(0.78 if rain else 0.35)
    process.initial_velocity_max = velocity.length()
    process.scale_min = 0.75 if rain else (0.42 if spark else 0.55)
    process.scale_max = 1.05 if spark else (1.15 if rain else 1.4)
    if spark:
        process.angle_min = -180.0
        process.angle_max = 180.0
        process.angular_velocity_min = -25.0
        process.angular_velocity_max = 25.0
        process.radial_accel_min = -0.22
        process.radial_accel_max = 0.05
        if label=="Embers" or label=="FireEmbers":
            process.gravity = Vector3(0,-0.30,0)
        elif label=="IceCrystals":
            process.gravity = Vector3(0,-0.10,0)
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

# A thin emissive 3D channel plus a bounded participating-media halo.
# Geometry is deterministic; variants change at each discharge, not every frame.
static func channel_segment(surface: SurfaceTool, a: Vector3, b: Vector3, radius: float) -> void:
    if a.distance_squared_to(b)<0.000001:
        return
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius*0.72
    mesh.bottom_radius = radius
    mesh.height = a.distance_to(b)
    mesh.radial_segments = 5
    mesh.rings = 1
    var transform := Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*0.5)
    surface.append_from(mesh,0,transform)

static func bolt_geometry(parent: Node3D, a: Vector3, b: Vector3, right: Vector3, normal: Vector3, seed: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed
    var length := a.distance_to(b)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(0.81,0.93,1.0)
    mat.emission_enabled = true
    mat.emission = Color(0.63,0.82,1.0)
    mat.emission_energy_multiplier = 1.8
    # The same exact segments drive the opaque core and its fog emission.
    var inverse := Transform3D(Basis(right,(b-a).normalized(),normal),(a+b)*0.5).affine_inverse()
    var bounds := Vector3.ZERO
    for variant in range(2):
        var group := Node3D.new()
        group.name = "Variant%d"%variant
        parent.add_child(group)
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        var points: Array[Vector3] = [a]
        for i in range(1,13):
            var u := float(i)/13.0
            points.append(a.lerp(b,u)+sin(u*PI)*length*(right*rng.randf_range(-0.15,0.15)+normal*rng.randf_range(-0.07,0.07)))
        points.append(b)
        var starts := PackedVector4Array()
        var ends := PackedVector4Array()
        var radius := clampf(length*0.036,0.023,0.24)
        for i in range(points.size()-1):
            channel_segment(surface,points[i],points[i+1],clampf(length*0.0024,0.003,0.014))
            var from := inverse*points[i]
            var to := inverse*points[i+1]
            starts.append(Vector4(from.x,from.y,from.z,radius))
            ends.append(Vector4(to.x,to.y,to.z,1.0))
        for i in [3,6,9]:
            var origin := points[i]
            var side := -1.0 if i%2==0 else 1.0
            var end := origin+(b-a)*0.18+right*length*side*rng.randf_range(0.13,0.27)+normal*length*0.08
            var mid := origin.lerp(end,0.47)+right*length*rng.randf_range(-0.035,0.035)
            channel_segment(surface,origin,mid,clampf(length*0.0014,0.002,0.008))
            channel_segment(surface,mid,end,clampf(length*0.0008,0.001,0.005))
            var local_origin := inverse*origin
            var local_mid := inverse*mid
            var local_end := inverse*end
            starts.append(Vector4(local_origin.x,local_origin.y,local_origin.z,radius*0.72))
            ends.append(Vector4(local_mid.x,local_mid.y,local_mid.z,0.56))
            starts.append(Vector4(local_mid.x,local_mid.y,local_mid.z,radius*0.52))
            ends.append(Vector4(local_end.x,local_end.y,local_end.z,0.30))
        # 13 primary segments and six branch segments; one bounded fog box per bolt.
        assert(starts.size()==19 and ends.size()==19)
        for i in range(starts.size()):
            var start: Vector4 = starts[i]
            var finish: Vector4 = ends[i]
            var padding := Vector3.ONE*(start.w*2.7)
            var extent := Vector3(absf(start.x),absf(start.y),absf(start.z)).max(Vector3(absf(finish.x),absf(finish.y),absf(finish.z)))+padding
            bounds = bounds.max(extent)
        group.set_meta("channel_starts",starts)
        group.set_meta("channel_ends",ends)
        var channel := MeshInstance3D.new()
        channel.mesh = surface.commit()
        channel.material_override = mat
        channel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        group.add_child(channel)
        group.visible = variant==0
    parent.set_meta("volume_size",bounds*2.0)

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
    if volumetric():
        line.hide()
        var channels := Node3D.new()
        channels.name = "BoltGeometry"
        group.add_child(channels)
        bolt_geometry(channels,a,b,right,normal,absi(label.hash()))
        var halo := FogVolume.new()
        halo.name = "LightningVolume"
        halo.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
        halo.size = channels.get_meta("volume_size")
        var halo_mat := ShaderMaterial.new()
        halo_mat.shader = preload("res://scripts/shaders/intro_lightning_volume.gdshader")
        halo_mat.set_shader_parameter("segment_starts",channels.get_child(0).get_meta("channel_starts"))
        halo_mat.set_shader_parameter("segment_ends",channels.get_child(0).get_meta("channel_ends"))
        halo.set_meta("active_variant",0)
        halo.material = halo_mat
        group.add_child(halo)
        halo.transform = Transform3D(Basis(right,direction,normal),(a+b)*0.5)
        var lamp := fog_light(group,"LightningLight",(a+b)*0.5,Color("#b9dcff"),0.0,clampf(a.distance_to(b)*2.8,1.0,22.0))
        lamp.shadow_enabled = false
    emit(group,"ArcSparks",b,Vector3(0.3,0.3,0.3),Color(0.7,0.9,1,1),80,0.012,Vector3(0,0.4,0),0.7)
    return group

static func sample_bolt(arc: Node3D, seconds: float, visible_now: bool) -> void:
    arc.visible = visible_now
    var plane := arc.get_node("LightningShader") as MeshInstance3D
    var mat := plane.material_override as ShaderMaterial
    mat.set_shader_parameter("phase",seconds)
    mat.set_shader_parameter("pulse",0.85+0.15*sin(seconds*37.0))
    var halo := arc.get_node_or_null("LightningVolume") as FogVolume
    if halo!=null:
        var pulse := (0.85+0.15*sin(seconds*39.0)) if visible_now else 0.0
        var halo_mat := halo.material as ShaderMaterial
        halo_mat.set_shader_parameter("pulse",pulse)
        halo_mat.set_shader_parameter("phase",seconds)
        var lamp := arc.get_node("LightningLight") as OmniLight3D
        lamp.light_energy = pulse*clampf(halo.size.y*0.28,0.2,2.4)
        lamp.light_volumetric_fog_energy = 0.55
        var geometry := arc.get_node("BoltGeometry") as Node3D
        var variant := int(floor(seconds*19.0))%2
        if int(halo.get_meta("active_variant",0))!=variant:
            var selected := geometry.get_child(variant)
            halo_mat.set_shader_parameter("segment_starts",selected.get_meta("channel_starts"))
            halo_mat.set_shader_parameter("segment_ends",selected.get_meta("channel_ends"))
            halo.set_meta("active_variant",variant)
        for i in range(geometry.get_child_count()):
            (geometry.get_child(i) as Node3D).visible = i==variant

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
    lamp.light_volumetric_fog_energy = 0.85
    lamp.omni_range = reach
    # A point shadow needs six faces; directional shadows provide the main depth.
    lamp.shadow_enabled = quality()=="ultra" and label=="AsgardGold"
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
        volume_mat.set_shader_parameter("noise_field",CLOUD_NOISE)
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
    # Pure black sky; only element-borne sparks, no luminous cosmic dust.
    if shot != 2:
        var cold_x := -4.5 if shot==3 else 0.0
        # Keep the established group name for review; small flakes, no round cloud sprites.
        var ice := Node3D.new()
        ice.name = "IceVortex"
        world.add_child(ice)
        ice.position = Vector3(cold_x,1,-1)
        emit(ice,"IceCrystals",Vector3(0,2,0),Vector3(4,3,2),Color(0.79,0.93,1,0.94),480,0.014,Vector3(0.24,0.48,0.10),3.2)
        genesis_fog(world,"IceVeil",true,Vector3(cold_x,2,-3.8),Vector2(13.5,7.5),0.22 if shot==0 else 0.78,1.7,0.10)
        genesis_fog(world,"IceVeilFront",true,Vector3(cold_x-0.8,2.4,0.0),Vector2(10.0,6.0),0.14 if shot==0 else 0.40,9.3,-0.12)
        if shot!=0 and (not volumetric() or quality() in ["high","ultra"]):
            genesis_fog(world,"IceFlameSide",true,Vector3(cold_x-1.7,1.6,1.0),Vector2(9,6.2),0.24,22.0,0.38)
    if shot >= 2:
        var hot_x := 4.5 if shot==3 else 0.0
        var flame := Node3D.new()
        flame.name = "FireVortex"
        world.add_child(flame)
        flame.position = Vector3(hot_x,1,-1)
        emit(flame,"Embers",Vector3(0,2,0),Vector3(4,3,2),Color(1,0.78,0.35,0.96),480,0.016,Vector3(-0.2,1.7,0.12),2.6)
        genesis_fog(world,"FireVeil",false,Vector3(hot_x,2.1,-2.0),Vector2(13.2,7.5),0.72,3.2,0.12)
        genesis_fog(world,"FireVeilFront",false,Vector3(hot_x+1.6,1.6,1.0),Vector2(8.0,5.5),0.35,11.8,-0.38)
        if volumetric():
            for flame_name in ["FireVeil","FireVeilFront"]:
                fog_material(world.get_node(flame_name) as Node3D).set_shader_parameter("kind",1)
    if volumetric():
        if shot!=2:
            fog_light(world,"ColdScattering",Vector3(-5 if shot==3 else -2,5,-4),Color("#b4dbff"),2.0,16.0)
        if shot>=2:
            fog_light(world,"HotScattering",Vector3(5 if shot==3 else 2,3,-4),Color("#ffb26a"),2.8,16.0)
    if shot==3:
        if volumetric():
            fog_light(world,"CollisionFlash",Vector3(0,3,0),Color("#d6efff"),0.0,16.0)
        genesis_fog(world,"CollisionSteam",true,Vector3(0,2,2.0),Vector2(6.5,4.7),0.52,17.0,0.0)
        var steam := world.get_node("CollisionSteam") as Node3D
        var steam_mat := fog_material(steam)
        steam_mat.set_shader_parameter("neutral",true)
        steam_mat.set_shader_parameter("density",0.0)
        emit(world,"CollisionSparks",Vector3(0,2,0),Vector3(2,2,2),Color(1,0.81,0.38,0.9),400,0.017,Vector3(0,1.4,0),2.5)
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
            mat.set_shader_parameter("cosmic_edge",true)
            mat.set_shader_parameter("flash",pow(maxf(0.0,sin(t*TAU*3.0)),10.0)*0.20 if shot==3 else 0.0)
        if shot==3:
            if label=="CollisionSteam":
                mat.set_shader_parameter("density",smoothstep(0.20,0.92,t)*0.92)
                veil.scale = Vector3.ONE*lerpf(0.75,1.05,t)
            else:
                var side := -1.0 if label.begins_with("Ice") else 1.0
                var offset := -1.7 if label=="IceFlameSide" else (1.6 if label=="FireVeilFront" else 0.0)
                veil.position.x = side*lerpf(5.2,2.4,t)+offset
                veil.scale = Vector3.ONE*lerpf(0.90,1.05,t)
    var flash_lamp := world.get_node_or_null("CollisionFlash") as OmniLight3D
    if flash_lamp!=null:
        flash_lamp.light_energy = 2.2*pow(maxf(0.0,sin(t*TAU*3.0)),16.0)
    var arc := world.get_node_or_null("CollisionBoltSecond") as Node3D
    if arc!=null:
        sample_bolt(arc,t*5.0,t>0.24 and sin(t*TAU*3.0+2.1)>0.88)

# Large diffuse phenomena use native FogVolumes under Forward+.
# Compatibility retains the prior layered vapor shader, not CPU particles.
static func atmosphere(parent: Node3D, label: String, frost: bool, pos: Vector3, size: Vector3, alpha: float, seed: float, kind: int = 0, neutral: bool = false) -> void:
    genesis_fog(parent,label,frost,pos,Vector2(size.x,size.y),alpha,seed,0.0)
    var cloud := parent.get_node(label) as Node3D
    cloud.set_meta("intro_atmosphere",true)
    cloud.set_meta("intro_kind",kind)
    var mat := fog_material(cloud)
    mat.set_shader_parameter("neutral",neutral)
    if cloud is FogVolume:
        (cloud as FogVolume).size = size
        mat.set_shader_parameter("kind",kind)

static func rain(parent: Node3D, label: String, pos: Vector3, extent: Vector3, count: int) -> Node3D:
    return emit(parent,label,pos,extent,Color(0.64,0.77,0.84,0.40),count,0.22,Vector3(-0.65,-9.0,0.24),1.5)

static func atmosphere_sample(parent: Node3D, seconds: float) -> void:
    for child in parent.get_children():
        if child is Node3D and child.has_meta("intro_atmosphere"):
            var mat := fog_material(child as Node3D)
            mat.set_shader_parameter("phase",seconds)
        elif child is Node3D and str(child.name).begins_with("FlameGiant"):
            atmosphere_sample(child as Node3D,seconds)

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
            if shot>=2:
                atmosphere(world,"ValleyMist",true,Vector3(0,0.95,-9),Vector3(38,2.5,42),0.22,34.0,0,true)
                atmosphere(world,"RainClouds",true,Vector3(0,15,-26),Vector3(48,7,30),0.13,5.2,0,true)
                if shot==2:
                    rain(world,"RainCreation",Vector3(0,7,-4),Vector3(19,5,20),1200)
                else:
                    atmosphere(world,"DawnLight",false,Vector3(-13,9,-28),Vector3(42,14,30),0.18,7.3,2,true)
        3:
            atmosphere(world,"CelestialClouds",true,Vector3(0,8,-20),Vector3(52,9,35),0.16,27.0,0,true)
            atmosphere(world,"DivineAuraVolume",false,Vector3(0,5,-12),Vector3(27,14,28),0.12,14.2,2)
            emit(world,"DivineAura",Vector3(0,1,-10),Vector3(24,5,21),Color(1,0.84,0.51,0.8),440,0.028,Vector3(0,0.38,0),7.0)
            if shot==0:
                if quality() in ["high","ultra"]:
                    atmosphere(world,"AbyssColdCloud",true,Vector3(-27,-13,-17),Vector3(36,12,34),0.22,15.2,0)
                    atmosphere(world,"AbyssGoldCloud",false,Vector3(24,-11,-20),Vector3(33,11,30),0.16,23.1,2)
                atmosphere(world,"AbyssDepth",true,Vector3(0,-20,-14),Vector3(52,15,42),0.30,4.0,0,true)
                emit(world,"IslandStars",Vector3(0,10,-55),Vector3(70,35,10),Color(0.6,0.84,1,0.6),260,0.045,Vector3(0,0.01,0),12.0)
            if volumetric():
                fog_light(world,"AsgardGold",Vector3(-12,14,-20),Color("#ffe0a2"),3.1,38.0)
                var rim := fog_light(world,"AsgardRim",Vector3(16,7,-35),Color("#a3ceff"),1.8,40.0)
                rim.shadow_enabled = false
                if shot==3:
                    fog_light(world,"WorldTreeLight",Vector3(-6,13,-24),Color("#ffe8b6"),2.8,26.0)
                    atmosphere(world,"WorldTreeMist",true,Vector3(0,1.4,-27),Vector3(27,4.0,25),0.42,19.5,0,true)
        4:
            atmosphere(world,"ForestMist",true,Vector3(0,0.9,0),Vector3(35,3.2,30),0.44,4.7,0,true)
            atmosphere(world,"StormMist",true,Vector3(0,4,-3),Vector3(33,8,31),0.0,12.1,0,true)
            var rainfall := rain(world,"RainLoki",Vector3(0,7,-1),Vector3(16,5,16),1100)
            rainfall.hide()
            var loki := world.get_node("SeatedLoki") as Node3D
            for suffix in ["L","R"]:
                var cuff := loki.get_node("Cuff"+suffix) as Node3D
                var arc := bolt(cuff,"ChainArc",Vector3(0,0,0),Vector3(0.28,0.55,0.12))
                arc.hide()
            var storm := bolt(world,"LokiStormBolt",Vector3(-8,12,-7),Vector3(1,2,-3))
            storm.hide()
        5:
            if shot==1:
                emit(world,"Blizzard",Vector3(4,4,-1),Vector3(13,5,10),Color(0.77,0.92,1,0.9),480,0.042,Vector3(-2,-0.8,0.3))
                atmosphere(world,"ColdHaze",true,Vector3(4,1.4,-1),Vector3(30,5,24),0.72,12.3,0)
                atmosphere(world,"FrostStorm",true,Vector3(2,7,-8),Vector3(32,12,27),0.52,31.0,0,true)
            elif shot==2:
                emit(world,"FireEmbers",Vector3(0,2,-1),Vector3(12,2,9),Color(1,0.4,0.04,0.9),480,0.032,Vector3(0.35,1.8,0))
                atmosphere(world,"HeatHaze",false,Vector3(0,3,-2),Vector3(25,6,20),0.42,17.1,1)
                atmosphere(world,"SmokeCanopy",false,Vector3(0,10,-7),Vector3(28,9,22),0.25,19.1,0,true)
                # Keep the large heat plume and sparks; two nearer giants get a local flame volume.
                var local_flames := 0
                for child in world.get_children():
                    if child is Node3D and str(child.name).begins_with("FlameGiant") and local_flames<2:
                        atmosphere(child as Node3D,"BodyFlames",false,Vector3(0,1.1,0),Vector3(1.2,2.8,1.2),0.45,float(str(child.name).hash()%50),1)
                        local_flames += 1
                if volumetric():
                    var firelight := fog_light(world,"SurturGlow",Vector3(-5,3,-1),Color("#ff9d42"),4.0,22.0)
                    firelight.shadow_enabled = false
            else:
                atmosphere(world,"BattleDust",true,Vector3(0,1,0),Vector3(40,4,30),0.36,20.1,0,true)
                if shot==3:
                    atmosphere(world,"BattleStorm",true,Vector3(0,15,-18),Vector3(72,12,42),0.56,11.0,0,true)
                    rain(world,"RainBattle",Vector3(0,9,-4),Vector3(20,6,24),1400)
                    bolt(world,"BattleBolt",Vector3(15,18,-20),Vector3(7,1,-12))

static func sample(world: Node3D, page: int, shot: int, t: float) -> void:
    atmosphere_sample(world,(float(shot)+t)*4.0)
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
        var rainfall := world.get_node("RainLoki") as Node3D
        rainfall.visible = shot==3
        if rainfall is GPUParticles3D:
            (rainfall as GPUParticles3D).emitting = shot==3
        var storm_mist := world.get_node("StormMist") as Node3D
        storm_mist.visible = shot==3
        fog_material(storm_mist).set_shader_parameter("opacity",0.28*smoothstep(0.0,0.6,t) if shot==3 else 0.0)
        sample_bolt(world.get_node("LokiStormBolt") as Node3D,t*8.0,shot==3 and sin(t*TAU*4.0)>0.88)
        var loki := world.get_node("SeatedLoki") as Node3D
        for suffix in ["L","R"]:
            var arc := loki.get_node("Cuff"+suffix+"/ChainArc") as Node3D
            sample_bolt(arc,t*8.0,shot==3 and t>0.08 and t<0.78 and sin(t*TAU*4.0)>0.35)
    if page==5 and shot==3:
        sample_bolt(world.get_node("BattleBolt") as Node3D,t*8.0,sin(t*TAU*3.0)>0.91)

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
    col += vec3(0.23,0.14,0.035)*divine*pow(1.0-h,2.0)*(1.0-cosmic);
    COLOR = col;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    var sky := Sky.new()
    sky.radiance_size = Sky.RADIANCE_SIZE_64
    sky.sky_material = mat
    return sky
