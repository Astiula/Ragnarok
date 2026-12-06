extends Node3D
## Procedural low-poly character prototypes; no external assets.
static var surface_cache: Dictionary = {}
static func material(color: Color, metal: float = 0.0) -> StandardMaterial3D:
    var key := color.to_html() + str(metal)
    if surface_cache.has(key):
        return surface_cache[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metal
    m.roughness = 0.34 if metal > 0.5 else 0.82
    var noise := FastNoiseLite.new()
    noise.seed = 73
    noise.frequency = 0.12 if metal > 0.5 else 0.065
    var detail := NoiseTexture2D.new()
    detail.width = 512
    detail.height = 512
    detail.noise = noise
    detail.seamless = true
    detail.as_normal_map = true
    detail.bump_strength = 0.8 if metal > 0.5 else 2.0
    m.normal_enabled = true
    m.normal_texture = detail
    m.normal_scale = 0.35 if metal > 0.5 else 0.6
    var rough := NoiseTexture2D.new()
    rough.width = 256
    rough.height = 256
    rough.noise = noise
    rough.seamless = true
    m.roughness_texture = rough
    m.uv1_scale = Vector3(3,3,3)
    surface_cache[key] = m
    return m

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, metal: float = 0.0) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = material(color, metal)
    parent.add_child(n)
    n.position = pos
    return n

static func sphere(parent: Node3D, pos: Vector3, scale_value: Vector3, color: Color) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radial_segments = 48
    mesh.rings = 24
    var n := part(parent, mesh, pos, color)
    n.scale = scale_value
    return n

static func box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color, metal: float = 0.0) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    return part(parent, mesh, pos, color, metal)

static func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.radial_segments = 48
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    return part(parent, mesh, pos, color)

