extends SceneTree
# Run only in an isolated imported checkout with a real display.
const Intro = preload("res://scripts/intro.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _capture(intro: Control, output: String, label: String) -> void:
    for frame in range(12):
        await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var path := output.path_join(label + ".png")
    if image == null or image.is_empty() or image.save_png(path) != OK:
        failures += 1
        push_error("Could not save " + path)
        return
    print("INTRO_CAPTURE ", path, " actual_pixels=", image.get_size())

func _run() -> void:
    var output := OS.get_environment("INTRO_PREVIEWS")
    if output.is_empty() or not output.is_absolute_path():
        push_error("Set INTRO_PREVIEWS to an absolute output directory")
        quit(2)
        return
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        quit(2)
        return
    root.size = Vector2i(1280, 720)
    var intro := Intro.new()
    root.add_child(intro)
    await process_frame
    intro._toggle_review()
    intro.review_toggle.hide()
    intro.review_controls.hide()
    intro.review_status.hide()
    for page in range(6):
        if page > 0:
            intro._review_page(1)
        intro.review_controls.hide()
        intro.review_status.hide()
        intro.modulate.a = 1.0
        # The scene fade uses a Tween; permit it to finish before capturing.
        await create_timer(0.9).timeout
        if page == 4:
            for shot in range(4):
                intro.elapsed = [1.5, 4.2, 7.0, 10.5][shot]
                intro._update_camera()
                await _capture(intro, output, "05_loki_%02d" % (shot + 1))
        else:
            intro.elapsed = Intro.TIMES[page] * 0.5
            intro._update_camera()
            await _capture(intro, output, "%02d_fragment" % (page + 1))
    intro.queue_free()
    await process_frame
    print("INTRO_CAPTURE_DONE errors=", failures)
    quit(int(failures > 0))
