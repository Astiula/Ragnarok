extends Control
## Standalone preview, with optional real Godot viewport captures of shots 1A–1D.
const Intro = preload("res://scripts/intro.gd")

func _ready() -> void:
    var intro := Intro.new()
    var tree := get_tree()
    intro.tree_exited.connect(tree.quit)
    add_child(intro)
    intro._toggle_review()
    intro._seek_shot(0,0.0)
    var capture_dir := OS.get_environment("RAGNAROK_CAPTURE_DIR")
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
    for shot in range(4):
        intro._seek_shot(shot,0.74 if shot==3 else 0.55)
        # Allow particle pre-roll, shader compilation, and viewport updates.
        await get_tree().create_timer(0.8).timeout
        await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        if image==null or image.is_empty():
            push_error("Empty viewport capture")
            get_tree().quit(1)
            return
        var path := output.path_join("1%s.png"%["A","B","C","D"][shot])
        if image.save_png(path)!=OK:
            push_error("Cannot save "+path)
            get_tree().quit(1)
            return
        print("INTRO_CAPTURE ",path," ",image.get_size())
    get_tree().quit()
