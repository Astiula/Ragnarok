extends RefCounted
const F = preload("res://scripts/character_factory.gd")
const FACES = [Vector3.UP,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.DOWN]

static func die() -> Node3D:
    var root := Node3D.new()
    F.box(root,Vector3.ZERO,Vector3.ONE*0.65,Color("#e4d7b6"))
    for i in range(6):
        var normal: Vector3 = FACES[i]
        var face := Node3D.new()
        root.add_child(face)
        face.position = normal*0.326
        face.basis = Basis.looking_at(normal,Vector3.FORWARD if absf(normal.y)>0.9 else Vector3.UP)
        var dots: Array[Vector2] = []
        if (i+1)%2 == 1:
            dots.append(Vector2.ZERO)
        if i>=1:
            dots.append(Vector2(-1,-1))
            dots.append(Vector2(1,1))
        if i>=3:
            dots.append(Vector2(-1,1))
            dots.append(Vector2(1,-1))
        if i==5:
            dots.append(Vector2(-1,0))
            dots.append(Vector2(1,0))
        for dot in dots:
            F.sphere(face,Vector3(dot.x*0.16,dot.y*0.16,-0.005),Vector3(0.085,0.085,0.018),Color("#30271e"))
    return root

static func counter(label: String, strength: int, team: int) -> Node3D:
    var root := Node3D.new()
    var color := Color("#315e89") if team==0 else Color("#a97a32")
    F.box(root,Vector3(0,0.06,0),Vector3(1.25,0.12,1.25),color)
    F.box(root,Vector3(0,0.13,0),Vector3(1.12,0.025,1.12),color.lightened(0.2))
    var text := Label3D.new()
    root.add_child(text)
    text.text = label+"\n"+(str(strength) if strength>=0 else "—")
    text.font_size = 48
    text.pixel_size = 0.006
    text.rotation.x = -PI/2
    text.position.y = 0.15
    return root

static func terrain(parent: Node3D, kind: String) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 1982
    var color := Color("#655d4d")
    match kind:
        "las": color = Color("#354c30")
        "lodowiec": color = Color("#b4dce8")
        "rzeka": color = Color("#456e86")
        "wzgorza": color = Color("#82745a")
        "most": color = Color("#987248")
    var floor_body := StaticBody3D.new()
    parent.add_child(floor_body)
    F.box(floor_body,Vector3(0,-0.2,0),Vector3(18,0.4,14),color)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(18,0.4,14)
    collision.shape = shape
    collision.position.y = -0.2
    floor_body.add_child(collision)
    for i in range(24):
        var x := rng.randf_range(-8,8)
        var z := rng.randf_range(3,6)*(-1 if i%2==0 else 1)
        if kind=="las":
            var height := rng.randf_range(2.4,4.2)
            F.cylinder(parent,Vector3(x,height*0.5,z),0.15,height,Color("#49382a"))
            for j in range(3):
                var cone := CylinderMesh.new()
                cone.top_radius = 0.0
                cone.bottom_radius = 0.95-float(j)*0.18
                cone.height = 1.65
                F.part(parent,cone,Vector3(x,height*0.55+float(j)*0.65,z),Color("#28452e"))
        elif kind in ["lodowiec","wzgorza"]:
            var rock := F.sphere(parent,Vector3(x,0.25,z),Vector3(rng.randf_range(0.8,2.1),rng.randf_range(0.5,1.6),1.2),color.lightened(0.15))
            rock.rotation.y = rng.randf_range(0,TAU)
        elif kind=="rownina":
            for j in range(3):
                var grass := F.box(parent,Vector3(x+float(j)*0.1,0.12,z),Vector3(0.035,0.24,0.035),Color("#697b42"))
                grass.rotation.z = rng.randf_range(-0.3,0.3)
    if kind=="most":
        for i in range(18):
            F.box(parent,Vector3(float(i)-8.5,0.03,0),Vector3(0.96,0.12,4),color.lightened(float(i%3)*0.07))
    if kind=="rzeka":
        for i in range(12):
            F.sphere(parent,Vector3(-8+float(i)*1.4,0.05,2.5),Vector3(1.0,0.3,0.7),Color("#777a73"))