static func make_character(label: String, team: int) -> Node3D:
    var aliases := {"Dvalin":"Dwalin","Yggdrasil":"Yggdrasill","Valkyries":"Walkirie","Einheriar":"Wojownicy","Fire Giants":"Plomienny gigant","Frost Giants":"Lodowy gigant","Thyrm":"Thrym","Forsetti":"Forseti"}
    label = str(aliases.get(label,label))
    var asset_label := "Einheriar" if label == "Wojownicy" else label
    var custom: PackedScene = preload("res://scripts/asset_registry.gd").model("default", asset_label.to_lower().replace("/", "_").replace(" ", "_"))
    if custom != null:
        var instance := custom.instantiate()
        if instance is Node3D:
            return instance as Node3D
        instance.free()
    var root := Node3D.new()
    root.name = "Character"
    var blue := Color("#315e89")
    var gold := Color("#a97a32")
    var faction := blue if team == 0 else gold
    if team == 2:
        faction = Color("#59446b")
    var steel := Color("#8d9ba4")
    var skin := Color("#c59b7b")
    var odin_helmet: PackedScene
    const HELMET_PATH := "res://assets/packs/default/equipment/helmet/odin_helmet.scn"
    if label == "Odin" and ResourceLoader.exists(HELMET_PATH, "PackedScene"):
        odin_helmet = load(HELMET_PATH) as PackedScene
    var leather := Color("#48352b")
    cylinder(root, Vector3(0, 0.08, 0), 0.75, 0.16, faction)
    if label in ["Fenris", "Garm", "Freke/Gere"]:
        var fur := Color("#4c5059") if label != "Garm" else Color("#382b29")
        sphere(root, Vector3(0, 0.85, 0), Vector3(0.8, 0.8, 1.65), fur)
        sphere(root, Vector3(0, 1.2, -0.75), Vector3(0.65, 0.7, 0.65), fur)
        box(root, Vector3(0, 1.1, -1.12), Vector3(0.35, 0.28, 0.5), fur)
        for x in [-0.28, 0.28]:
            for z in [-0.55, 0.55]:
                cylinder(root, Vector3(x, 0.45, z), 0.11, 0.65, fur)
            var ear := CylinderMesh.new()
            ear.top_radius = 0.0
            ear.bottom_radius = 0.13
            ear.height = 0.35
            part(root, ear, Vector3(x * 0.65, 1.62, -0.72), fur)
        return finish_model(root)
    if label == "Yggdrasill":
        cylinder(root, Vector3(0, 1.1, 0), 0.22, 2.0, leather)
        for i in range(7):
            var a := float(i) * TAU / 7.0
            sphere(root, Vector3(cos(a)*0.55, 2.1 + 0.2*sin(a*3), sin(a)*0.55), Vector3(0.95, 1.1, 0.95), Color("#47723c"))
        return finish_model(root)
    if label.to_lower() in ["jormangandr","jormungandr"]:
        for i in range(24):
            var angle := float(i)*0.32
            sphere(root,Vector3(cos(angle)*0.85,0.3+float(i)*0.035,sin(angle)*0.85),Vector3(0.55,0.48,0.55),Color("#354c36"))
        var head := sphere(root,Vector3(0.4,1.45,0.75),Vector3(0.65,0.5,0.8),Color("#536846"))
        for x in [-0.18,0.18]:
            sphere(head,Vector3(x,0.15,-0.35),Vector3(0.12,0.12,0.12),Color("#e9ad32"))
        return finish_model(root)
    var body := Node3D.new()
    body.name = "Body"
    root.add_child(body)
    for x in [-0.21, 0.21]:
        cylinder(body, Vector3(x, 0.57, 0), 0.15, 0.82, leather)
        box(body, Vector3(x, 0.23, -0.12), Vector3(0.32, 0.24, 0.52), leather)
    var has_tunic := attach_wool_tunic(body)
    var has_armor := label == "Odin" and attach_torso_armor(body)
    if has_armor and has_tunic:
        # Keep the tunic sleeves and hem while tucking its torso inside the shell.
        (body.get_node("WoolTunic") as Node3D).scale.z = 0.80
    if not has_tunic and not has_armor:
        sphere(body, Vector3(0, 1.25, 0), Vector3(0.9, 1.05, 0.55), faction)
    box(body, Vector3(0, 0.94 if has_armor else 0.97, 0), Vector3(0.77, 0.15, 0.56), leather)
    sphere(body, Vector3(0, 1.99, 0), Vector3(0.47, 0.57, 0.46), skin)
    if odin_helmet == null:
        sphere(body, Vector3(0, 2.15, 0.03), Vector3(0.54, 0.35, 0.53), steel)
    if label in ["Odin", "Thor", "Dwalin"]:
        sphere(body, Vector3(0, 1.78, -0.18), Vector3(0.37, 0.45, 0.25), Color("#a86a3c") if label == "Thor" else Color("#a9a5a0"))
    for x in [-0.52, 0.52]:
        if not has_armor:
            sphere(body, Vector3(x, 1.53, 0), Vector3(0.42, 0.4, 0.45), steel)
        if not has_tunic:
            cylinder(body, Vector3(x, 1.19, 0), 0.13, 0.55, faction)
        sphere(body, Vector3(x, 0.94, 0), Vector3(0.24, 0.24, 0.24), skin)
    var hair := Color("#a65b30") if label == "Thor" else Color("#504039")
    if label == "Odin":
        hair = Color("#b9b6ae")
    for x in [-0.105,0.105]:
        sphere(body,Vector3(x,2.025,-0.215),Vector3(0.095,0.045,0.035),Color("#dedbd2"))
        sphere(body,Vector3(x,2.025,-0.235),Vector3(0.035,0.035,0.018),Color("#37444a"))
        box(body,Vector3(x,2.075,-0.22),Vector3(0.13,0.025,0.035),hair)
        sphere(body,Vector3(x*2.15,1.99,0),Vector3(0.09,0.17,0.11),skin)
    sphere(body,Vector3(0,1.98,-0.245),Vector3(0.09,0.13,0.11),skin)
    box(body,Vector3(0,1.91,-0.225),Vector3(0.12,0.022,0.025),Color("#754c42"))
    if odin_helmet == null:
        for i in range(12):
            var a := float(i)*TAU/12.0
            sphere(body,Vector3(cos(a)*0.245,2.12,sin(a)*0.245),Vector3(0.075,0.075,0.075),gold)
    for x in [-0.52,0.52]:
        for i in range(3):
            cylinder(body,Vector3(x,1.03+float(i)*0.09,0),0.145,0.055,steel)
    box(body,Vector3(0,0.94 if has_armor else 0.97,-0.30),Vector3(0.18,0.14,0.065),gold,0.8)
    var weapon := Node3D.new()
    weapon.name = "Weapon"
    body.add_child(weapon)
    weapon.position = Vector3(0.52, 0.95, 0)
    if label == "Thor":
        for path in [
            "res://assets/packs/default/weapons/mjolnir/mjolnir.glb",
            "res://assets/packs/default/weapons/mjolnir/mjolnir_v5.glb",
        ]:
            if not ResourceLoader.exists(path, "PackedScene"):
                continue
            var hammer := ResourceLoader.load(path, "PackedScene") as PackedScene
            if hammer == null:
                continue
            var model := hammer.instantiate()
            if model is Node3D:
                weapon.add_child(model)
                if path.ends_with("/mjolnir.glb"):
                    # Keep the grip in Thor's hand and clear the armored forearm.
                    weapon.position.z = -0.035
                    weapon.rotation_degrees = Vector3(-150, 0, -48)
                    for collider in model.find_children("*", "StaticBody3D", true, false):
                        collider.collision_layer = 0
                        collider.collision_mask = 0
                    attach_mjolnir_distant(model)
                break
            if model != null:
                model.free()
        if weapon.get_child_count() == 0:
            fallback_hammer(weapon, leather, steel)
    elif label == "Odin":
        const GUNGNIR_PATH := "res://assets/packs/default/weapons/gungnir/gungnir.glb"
        var gungnir: PackedScene
        if ResourceLoader.exists(GUNGNIR_PATH, "PackedScene"):
            gungnir = ResourceLoader.load(GUNGNIR_PATH, "PackedScene") as PackedScene
        var model: Node
        if gungnir != null:
            model = gungnir.instantiate()
        if model is Node3D:
            weapon.add_child(model)
            # Angle the haft so its butt clears the ground while the grip stays in hand.
            weapon.rotation.x = deg_to_rad(-30.0)
            for collider in model.find_children("*", "StaticBody3D", true, false):
                # Held weapons use the character's existing selection and combat logic.
                collider.collision_layer = 0
                collider.collision_mask = 0
        else:
            if model != null:
                model.free()
            fallback_spear(weapon, leather, steel)
    elif label == "Heimdall":
        fallback_spear(weapon, leather, steel)
    elif label == "Surtur":
        cylinder(weapon, Vector3(0, 0.45, 0), 0.045, 1.15, leather)
        var blade := box(weapon,Vector3(0,1.2,0),Vector3(0.22,1.25,0.1),Color("#ff7422"),0.4)
        blade.material_override.emission_enabled = true
        blade.material_override.emission = Color("#ff4510")
    else:
        cylinder(weapon, Vector3(0, 0.45, 0), 0.045, 1.15, leather)
        box(weapon, Vector3(0, 1.02, 0), Vector3(0.13, 0.8, 0.055), steel, 0.8)
    attach_shield(body, faction, steel, gold)
    for x in [-0.21,0.21]:
        for i in range(4):
            box(body,Vector3(x,0.38+float(i)*0.12,-0.135),Vector3(0.24,0.075,0.045),steel,0.65)
    if not has_armor:
        for i in range(5):
            for j in range(4):
                box(body,Vector3(-0.25+float(j)*0.16,1.08+float(i)*0.09,-0.25),Vector3(0.13,0.075,0.045),steel,0.7)
    if label in ["Odin","Loki","Hela","Heimdall"]:
        var cape := box(body,Vector3(0,1.13,0.31),Vector3(0.78,1.15,0.08),Color("#26232f") if label in ["Loki","Hela"] else faction)
        if has_armor:
            cape.position.z = 0.41
        cape.rotation.x = -0.12
        attach_cloak_brooch(cape, gold)
    if label in ["Walkirie","Sif","Hela"]:
        for side in [-1,1]:
            sphere(body,Vector3(float(side)*0.20,1.88,0.12),Vector3(0.18,0.65,0.22),hair)
    if label == "Uller":
        for i in range(12):
            var angle := -PI/2+float(i)*PI/11
            sphere(weapon,Vector3(cos(angle)*0.28,sin(angle)*0.65+0.6,0),Vector3(0.08,0.15,0.08),leather)
    if label in ["Loki","Hela"]:
        for side in [-1,1]:
            var horn := CylinderMesh.new()
            horn.top_radius = 0.0
            horn.bottom_radius = 0.08
            horn.height = 0.42
            var h := part(body,horn,Vector3(float(side)*0.19,2.38,0),gold,0.6)
            h.rotation.z = float(side)*-0.35
    if label == "Odin":
        box(body,Vector3(-0.10,2.01,-0.225),Vector3(0.16,0.075,0.035),Color("#17171a"))
    if label in ["Surtur","Thrym","Thyrm","Ymir"]:
        body.scale = Vector3(1.45,1.65,1.45)
    if label.contains("gigant"):
        var tint := Color("#a9d8e8") if label == "Lodowy gigant" else Color("#a84a26")
        for side in [-1,1]:
            sphere(body,Vector3(float(side)*0.52,1.53,0),Vector3(0.46,0.43,0.48),tint)
        body.scale = Vector3(1.35, 1.45, 1.35)
    if label == "Dwalin":
        body.scale = Vector3(1.1, 0.75, 1.1)
    finish_model(root)
    if odin_helmet != null:
        body.get_node("HeadSocket").add_child(odin_helmet.instantiate())
    return root

