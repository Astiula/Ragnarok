extends SceneTree
const Intro = preload("res://scripts/intro.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var intro := Intro.new()
    root.add_child(intro)
    await process_frame
    assert(intro.page == 0)
    assert(not intro.review_mode)
    intro._toggle_review()
    assert(intro.review_mode and intro.review_paused)
    for i in range(1, 6):
        intro._review_page(1)
        await process_frame
        assert(intro.page == i)
        assert(intro.heading.text == intro.HEADINGS[i])
        if i == 4:
            assert(intro.stage.has_node("LokiIntroSet/Bench"))
            assert(intro.stage.has_node("LokiIntroSet/SeatedLoki"))
            var loki := intro.stage.get_node("LokiIntroSet/SeatedLoki") as Node3D
            assert(absf(loki.position.y - 0.94) < 0.001)
            assert(intro.stage.get_node("LokiIntroSet/RockEnclosure").get_child_count() == 6)
            assert(intro.stage.get_node("LokiIntroSet/ForestEnclosure").get_child_count() == 18)
            for shot in range(4):
                assert(intro._shot_index() == shot)
                assert(intro.camera.position.z > loki.position.z)
                assert(intro.camera.position.distance_to(loki.position) < 5.0)
                if shot < 3:
                    intro._review_shot(1)
            intro._review_shot(-1)
            assert(intro._shot_index() == 2)
    intro._review_page(-1)
    assert(intro.page == 4)
    intro._replay_fragment()
    assert(not intro.review_paused)
    intro._toggle_review()
    assert(not intro.review_mode)
    intro.queue_free()
    await process_frame
    print("INTRO_REVIEW_PASS")
    quit()
