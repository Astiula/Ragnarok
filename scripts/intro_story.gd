extends RefCounted
## Deterministic cinematic blockout: 24 timed shots, independent of production assets.
const F = preload("res://scripts/character_factory.gd")
const L = preload("res://scripts/intro_loki.gd")
const VFX = preload("res://scripts/intro_v2_fx.gd")
const STARTS = [
    [0.0, 5.0, 10.0, 15.0],
    [0.0, 4.0, 8.0, 12.0],
    [0.0, 4.0, 10.0, 15.0],
    [0.0, 6.0, 12.0, 17.0],
    [0.0, 4.0, 8.0, 12.0],
    [0.0, 4.0, 8.0, 12.0],
]
const LENGTHS = [20.0, 16.0, 20.0, 24.0, 20.0, 20.0]
const NAMES = [
    ["Kosmiczna otchłań", "Lodowe kłęby Niflheimu", "Płomienny wir Muspellheimu", "Przenikanie wirów"],
    ["Ymir i Audumla w mgle", "Ymir na ziemi", "Błyskawice w lodowej mgle", "Mgła ustępuje"],
    ["Trzej bracia", "Wyrastają góry", "Rzeki i życie", "Pierwszy świt"],
    ["Asgard ponad chmurami", "Przelot przez Bifrost", "Brama bogów", "Yggdrasill"],
    ["Loki na skale", "Kajdany i kamień", "Twarz Lokiego", "Zerwanie kajdan i potomstwo"],
    ["Armia bogów", "Thrym i lodowi giganci", "Surtur i płomienni giganci", "Początek bitwy"],
]
const CUES = [
    ["rumble", "wind", "fire", "impact"],
    ["wind", "rumble", "rumble", "horn"],
    ["rumble", "impact", "wind", "horn"],
    ["horn", "wind", "horn", "wind"],
    ["wind", "chain", "rumble", "impact"],
    ["horn", "rumble", "chain", "impact"],
]
const CAM = [
    [[Vector3(0,3.8,16),Vector3(0,3,12),Vector3(0,1,-2),68.0],
     [Vector3(-3.2,2.8,12),Vector3(-2,2.6,9),Vector3(0,2,-1),65.0],
     [Vector3(3,3,12),Vector3(2,2.8,9),Vector3(0,2,-1),65.0],
     [Vector3(0,3.8,10),Vector3(0,3,7),Vector3(0,1.6,-1),64.0]],
    [[Vector3(0,2.4,13),Vector3(0,2.0,9),Vector3(0,3,0),58.0],
     [Vector3(3.0,1.3,9),Vector3(2.0,1.6,6),Vector3(0,4,0),58.0],
     [Vector3(0.55,5.15,3.4),Vector3(0.3,5.3,2.8),Vector3(0,5.45,0),36.0],
     [Vector3(9,4,14),Vector3(10,4.4,16),Vector3(2,2.8,0),63.0]],
    [[Vector3(0,2.6,16),Vector3(0,2.6,13),Vector3(0,1.6,-4),65.0],
     [Vector3(0,1.6,17),Vector3(0,2.4,15),Vector3(0,3.8,-7),70.0],
     [Vector3(-8,1.6,17),Vector3(1,1.9,12),Vector3(0,1.0,-8),70.0],
     [Vector3(2,1.8,20),Vector3(2,2.8,27),Vector3(0,1.5,-11),72.0]],
    [[Vector3(35,12,42),Vector3(30,9,38),Vector3(0,0,-12),70.0],
     [Vector3(0,2.5,32),Vector3(0,2.3,5),Vector3(0,3,-7),65.0],
     [Vector3(-2,1.9,6),Vector3(1.5,2.1,1.5),Vector3(0,2.7,-8),61.0],
     [Vector3(0,2,-15),Vector3(0,8,-11.8),Vector3(0,15,-27),76.0]],
    [],
    [[Vector3(-8,2.0,13),Vector3(-4,1.7,10),Vector3(-4,1.5,-1),60.0],
     [Vector3(1,2.4,17),Vector3(1,2.5,15),Vector3(1,2.4,-3),65.0],
     [Vector3(0,2.4,17),Vector3(0,2.5,15),Vector3(0,2.4,-3),65.0],
     [Vector3(0,9,18),Vector3(0,10,20),Vector3(0,1,0),68.0]],
]
const SKY = [Color("#111824"),Color("#536879"),Color("#849aa8"),Color("#a3b8cd"),Color("#101b20"),Color("#272c3e")]