static func attach_torso_armor(body: Node3D) -> bool:
    const ARMOR_PATH := "res://assets/packs/default/equipment/armor/torso_armor.tscn"
    if not ResourceLoader.exists(ARMOR_PATH, "PackedScene"):
        return false
    var scene := ResourceLoader.load(ARMOR_PATH, "PackedScene") as PackedScene
    if scene == null:
        return false
    var instance := scene.instantiate()
    if not instance is Node3D:
        instance.free()
        return false
    var armor := instance as Node3D
    armor.position.y = 1.025
    # Fit the metric shell over the fallback Odin's stylized tunic.
    armor.scale = Vector3(1.95, 1.30, 1.93)
    body.add_child(armor)
    return true

static func attach_wool_tunic(body: Node3D) -> bool:
    const TUNIC_PATH := "res://assets/packs/default/equipment/clothing/wool_tunic.tscn"
    if not ResourceLoader.exists(TUNIC_PATH, "PackedScene"):
        return false
    var scene := load(TUNIC_PATH) as PackedScene
    if scene == null:
        return false
    var tunic := scene.instantiate()
    tunic.name = "WoolTunic"
    body.add_child(tunic)
    return true

static func attach_cloak_brooch(cape: Node3D, bronze: Color) -> void:
    const BROOCH_PATH := "res://assets/packs/default/equipment/accessories/cloak_brooch.tscn"
    var mount := Node3D.new()
    mount.name = "BroochMount"
    cape.add_child(mount)
    mount.position = Vector3(0.30, 0.48, 0.040)
    mount.rotation.x = PI / 2.0
    if ResourceLoader.exists(BROOCH_PATH, "PackedScene"):
        var scene := ResourceLoader.load(BROOCH_PATH, "PackedScene") as PackedScene
        if scene != null:
            var brooch := scene.instantiate()
            if brooch is Node3D:
                mount.add_child(brooch)
                return
            brooch.free()
    var fallback := cylinder(mount, Vector3(0, 0.004, 0), 0.033, 0.008, bronze)
    fallback.name = "FallbackBrooch"

