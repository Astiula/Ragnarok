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
    ["Otchłań", "Niflheim", "Muspellheim", "Zderzenie żywiołów"],
    ["Zarys olbrzyma", "Ymir powstaje", "Twarz Ymira", "Ymir i Audhumla"],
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
    [[Vector3(0,5,16),Vector3(0,4,12),Vector3(0,-2,-2),68.0],
     [Vector3(-3.2,1.8,9),Vector3(-5.4,1.6,4),Vector3(-8,2,-3),58.0],
     [Vector3(3.0,2.0,9),Vector3(5.2,2.2,4.0),Vector3(8,2,-3),62.0],
     [Vector3(0,3.8,10),Vector3(0,3,7),Vector3(0,1.6,-1),64.0]],
    [[Vector3(0,2.4,13),Vector3(0,2.0,9),Vector3(0,3,0),58.0],
     [Vector3(3.0,1.3,9),Vector3(2.0,1.6,6),Vector3(0,4,0),58.0],
     [Vector3(0.55,5.15,3.4),Vector3(0.3,5.3,2.8),Vector3(0,5.45,0),36.0],
     [Vector3(9,4,14),Vector3(10,4.4,16),Vector3(2,2.8,0),63.0]],
    [[Vector3(0,2.1,10),Vector3(0,2.4,8.5),Vector3(0,1.8,-2.5),62.0],
     [Vector3(0,1.6,17),Vector3(0,2.4,15),Vector3(0,3.8,-7),70.0],
     [Vector3(-8,1.6,17),Vector3(1,1.9,12),Vector3(0,1.0,-8),70.0],
     [Vector3(2,1.8,20),Vector3(2,2.8,27),Vector3(0,1.5,-11),72.0]],
    [[Vector3(32,16,42),Vector3(26,12,34),Vector3(0,5,-12),70.0],
     [Vector3(0,2.5,32),Vector3(0,2.3,5),Vector3(0,3,-7),65.0],
     [Vector3(-2,1.9,6),Vector3(1.5,2.1,1.5),Vector3(0,2.7,-8),61.0],
     [Vector3(0,2,-15),Vector3(0,8,-11.8),Vector3(0,15,-27),76.0]],
    [],
    [[Vector3(-8,2.0,13),Vector3(-4,1.7,10),Vector3(-4,1.5,-1),60.0],
     [Vector3(5,1.8,14),Vector3(3,2,10),Vector3(3,3,0),62.0],
     [Vector3(1.0,2.0,13),Vector3(0.5,2.2,9),Vector3(0,2.5,-1),58.0],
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
        var distance := lerpf(15.0,40.0,t)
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
    return model

static func _ground_actor(model: Node3D) -> void:
    # Compute actual lowest visible geometry in parent coordinates, not model origin.
    var lowest := INF
    for child in model.find_children("*","MeshInstance3D",true,false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null or not mesh.is_visible_in_tree():
            continue
        var bounds := mesh.get_aabb()
        for i in range(8):
            var corner := bounds.get_endpoint(i)
            var p := model.get_parent_node_3d().to_local(mesh.to_global(corner))
            lowest = minf(lowest,p.y)
    if is_finite(lowest):
        model.position.y -= lowest

static func _floor(parent: Node3D, color: Color, size: float = 36.0) -> void:
    F.box(parent,Vector3(0,-0.25,0),Vector3(size,0.5,size),color)

static func _peak(parent: Node3D, pos: Vector3, width: float, height: float, tint: Color, turn: float = 0.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.radial_segments = 5
    mesh.rings = 1
    mesh.top_radius = width * 0.09
    mesh.bottom_radius = width
    mesh.height = height
    var peak := F.part(parent,mesh,pos + Vector3(0,height * 0.5,0),tint)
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
    _floor(parent,Color("#516344") if living else Color("#605d59"),48.0)
    var peaks := _group(parent,"Peaks")
    for i in range(13):
        var x := float(i-6)*2.8
        var height := 2.6 + float((i*5)%7)*0.45 + float(i%4)*1.3
        _peak(peaks,Vector3(x,0,-7.0-float(i%3)*1.4),2.6,height,Color("#727b79"),i*0.51)
        if i%3==0:
            _peak(peaks,Vector3(x,0,-12),2.1,height+2.0,Color("#9ba7ac"),i*0.31)
    if living:
        var river := _group(parent,"River")
        for i in range(12):
            var z := float(i)*1.9-10.0
            var tile := F.box(river,Vector3(sin(z*0.27)*3,0.035,z),Vector3(3.6,0.045,2.15),Color("#558da8"))
            tile.rotation.y = cos(z*0.27)*0.35
        var tree := L._load_scene(L.TREE)
        for i in range(14):
            var side := -1.0 if i%2==0 else 1.0
            L._terrain_prop(parent,tree,Vector3(side*(4.5+float(i%4)*1.8),0,-7+float(i)*1.2),0.68+float(i%3)*0.17,i*2.39,true)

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

static func _asgard(parent: Node3D, shot: int) -> void:
    _floor(parent,Color("#777973"),64.0)
    F.box(parent,Vector3(0,0.25,-12),Vector3(40,0.5,34),Color("#918c79"))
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
    if shot == 2:
        for i in range(4):
            _actor(parent,"Einheriar",0,Vector3(-3.1 if i%2==0 else 3.1,0.2,-2.0-float(i)*1.5),0.75,PI)
    if shot == 3:
        var tree := _group(parent,"WorldTree",Vector3(0,0,-27))
        F.cylinder(tree,Vector3(0,10.5,0),1.65,21.0,Color("#554936"))
        for i in range(14):
            var a := float(i)*TAU/14.0
            var start := Vector3(0,9.0+float(i%4)*2.1,0)
            var tip := Vector3(cos(a)*8.5,20.0+float(i%3)*2.1,sin(a)*8.5)
            L._limb(tree,start,tip,0.54,Color("#554936"))
            for j in range(4):
                var direction := a+(float(j)-1.5)*0.42
                var end := tip+Vector3(cos(direction)*3.2,2.4+float(j%2)*1.4,sin(direction)*3.2)
                L._limb(tree,tip,end,0.18,Color("#554936"))
                F.sphere(tree,end,Vector3(4.5,2.8,4.5),Color("#4e704c"))

static func _army(parent: Node3D, team: int, side: float, count: int, frontal: bool = false) -> void:
    var army := _group(parent,"Gods" if team==0 else "Giants")
    for i in range(count):
        var x := side*(3.0+float(i%3)*1.5)
        var z := (floorf(float(i)/3.0)-1.0)*2.2
        _actor(army,"Einheriar" if team==0 else "Lodowy gigant",team,Vector3(x,0,z),0.74 if team==0 else 0.9, PI if frontal else -side*PI*0.5)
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
            if shot == 0:
                for i in range(18):
                    var a := float(i)*TAU/18.0
                    _peak(world,Vector3(cos(a)*10,-5,sin(a)*10),2.7,2.2+float(i%5)*1.1,Color("#29343d"),a)
                _steam(world,14,6)
            elif shot == 1:
                _element(world,true,Vector3(-8,0,-2))
            elif shot == 2:
                _element(world,false,Vector3(8,0,-2))
            else:
                _element(world,true,Vector3(-6,0,-2))
                _element(world,false,Vector3(6,0,-2))
                _steam(world,16,3.5)
        1:
            _floor(world,Color("#9db2be"))
            for i in range(8):
                _peak(world,Vector3(float(i-4)*3.5,0,-6),2.2,3.5+float(i%4),Color("#8ab6ca"),i*0.9)
            var ymir := _actor(world,"Ymir",1,Vector3.ZERO,1.55,PI,"Ymir")
            _ground_actor(ymir)
            if shot < 2:
                _steam(world,12,4)
            if shot == 3:
                _cow(world,Vector3(4,0,1.3))
        2:
            if shot == 0:
                _floor(world,Color("#66696b"))
                var giant := _actor(world,"Ymir",1,Vector3(-3.8,1.1,-3.8),2.2,PI,"ProneYmir")
                giant.rotation.z = -PI*0.5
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
                    F.box(world,Vector3(3,0.018,-2),Vector3(32,0.034,29),Color("#8fb5cc"))
                    _actor(world,"Thrym",1,Vector3(3,0,-1),1.8,PI)
                    for i in range(6):
                        _actor(world,"Lodowy gigant",1,Vector3(float(i%3)*3.0-1.0,0,-4.5-floorf(float(i)/3.0)*3.2),1.05,PI)
                    for i in range(12):
                        _peak(world,Vector3(float(i%6-3)*4.0,0,-9.0-floorf(float(i)/6.0)*5.0),2.3,4.5+float(i%4),Color("#7faecc"),i*0.8)
                2:
                    _actor(world,"Surtur",1,Vector3(0,0,-1),1.8,PI)
                    for i in range(6):
                        _actor(world,"Plomienny gigant",1,Vector3(float(i%3-1)*3.5,0,-4.5-floorf(float(i)/3.0)*3.2),1.0,PI,"FlameGiant%d"%i)
                    for i in range(9):
                        _glow(world,Vector3(sin(float(i)*0.85)*6,0.06,float(i)*2.0-9),Vector3(2.8,0.13,1.6),Color("#f4792d"))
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
                    for i in range(12):
                        _peak(world,Vector3(float(i-6)*11.0,0,-50.0-float(i%3)*8.0),9.0,12.0+float(i%5)*3.0,Color("#5c6269"),i*0.8)
                    _actor(world,"Odin",0,Vector3(-2.2,0,0),1.10,PI*0.5,"OdinLeader")
                    _actor(world,"Surtur",1,Vector3(3.2,0,0),1.25,-PI*0.5,"SurturLeader")
    VFX.decorate(world,page,shot)
    return world

static func sample(world: Node3D, page: int, shot: int, elapsed: float) -> void:
    var t := fraction(page,shot,elapsed)
    if page == 0 and (shot==1 or shot==2):
        var element := world.get_node("Ice" if shot==1 else "Fire") as Node3D
        element.scale = Vector3.ONE*lerpf(0.72,1.0,t)
    elif page == 0 and shot == 3:
        (world.get_node("Ice") as Node3D).position.x = lerpf(-6,-2.1,t)
        (world.get_node("Fire") as Node3D).position.x = lerpf(6,2.1,t)
        (world.get_node("Steam") as Node3D).scale = Vector3.ONE*lerpf(0.3,2.8,t)
    elif page == 1:
        var ymir := world.get_node("Ymir") as Node3D
        # Feet stay grounded; the reveal is produced by camera and mist.
        if shot==0 or shot==1:
            ymir.rotation.y = PI
        if shot==2:
            ymir.rotation.y = PI + lerpf(-0.13,0.13,t)
    elif page == 2 and shot == 1:
        (world.get_node("Peaks") as Node3D).scale.y = lerpf(0.12,1.0,t)
    elif page == 2 and shot == 2:
        (world.get_node("River") as Node3D).scale.z = lerpf(0.15,1.0,t)
    elif page == 4:
        L.sample(world,shot,t)
    elif page == 5 and shot == 3:
        (world.get_node("Gods") as Node3D).position.x = t*1.4
        (world.get_node("Giants") as Node3D).position.x = -t*1.4
        (world.get_node("OdinLeader") as Node3D).position.x = lerpf(-2.2,-0.75,t)
        (world.get_node("SurturLeader") as Node3D).position.x = lerpf(3.2,0.75,t)