static func index_at(page: int, elapsed: float) -> int:
    var index := 0
    for i in range(4):
        if elapsed >= float(STARTS[page][i]):
            index = i
    return index

static func shot_end(page: int, shot: int) -> float:
    return float(STARTS[page][shot + 1]) if shot < 3 else float(LENGTHS[page])

static func fraction(page: int, shot: int, elapsed: float) -> float:
    var start := float(STARTS[page][shot])
    return clampf((elapsed - start) / (shot_end(page, shot) - start), 0.0, 1.0)

static func code(page: int, shot: int) -> String:
    return "%d%s" % [page + 1, ["A","B","C","D"][shot]]

static func frame_camera(camera: Camera3D, page: int, shot: int, elapsed: float) -> void:
    if page == 4:
        L.frame_camera(camera, elapsed)
        return
    var u := fraction(page, shot, elapsed)
    var t := u * u * (3.0 - 2.0 * u)
    if page == 5 and shot == 3:
        var target := Vector3(0,1.0,0)
        var height := lerpf(1.6,8.0,t)
        var distance := lerpf(5.0,40.0,t)
        camera.fov = lerpf(70.0,120.0,t)
        camera.position = Vector3(0,height,sqrt(distance*distance-pow(height-target.y,2)))
        camera.look_at(target)
        return
    var data: Array = CAM[page][shot]
    var start: Vector3 = data[0]
    var finish: Vector3 = data[1]
    var target: Vector3 = data[2]
    camera.fov = float(data[3])
    camera.position = start.lerp(finish,t)
    camera.look_at(target)

static func _group(parent: Node3D, label: String, pos: Vector3 = Vector3.ZERO) -> Node3D:
    var node := Node3D.new()
    node.name = label
    parent.add_child(node)
    node.position = pos
    return node

static func _actor(parent: Node3D, label: String, team: int, pos: Vector3, factor: float = 1.0, yaw: float = PI, key: String = "") -> Node3D:
    var model := F.make_character(label,team)
    if not key.is_empty():
        model.name = key
    parent.add_child(model)
    model.position = pos
    model.scale = Vector3.ONE * factor
    model.rotation.y = yaw
    # Strip the game-counter pedestal only from rigid fallback humanoids.
    if model.has_node("Body"):
        for child in model.get_children():
            if child is MeshInstance3D:
                child.hide()
    _ground_actor(model,pos.y)
    return model

