extends Control
## Standalone preview, with optional real Godot viewport captures of shots 1A–1D.
const Intro = preload("res://scripts/intro.gd")

func _ready() -> void:
    var intro := Intro.new()
    var tree := get_tree()
    intro.tree_exited.connect(tree.quit)
    add_child(intro)
    var capture_dir := OS.get_environment("RAGNAROK_CAPTURE_DIR")
    if OS.get_environment("RAGNAROK_PLAY_INTRO")!="1" or not capture_dir.is_empty():
        intro._toggle_review()
        if OS.get_environment("RAGNAROK_LIGHTNING_PREVIEW")=="1":
            intro._seek_shot(3,0.75)
        else:
            intro._seek_shot(0,0.0)
    print("INTRO_RENDERER ",RenderingServer.get_current_rendering_method()," ",RenderingServer.get_video_adapter_name())
    if not capture_dir.is_empty():
        call_deferred("_capture",intro,capture_dir)

func _capture(intro, output: String) -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Visible GPU rendering is required for captures")
        get_tree().quit(1)
        return
    var error := DirAccess.make_dir_recursive_absolute(output)
    if error!=OK:
        push_error("Cannot create capture directory: "+output)
        get_tree().quit(1)
        return
    if RenderingServer.get_current_rendering_method()!="forward_plus":
        push_error("Forward+ required; actual renderer: "+RenderingServer.get_current_rendering_method())
        get_tree().quit(1)
        return
    print("INTRO_RENDERER ",RenderingServer.get_current_rendering_method()," ",RenderingServer.get_video_adapter_name()," engine=",Engine.get_version_info()["string"])
    var shots := [[0,0,"1A"],[0,1,"1B"],[0,2,"1C"],[0,3,"1D-lightning"],[1,2,"2C-birth"],[2,2,"3C-water-rain"],[2,3,"3D-forest"],[3,0,"4A-Asgard-abyss"],[3,1,"4B-Bifrost"],[3,3,"4D-Yggdrasill"],[4,0,"5A-forest"],[4,3,"5D-storm"],[5,1,"6B-frost"],[5,2,"6C-fire"],[5,3,"6D-battle-rain"]]
    var selection := OS.get_environment("RAGNAROK_CAPTURE_SET")
    for entry in shots:
        if selection=="lightning" and str(entry[2]) not in ["1D-lightning","2C-birth","5D-storm","6D-battle-rain"]:
            continue
        if selection=="genesis" and int(entry[0])!=0:
            continue
        if selection=="genesis_trees" and int(entry[0])!=0 and str(entry[2]) not in ["3D-forest","4D-Yggdrasill","5A-forest"]:
            continue
        while intro.page<int(entry[0]):
            intro._review_page(1)
        var fraction := 0.92 if int(entry[0])==2 else (0.56 if int(entry[0])==4 and int(entry[1])==3 else 0.75)
        intro._seek_shot(int(entry[1]),fraction)
        if str(entry[2])=="3D-forest":
            for tree_mesh in intro.shot_root.find_children("TreeNear","MeshInstance3D",true,false):
                var spruce := tree_mesh as MeshInstance3D
                var p := spruce.global_position
                intro.camera.position = p+Vector3(3.3,1.8,4.0)
                intro.camera.look_at(p+Vector3(0,1.7,0))
                break
        # Allow particle pre-roll, shader compilation, and viewport updates.
        await get_tree().create_timer(1.5).timeout
        for i in range(12):
            await RenderingServer.frame_post_draw
        await RenderingServer.frame_post_draw
        # Wall-clock frame times in this held composition, not GPU-only timings.
        var samples: Array[float] = []
        var previous := Time.get_ticks_usec()
        for frame in range(30):
            await RenderingServer.frame_post_draw
            var now := Time.get_ticks_usec()
            samples.append(float(now-previous)/1000.0)
            previous = now
        samples.sort()
        var median := samples[15]
        var p95 := samples[28]
        var viewport: Viewport = intro.stage.get_viewport()
        print("INTRO_FRAME ",str(entry[2])," median_ms=",median," p95_ms=",p95," fps_median=",1000.0/maxf(0.01,median)," viewport=",viewport.get_visible_rect().size," scale=",viewport.scaling_3d_scale)
        var image: Image = viewport.get_texture().get_image()
        if image==null or image.is_empty():
            push_error("Empty viewport capture")
            get_tree().quit(1)
            return
        if int(entry[0])==0:
            var w := image.get_width()
            var h := image.get_height()
            var corners := [Vector2i(3,3),Vector2i(w-4,3),Vector2i(3,h-4),Vector2i(w-4,h-4)]
            var rgb: Array[String] = []
            for corner in corners:
                rgb.append(image.get_pixelv(corner).to_html(false))
            print("INTRO_BLACK_CORNERS ",str(entry[2])," ",rgb)
        var path := output.path_join(str(entry[2])+".png")
        if image.save_png(path)!=OK:
            push_error("Cannot save "+path)
            get_tree().quit(1)
            return
        print("INTRO_CAPTURE ",path," ",image.get_size())
    get_tree().quit()