static func attach_mjolnir_distant(model: Node3D) -> void:
    const DISTANT_PATH := "res://assets/packs/default/weapons/mjolnir/mjolnir_distant.glb"
    const DISTANT_RANGE := 16.0
    var close_mesh := model.find_child("Mjolnir", true, false) as MeshInstance3D
    if close_mesh == null or not ResourceLoader.exists(DISTANT_PATH, "PackedScene"):
        return
    var scene := load(DISTANT_PATH) as PackedScene
    if scene == null:
        return
    var instance := scene.instantiate()
    var distant := instance.find_child("Mjolnir", true, false) as MeshInstance3D
    if distant == null or distant.mesh.get_surface_count() != close_mesh.mesh.get_surface_count():
        instance.free()
        return
    for index in distant.mesh.get_surface_count():
        var distant_material := distant.mesh.surface_get_material(index)
        var close_material := close_mesh.mesh.surface_get_material(index)
        if distant_material == null or close_material == null or distant_material.resource_name != close_material.resource_name:
            instance.free()
            return
        distant.set_surface_override_material(index, close_material)
    close_mesh.visibility_range_end = DISTANT_RANGE
    distant.visibility_range_begin = DISTANT_RANGE
    instance.name = "DistantLOD"
    model.add_child(instance)

static func attach_shield(body: Node3D, faction: Color, steel: Color, gold: Color) -> void:
    const SHIELD_PATH := "res://assets/packs/default/weapons/shield/shield.glb"
    const SHIELD_POSITION := Vector3(-0.53, 1.1, -0.26)
    if ResourceLoader.exists(SHIELD_PATH, "PackedScene"):
        var scene := ResourceLoader.load(SHIELD_PATH, "PackedScene") as PackedScene
        if scene != null:
            var model := scene.instantiate()
            if model is Node3D:
                model.name = "RoundShield"
                body.add_child(model)
                model.position = SHIELD_POSITION
                for collider in model.find_children("*", "StaticBody3D", true, false):
                    # Combat and selection already use the character's own collision.
                    collider.collision_layer = 0
                    collider.collision_mask = 0
                return
            model.free()
    var shield := cylinder(body, SHIELD_POSITION, 0.37, 0.09, faction)
    shield.name = "FallbackShield"
    shield.rotation.x = PI / 2.0
    sphere(body,Vector3(-0.53,1.1,-0.34),Vector3(0.23,0.23,0.14),steel)
    for i in range(16):
        var a := float(i)*TAU/16.0
        sphere(body,Vector3(-0.53+cos(a)*0.33,1.1+sin(a)*0.33,-0.32),Vector3(0.055,0.055,0.055),gold)