static func _ground_actor(model: Node3D, surface: float = 0.0) -> void:
    # Compute actual lowest visible geometry in parent coordinates, not model origin.
    var lowest := INF
    var body := model.get_node_or_null("Body") as Node3D
    var support := body if body!=null else model
    for child in support.find_children("*","MeshInstance3D",true,false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null or not mesh.is_visible_in_tree() or "/Weapon/" in str(mesh.get_path()):
            continue
        var bounds := mesh.get_aabb()
        for i in range(8):
            var corner := bounds.get_endpoint(i)
            var p := model.get_parent_node_3d().to_local(mesh.to_global(corner))
            lowest = minf(lowest,p.y)
    if is_finite(lowest):
        model.position.y += surface-lowest

static var _surface_materials: Dictionary = {}

static func _surface_material(color: Color, stone: bool) -> ShaderMaterial:
    var key := color.to_html()+str(stone)
    var mat := _surface_materials.get(key) as ShaderMaterial
    if mat==null:
        mat = ShaderMaterial.new()
        mat.shader = preload("res://scripts/shaders/intro_ground.gdshader")
        mat.set_shader_parameter("base_tint",color)
        mat.set_shader_parameter("stone",stone)
        _surface_materials[key] = mat
    return mat

static func _floor(parent: Node3D, color: Color, size: float = 36.0) -> void:
    var ground := F.box(parent,Vector3(0,-0.25,0),Vector3(size,0.5,size),color)
    ground.material_override = _surface_material(color,false)

static func _peak(parent: Node3D, pos: Vector3, width: float, height: float, tint: Color, turn: float = 0.0) -> MeshInstance3D:
    var mesh: Mesh
    if width<0.7:
        var small := CylinderMesh.new()
        small.radial_segments = 8
        small.top_radius = width*0.09
        small.bottom_radius = width
        small.height = height
        mesh = small
    else:
        # Irregular ridges instead of identical five-sided cones.
        var rings: Array[PackedVector3Array] = []
        var rng := RandomNumberGenerator.new()
        rng.seed = int(absf(turn)*10000.0+width*713.0+height*97.0)
        var sides := 12
        for level in range(5):
            var ring := PackedVector3Array()
            var u := float(level)/4.0
            var radius := width*lerpf(1.0,0.08,pow(u,0.72))
            for j in range(sides):
                var a := float(j)*TAU/float(sides)
                var rr := radius*rng.randf_range(0.73,1.22)
                var h := height*(u-0.5)
                if level>0:
                    h += height*rng.randf_range(-0.035,0.035)
                ring.append(Vector3(cos(a)*rr+u*width*0.18,h,sin(a)*rr))
            rings.append(ring)
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        surface.set_smooth_group(-1)
        for level in range(4):
            for j in range(sides):
                var k := (j+1)%sides
                for v in [rings[level][j],rings[level][k],rings[level+1][k],rings[level][j],rings[level+1][k],rings[level+1][j]]:
                    surface.add_vertex(v)
        for j in range(sides):
            surface.add_vertex(rings[4][j])
            surface.add_vertex(rings[4][(j+1)%sides])
            surface.add_vertex(Vector3(width*0.18,height*0.51,0))
        surface.generate_normals()
        mesh = surface.commit()
    var peak := F.part(parent,mesh,pos + Vector3(0,height * 0.5,0),tint)
    if width>=0.7:
        peak.material_override = _surface_material(tint,true)
    peak.rotation.y = turn
    return peak

static func _glow(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radial_segments = 16
    mesh.rings = 8
    var node := MeshInstance3D.new()
    node.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = tint
    node.material_override = mat
    parent.add_child(node)
    node.position = pos
    node.scale = size
    return node

static func _element(parent: Node3D, ice: bool, pos: Vector3) -> Node3D:
    var cluster := _group(parent, "Ice" if ice else "Fire", pos)
    for i in range(9):
        var x := float(i % 3 - 1) * 2.1
        var z := floorf(float(i) / 3.0) * -2.0
        var h := 2.4 + float((i * 7) % 5) * 0.95
        var color := Color("#6aadc8") if ice else Color("#392c30")
        var p := _peak(cluster, Vector3(x,0,z), 1.4, h, color, float(i)*0.7)
        p.rotation.z = sin(float(i)*2.1)*0.13
        if not ice:
            _glow(cluster,Vector3(x,0.45,z+0.9),Vector3(1.5,0.8,0.65),Color("#ee7931"))
    var lamp := OmniLight3D.new()
    cluster.add_child(lamp)
    lamp.position = Vector3(0,3,1)
    lamp.light_color = Color("#84dfff") if ice else Color("#ff662b")
    lamp.light_energy = 2.3
    lamp.omni_range = 11
    return cluster

static func _steam(parent: Node3D, count: int, size: float) -> Node3D:
    var cloud := _group(parent,"Steam")
    for i in range(count):
        var a := float(i) * 2.399963
        var pos := Vector3(cos(a)*size*0.5,0.6+float(i%5)*0.5,sin(a)*size*0.34)
        var mesh := SphereMesh.new()
        mesh.radial_segments = 12
        mesh.rings = 6
        var puff := MeshInstance3D.new()
        puff.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(0.78,0.87,0.91,0.16)
        puff.material_override = mat
        cloud.add_child(puff)
        puff.position = pos
        puff.scale = Vector3(2.0,1.4,1.7)*size*0.45
    return cloud

static func _cow(parent: Node3D, pos: Vector3) -> void:
    var scene := L._load_scene("res://assets/packs/default/characters/audhumla.tscn")
    if scene == null:
        scene = L._load_scene("res://assets/packs/default/creatures/audhumla/audhumla.glb")
    if scene != null:
        var model := scene.instantiate() as Node3D
        if model != null:
            parent.add_child(model)
            model.position = pos
            model.rotation.y = PI - 0.55
            _ground_actor(model,pos.y)
            return
    var cow := _group(parent,"AudhumlaPrototype",pos)
    cow.rotation.y = PI - 0.55
    var white := Color("#dbdad0")
    F.sphere(cow,Vector3(0,1.2,0),Vector3(1.4,1.1,2.3),white)
    F.sphere(cow,Vector3(0,1.55,-1.15),Vector3(0.65,0.85,0.85),white)
    F.sphere(cow,Vector3(0,1.35,-1.55),Vector3(0.55,0.40,0.40),Color("#baa5a0"))
    for x in [-0.46,0.46]:
        for z in [-0.65,0.65]:
            F.cylinder(cow,Vector3(x,0.50,z),0.11,1.0,white)
        var horn := _peak(cow,Vector3(x*0.66,1.88,-1.05),0.08,0.38,Color("#c6ae89"))
        horn.rotation.z = -signf(x)*0.55

static func _landscape(parent: Node3D, living: bool) -> void:
    _floor(parent,Color("#516344") if living else Color("#605d59"),180.0)
    var peaks := _group(parent,"Peaks")
    for i in range(41):
        var x := float(i-20)*3.3
        var height := 2.6 + float((i*5)%7)*0.45 + float(i%4)*1.3
        _peak(peaks,Vector3(x,0,-22.0-float(i%3)*4.0),4.4,height*2.0,Color("#727b79"),i*0.51)
        if i%3==0:
            _peak(peaks,Vector3(x,0,-33),4.0,height*2.5+2.0,Color("#9ba7ac"),i*0.31)
    if living:
        var river := _group(parent,"River")
        var water := ShaderMaterial.new()
        water.shader = preload("res://scripts/shaders/intro_river.gdshader")
        for i in range(22):
            var z0 := float(i)*1.9-21.95
            var z1 := z0+1.9
            var x0 := sin(z0*0.27)*3.0
            var x1 := sin(z1*0.27)*3.0
            var verts := [Vector3(x0-1.8,0.05,z0),Vector3(x0+1.8,0.05,z0),Vector3(x1+1.8,0.05,z1),Vector3(x1-1.8,0.05,z1)]
            var uv := [Vector2(0,z0),Vector2(1,z0),Vector2(1,z1),Vector2(0,z1)]
            var surface := SurfaceTool.new()
            surface.begin(Mesh.PRIMITIVE_TRIANGLES)
            for k in [0,1,2,0,2,3]:
                surface.set_normal(Vector3.UP)
                surface.set_uv(uv[k])
                surface.add_vertex(verts[k])
            var tile := MeshInstance3D.new()
            tile.mesh = surface.commit()
            tile.material_override = water
            river.add_child(tile)
        var tree := L._load_scene(L.TREE)
        for i in range(64):
            var side := -1.0 if i%2==0 else 1.0
            var row := floorf(float(i)/8.0)
            L._terrain_prop(parent,tree,Vector3(side*(6.5+float(i%8)*3.1),0,-19+row*4.7),0.68+float(i%3)*0.17,i*2.39,true)

static func _hall(parent: Node3D, pos: Vector3, size: Vector3) -> void:
    var hall := _group(parent,"Hall",pos)
    F.box(hall,Vector3(0,size.y*0.5,0),size,Color("#bdad89"))
    # Gable roof: two joined planes extending slightly beyond the walls.
    var rise := size.y*0.38
    var half := size.x*0.56
    var roof_length := sqrt(half*half+rise*rise)
    for side in [-1.0,1.0]:
        var cap := F.box(hall,Vector3(float(side)*half*0.5,size.y+rise*0.5,0),Vector3(roof_length,0.14,size.z*1.12),Color("#866839"))
        cap.rotation.z = -float(side)*atan2(rise,half)
    for z_value in [-1.0,1.0]:
        var z: float = float(z_value)
        var gable := ImmediateMesh.new()
        gable.surface_begin(Mesh.PRIMITIVE_TRIANGLES,F.material(Color("#a99878")))
        var normal := Vector3(0,0,z)
        var left := Vector3(-size.x*0.5,size.y,z*size.z*0.5)
        var top := Vector3(0,size.y+rise,z*size.z*0.5)
        var right := Vector3(size.x*0.5,size.y,z*size.z*0.5)
        # Godot front faces are clockwise. Reverse the rear triangle.
        gable.surface_set_normal(normal)
        gable.surface_set_uv(Vector2(0,1))
        gable.surface_add_vertex(left if z>0 else right)
        gable.surface_set_normal(normal)
        gable.surface_set_uv(Vector2(0.5,0))
        gable.surface_add_vertex(top)
        gable.surface_set_normal(normal)
        gable.surface_set_uv(Vector2(1,1))
        gable.surface_add_vertex(right if z>0 else left)
        gable.surface_end()
        var g := MeshInstance3D.new()
        g.mesh = gable
        hall.add_child(g)
    F.box(hall,Vector3(0,size.y*0.33,size.z*0.51),Vector3(size.x*0.30,size.y*0.66,0.08),Color("#443c38"))
    for side in [-1.0,1.0]:
        F.cylinder(hall,Vector3(side*size.x*0.39,size.y*0.5,size.z*0.56),0.19,size.y,Color("#e2cd9e"))

static func _world_trunk(parent: Node3D, material: Material) -> void:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var centers: Array[Vector3] = [Vector3(0,0,0),Vector3(-0.28,2.5,0.16),Vector3(0.18,5.0,0.35),Vector3(0.46,8.0,-0.2),Vector3(-0.18,11.0,0.12),Vector3(0.32,14.0,0.1),Vector3(0.8,17.0,-0.4),Vector3(0.9,19.5,-0.5)]
    var radii := [2.9,2.45,2.0,1.58,1.23,0.85,0.48,0.18]
    var rings: Array[PackedVector3Array] = []
    var sides := 28
    for level in range(centers.size()):
        var ring := PackedVector3Array()
        for j in range(sides+1):
            var angle := float(j%sides)*TAU/float(sides)
            var rr: float = float(radii[level])*(1.0+0.11*sin(angle*7.0+float(level)*0.28)+0.06*cos(angle*11.0-float(level)*0.31))
            ring.append(centers[level]+Vector3(cos(angle)*rr,0,sin(angle)*rr))
        rings.append(ring)
    for level in range(rings.size()-1):
        for j in range(sides):
            var corners := [Vector2i(level,j),Vector2i(level,j+1),Vector2i(level+1,j+1),Vector2i(level+1,j),Vector2i(level,j),Vector2i(level+1,j+1)]
            for corner in corners:
                var pos: Vector3 = rings[corner.x][corner.y]
                surface.set_uv(Vector2(float(corner.y)/float(sides),pos.y/19.5))
                surface.add_vertex(pos)
    surface.generate_normals()
    surface.generate_tangents()
    var trunk := MeshInstance3D.new()
    trunk.name = "FlutedTrunk"
    trunk.mesh = surface.commit()
    trunk.material_override = material
    parent.add_child(trunk)

static func _asgard(parent: Node3D, shot: int) -> void:
    if shot==0:
        var island := CylinderMesh.new()
        island.top_radius = 27.0
        island.bottom_radius = 3.0
        island.height = 15.0
        island.radial_segments = 48
        var land := F.part(parent,island,Vector3(0,-7.5,-12),Color("#37433a"))
        land.name = "FloatingIslandCore"
        land.material_override = _surface_material(Color("#4b4d45"),true)
        var cliff_rock := L._load_scene(L.ROCK)
        for i in range(26):
            var angle := float(i)*TAU/26.0
            var r := 22.0+sin(angle*5.0)*2.1
            var p := Vector3(cos(angle)*r,-2.8-float(i%4)*0.75,-12+sin(angle)*r*0.82)
            L._terrain_prop(parent,cliff_rock,p,2.4+float(i%3)*0.5,angle+0.7,false)
        land.scale.z = 0.82
        var lawn := F.cylinder(parent,Vector3(0,0.05,-12),27.0,0.2,Color("#5a8247"))
        lawn.scale.z = 0.82
        lawn.material_override = _surface_material(Color("#516b38"),false)
    else:
        _floor(parent,Color("#617953"),64.0)
    F.box(parent,Vector3(0,0.25,-12),Vector3(35,0.5,34),Color("#918c79"))
    for i in range(24):
        var side := -1.0 if i%2==0 else 1.0
        var row := floori(float(i)/6.0)
        var column := floori(float(i%6)/2.0)
        _hall(parent,Vector3(side*(4.8+column*5.5),0.5,-2.0-row*7.0),Vector3(3.2,2.4+float(i%3)*0.45,3.2))
    _hall(parent,Vector3(0,0.5,-9),Vector3(5.8,4.6,4.4))
    var colors: Array[Color] = [Color("#bd6265"),Color("#dbab62"),Color("#ded78d"),Color("#79b499"),Color("#75a6db"),Color("#a68cc5")]
    for i in range(6):
        F.box(parent,Vector3((i-2.5)*0.58,0.10,15.0),Vector3(0.58,0.20,45.0),colors[i])
    for i in range(6):
        for side in [-1.0,1.0]:
            F.cylinder(parent,Vector3(side*2.05,0.75,float(i)*3.0-1),0.14,1.5,Color("#bcaa87"))
    if shot!=3:
        var asgard_trees := L._load_scene(L.TREE)
        for i in range(14):
            var side := -1.0 if i%2==0 else 1.0
            L._terrain_prop(parent,asgard_trees,Vector3(side*(18.5+float(i%3)),0.15,-3.0-floorf(float(i)/2.0)*4.0),1.2+float(i%3)*0.13,float(i)*2.39,true)
    if shot == 2:
        for i in range(4):
            _actor(parent,"Einheriar",0,Vector3(-1.35 if i%2==0 else 1.35,0.5,-1.0-floorf(float(i)/2.0)*2.5),0.75,PI)
    if shot == 3:
        var tree := _group(parent,"WorldTree",Vector3(0,0,-27))
        var bark := Color("#554936")
        var bark_material := StandardMaterial3D.new()
        bark_material.albedo_texture = preload("res://assets/packs/default/terrain/trees/trees_basecolor.png")
        bark_material.normal_enabled = true
        bark_material.normal_texture = preload("res://assets/packs/default/terrain/trees/trees_normal.png")
        bark_material.roughness_texture = preload("res://assets/packs/default/terrain/trees/trees_roughness.png")
        bark_material.roughness = 0.95
        bark_material.uv1_scale = Vector3(3.0,4.0,1.0)
        var foliage := SurfaceTool.new()
        foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
        var rng := RandomNumberGenerator.new()
        rng.seed = 8468
        _world_trunk(tree,bark_material)
        for root_index in range(12):
            var angle := float(root_index)*TAU/12.0
            var direction := Vector3(cos(angle),0,sin(angle))
            L._limb(tree,Vector3(0,2.5,0),direction*3.3+Vector3.UP*0.9,0.62,bark)
            L._limb(tree,direction*3.3+Vector3.UP*0.9,direction*5.8+Vector3.UP*0.18,0.27,bark)
        for i in range(18):
            var a := float(i)*TAU/18.0
            var start := Vector3(0,8.0+float(i%4)*1.2,0)
            var bend := Vector3(cos(a+0.28)*4.0,14.0+float(i%3)*1.1,sin(a+0.28)*4.0)
            var tip := Vector3(cos(a)*9.0,20.0+float(i%4)*1.4,sin(a)*9.0)
            L._limb(tree,start,bend,0.75,bark)
            L._limb(tree,bend,tip,0.48,bark)
            for j in range(4):
                var direction := a+(float(j)-1.5)*0.48
                var mid := tip+Vector3(cos(direction+0.3)*1.8,1.8,sin(direction+0.3)*1.8)
                var end := tip+Vector3(cos(direction)*4.2,3.0+float(j%2)*2.1,sin(direction)*4.2)
                L._limb(tree,tip,mid,0.23,bark)
                L._limb(tree,mid,end,0.15,bark)
                # Individual broad leaves instead of opaque spherical crowns.
                for k in range(132):
                    var offset := Vector3(rng.randf_range(-2.2,2.2),rng.randf_range(-1.15,1.15),rng.randf_range(-2.2,2.2))
                    if (offset/Vector3(2.2,1.15,2.2)).length_squared()>1.0:
                        continue
                    var center := end+offset
                    var angle := rng.randf_range(0.0,TAU)
                    var axis := Vector3(cos(angle),rng.randf_range(-0.55,0.55),sin(angle)).normalized()
                    var cross_axis := axis.cross(Vector3.UP).normalized()
                    var leaf_length := rng.randf_range(0.18,0.53)
                    var leaf_width := leaf_length*rng.randf_range(0.38,0.60)
                    var tip_a := center+axis*leaf_length
                    var tip_b := center-axis*leaf_length*0.72
                    var edge_a := center+cross_axis*leaf_width
                    var edge_b := center-cross_axis*leaf_width
                    var raised := center+Vector3.UP*leaf_width*0.20
                    var green := Color("#29472c").lerp(Color("#87a85b"),rng.randf_range(0.15,0.90))
                    for tri in [[tip_a,edge_a,raised],[edge_a,tip_b,raised],[tip_b,edge_b,raised],[edge_b,tip_a,raised]]:
                        var normal: Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
                        for vertex in tri:
                            foliage.set_normal(normal)
                            foliage.set_color(green)
                            foliage.add_vertex(vertex)
        # Merge the many same-material limb primitives into one draw surface.
        var limbs := SurfaceTool.new()
        limbs.begin(Mesh.PRIMITIVE_TRIANGLES)
        var merged_count := 0
        for child in tree.get_children():
            var branch_mesh := child as MeshInstance3D
            if branch_mesh!=null and branch_mesh.mesh is CylinderMesh:
                limbs.append_from(branch_mesh.mesh,0,branch_mesh.transform)
                tree.remove_child(branch_mesh)
                branch_mesh.queue_free()
                merged_count += 1
        if merged_count>0:
            var branches := MeshInstance3D.new()
            branches.name = "BatchedBranches"
            branches.mesh = limbs.commit()
            branches.material_override = bark_material
            tree.add_child(branches)
        var canopy := MeshInstance3D.new()
        canopy.name = "BroadleafCanopy"
        canopy.mesh = foliage.commit()
        var leaf_mat := ShaderMaterial.new()
        leaf_mat.shader = preload("res://scripts/shaders/intro_worldtree.gdshader")
        canopy.material_override = leaf_mat
        tree.add_child(canopy)

static func _army(parent: Node3D, team: int, side: float, count: int, frontal: bool = false) -> void:
    var army := _group(parent,"Gods" if team==0 else "Giants")
    for i in range(count):
        var x := side*(3.0+float(i%3)*1.5)
        var z := (floorf(float(i)/3.0)-1.0)*2.2
        _actor(army,"Einheriar" if team==0 else "Lodowy gigant",team,Vector3(x,0,z),0.74 if team==0 else 0.9, PI if frontal else side*PI*0.5)
    var banner := _group(army,"Banner",Vector3(side*3.1,0,-2))
    F.cylinder(banner,Vector3(0,1.9,0),0.04,3.8,Color("#5a4637"))
    F.box(banner,Vector3(0.47,3.18,0),Vector3(0.95,0.9,0.05),Color("#374f72") if team==0 else Color("#813c30"))

static func build(stage: Node3D, page: int, shot: int) -> Node3D:
    if page == 4:
        var prison := L.build(stage,"res://assets/packs/default/landmarks/loki_prison/loki_prison.tscn")
        VFX.decorate(prison,page,shot)
        return prison
    var world := _group(stage,"Shot_" + code(page,shot))
    match page:
        0:
            # No foreground geometry: only the cosmic sky and layered GPU vortices.
            pass
        1:
            _floor(world,Color("#9db2be"))
            for i in range(8):
                _peak(world,Vector3(float(i-4)*3.5,0,-6),2.2,3.5+float(i%4),Color("#8ab6ca"),i*0.9)
            var ymir := _actor(world,"Ymir",1,Vector3.ZERO,1.55,PI,"Ymir")
            _ground_actor(ymir)
            _cow(world,Vector3(4,0,1.3))
        2:
            if shot == 0:
                _floor(world,Color("#66696b"))
                var giant := _actor(world,"Ymir",1,Vector3(-3.8,0,-4.8),3.0,PI,"ProneYmir")
                giant.rotation.z = -PI*0.5
                _ground_actor(giant)
                _actor(world,"Odin",0,Vector3(-2,0,1),1.0,PI)
                _actor(world,"Wili",0,Vector3(0,0,1),1.0,PI)
                _actor(world,"We",0,Vector3(2,0,1),1.0,PI)
            else:
                _landscape(world,shot>=2)
        3:
            _asgard(world,shot)
        5:
            _floor(world,Color("#56514a"),240.0 if shot==3 else 80.0)
            var rock := L._load_scene(L.ROCK)
            for i in range(16):
                L._terrain_prop(world,rock,Vector3(float(i%8-4)*5.2,0,-8.5-floorf(float(i)/8.0)*7.0),1.4,i*1.2,false)
            match shot:
                0:
                    _army(world,0,-1.0,12,true)
                    _actor(world,"Odin",0,Vector3(-2.2,0,-0.7),1.15,PI)
                    _actor(world,"Thor",0,Vector3(-4.3,0,-2.2),1.15,PI)
                1:
                    var ice_ground := F.box(world,Vector3(3,0.018,-2),Vector3(32,0.034,29),Color("#8fb5cc"))
                    ice_ground.name = "FrostGround"
                    var frost_mat := ShaderMaterial.new()
                    frost_mat.shader = preload("res://scripts/shaders/intro_frost.gdshader")
                    ice_ground.material_override = frost_mat
                    _actor(world,"Thrym",1,Vector3(6.6,0.035,-0.5),1.8,PI)
                    for i in range(6):
                        _actor(world,"Lodowy gigant",1,Vector3(float(i%3)*3.2-5.0,0.035,-2.5-floorf(float(i)/3.0)*3.5),1.05,PI)
                    for i in range(12):
                        _peak(world,Vector3(float(i%6-3)*4.0,0,-9.0-floorf(float(i)/6.0)*5.0),2.3,4.5+float(i%4),Color("#7faecc"),i*0.8)
                2:
                    _actor(world,"Surtur",1,Vector3(-6.3,0,-1),1.8,PI)
                    for i in range(6):
                        _actor(world,"Plomienny gigant",1,Vector3(float(i%3)*3.3-0.8,0,-2.5-floorf(float(i)/3.0)*3.5),1.0,PI,"FlameGiant%d"%i)
                    for i in range(9):
                        _glow(world,Vector3(10.0+sin(float(i)*0.85)*2.0,0.06,float(i)*2.0-9),Vector3(2.8,0.13,1.6),Color("#f4792d"))
                    for i in range(8):
                        _peak(world,Vector3(float(i-4)*4,0,-13),2.5,3.5+float(i%3)*1.6,Color("#392d30"),i*0.55)
                3:
                    _army(world,0,-1.0,12)
                    _army(world,1,1.0,12)
                    (world.get_node("Gods") as Node3D).scale = Vector3(1.0,1.0,1.4)
                    (world.get_node("Giants") as Node3D).scale = Vector3(1.0,1.0,1.4)
                    var tree_scene := L._load_scene(L.TREE)
                    for i in range(16):
                        L._terrain_prop(world,tree_scene,Vector3(float(i%8-4)*9.0,0,-22.0-floorf(float(i)/8.0)*12.0),1.4,i*2.39,true)
                    for i in range(35):
                        _peak(world,Vector3(float(i-17)*9.0,0,-52.0-float(i%3)*8.0),10.0,12.0+float(i%5)*3.0,Color("#5c6269"),i*0.8)
                    _actor(world,"Odin",0,Vector3(-2.2,0,0),1.10,-PI*0.5,"OdinLeader")
                    _actor(world,"Surtur",1,Vector3(3.2,0,0),1.25,PI*0.5,"SurturLeader")
    VFX.decorate(world,page,shot)
    return world

static func sample(world: Node3D, page: int, shot: int, elapsed: float) -> void:
    var t := fraction(page,shot,elapsed)
    VFX.sample(world,page,shot,t)
    if page == 0:
        pass
    elif page == 1:
        var ymir := world.get_node("Ymir") as Node3D
        # Feet stay grounded; the reveal is produced by camera and mist.
        if shot==0 or shot==1:
            ymir.rotation.y = PI
        if shot==2:
            ymir.rotation.y = PI + lerpf(-0.13,0.13,t)
    elif page == 2 and shot == 1:
        (world.get_node("Peaks") as Node3D).scale.y = lerpf(0.12,1.0,t)
    elif page == 2 and (shot==2 or shot==3):
        var river := world.get_node("River") as Node3D
        var first_tile := river.get_child(0) as MeshInstance3D
        (first_tile.material_override as ShaderMaterial).set_shader_parameter("phase",elapsed)
        var progress := lerpf(0.0,0.60,t) if shot==2 else lerpf(0.60,1.0,t)
        for i in range(river.get_child_count()):
            (river.get_child(i) as Node3D).visible = float(i)/float(river.get_child_count())<=progress
    elif page == 4:
        L.sample(world,shot,t)
    elif page == 5 and shot == 3:
        (world.get_node("Gods") as Node3D).position.x = t*1.4
        (world.get_node("Giants") as Node3D).position.x = -t*1.4
        (world.get_node("OdinLeader") as Node3D).position.x = lerpf(-2.2,-0.75,t)
        (world.get_node("SurturLeader") as Node3D).position.x = lerpf(3.2,0.75,t)
