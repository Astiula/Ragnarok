extends SceneTree
const Intro = preload("res://scripts/intro.gd")
const Story = preload("res://scripts/intro_story.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _capture(output: String, label: String) -> void:
    for frame in range(12):
        await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var path := output.path_join(label + ".png")
    if image == null or image.is_empty() or image.save_png(path)!=OK:
        failures+=1
        push_error("Could not save "+path)
        return
    print("INTRO_CAPTURE ",path," actual_pixels=",image.get_size())

func _run() -> void:
    var output := OS.get_environment("INTRO_PREVIEWS")
    if output.is_empty() or not output.is_absolute_path():
        quit(2)
        return
    if DirAccess.make_dir_recursive_absolute(output)!=OK:
        quit(2)
        return
    root.size=Vector2i(1280,720)
    var intro := Intro.new()
    root.add_child(intro)
    await process_frame
    intro._toggle_review()
    intro.review_toggle.hide()
    for page in range(6):
        if page>0:
            intro._review_page(1)
        for shot in range(4):
            intro._seek_shot(shot,0.5)
            intro.review_controls.hide()
            intro.review_status.hide()
            await create_timer(0.5).timeout
            await _capture(output,Story.code(page,shot))
        if page==4:
            intro._seek_shot(3,0.92)
            intro.review_controls.hide()
            intro.review_status.hide()
            await _capture(output,"5D_uwolnienie")
        if page==5:
            intro._seek_shot(3,0.94)
            intro.review_controls.hide()
            intro.review_status.hide()
            await _capture(output,"6D_tytul")
    intro.queue_free()
    await process_frame
    print("INTRO_CAPTURE_DONE errors=",failures)
    quit(int(failures>0))