static func fallback_spear(weapon: Node3D, leather: Color, steel: Color) -> void:
    cylinder(weapon, Vector3(0, 0.75, 0), 0.035, 1.9, leather)
    var tip := CylinderMesh.new()
    tip.top_radius = 0.0
    tip.bottom_radius = 0.11
    tip.height = 0.4
    part(weapon, tip, Vector3(0, 1.85, 0), steel, 0.8)

static func finish_model(root: Node3D) -> Node3D:
    var collision := Area3D.new()
    collision.name = "SelectionArea"
    root.add_child(collision)
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.7
    capsule.height = 2.5
    shape.shape = capsule
    collision.add_child(shape)
    shape.position.y = 1.25
    var body := root.get_node_or_null("Body") as Node3D
    if body == null:
        return root
    var player := AnimationPlayer.new()
    root.add_child(player)
    var library := AnimationLibrary.new()
    for clip in ["idle","walk","attack","hit","death"]:
        var anim := Animation.new()
        anim.length = 1.0
        if clip in ["idle","walk"]:
            anim.loop_mode = Animation.LOOP_LINEAR
        var track := anim.add_track(Animation.TYPE_VALUE)
        anim.track_set_path(track,NodePath("Body:rotation"))
        var amplitude := 0.035 if clip == "idle" else 0.12
        if clip == "attack":
            amplitude = 0.55
        if clip == "hit":
            amplitude = -0.3
        anim.track_insert_key(track,0.0,Vector3.ZERO)
        anim.track_insert_key(track,0.5,Vector3(amplitude,0,0))
        anim.track_insert_key(track,1.0,Vector3(0,0,PI/2) if clip == "death" else Vector3.ZERO)
        var weapon := body.get_node_or_null("Weapon") as Node3D
        if weapon != null and clip == "attack":
            var wt := anim.add_track(Animation.TYPE_VALUE)
            anim.track_set_path(wt,NodePath("Body/Weapon:rotation"))
            anim.track_insert_key(wt,0.0,Vector3.ZERO)
            anim.track_insert_key(wt,0.3,Vector3(-1.1,0,0))
            anim.track_insert_key(wt,0.65,Vector3(1.0,0,0))
            anim.track_insert_key(wt,1.0,Vector3.ZERO)
        library.add_animation(clip,anim)
    player.add_animation_library("",library)
    for socket_name in ["HeadSocket","LeftHandSocket","RightHandSocket","BackSocket"]:
        var socket := Marker3D.new()
        socket.name = socket_name
        body.add_child(socket)
        match socket_name:
            "HeadSocket": socket.position = Vector3(0,2.1,0)
            "LeftHandSocket": socket.position = Vector3(-0.52,0.94,0)
            "RightHandSocket": socket.position = Vector3(0.52,0.94,0)
            "BackSocket": socket.position = Vector3(0,1.4,0.35)
    return root

static func fallback_hammer(weapon: Node3D, leather: Color, steel: Color) -> void:
    cylinder(weapon, Vector3(0, 0.45, 0), 0.045, 1.15, leather)
    box(weapon, Vector3(0, 1.03, 0), Vector3(0.55, 0.32, 0.35), steel, 0.8)
