extends SceneTree
const Intro = preload("res://scripts/intro.gd")
const Story = preload("res://scripts/intro_story.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var total := 0.0
    for page in range(6):
        assert(Story.STARTS[page].size()==4 and Story.STARTS[page][0]==0.0)
        for shot in range(4):
            assert(Story.shot_end(page,shot)>Story.STARTS[page][shot])
        total += Story.LENGTHS[page]
    assert(total==75.0)
    var intro := Intro.new()
    root.add_child(intro)
    await process_frame
    assert(not intro.review_mode)
    intro._toggle_review()
    assert(intro.review_paused)
    for page in range(6):
        if page>0:
            intro._review_page(1)
        for shot in range(4):
            intro._seek_shot(shot,0.5)
            await process_frame
            assert(intro.page==page and intro._shot_index()==shot)
            assert(intro.active_shot==shot)
            assert(is_instance_valid(intro.shot_root))
            assert(intro.camera.position.is_finite())
            assert(intro.camera.fov>20 and intro.camera.fov<90)
            if page==4:
                assert(intro.shot_root.has_node("Bench"))
                var loki := intro.shot_root.get_node("SeatedLoki") as Node3D
                assert(absf(loki.position.y-0.94)<0.001)
                assert(intro.camera.position.z>loki.position.z)
                assert(intro.shot_root.get_node("RockEnclosure").get_child_count()==6)
                assert(intro.shot_root.get_node("ForestEnclosure").get_child_count()==18)
            print("INTRO_SHOT ",Story.code(page,shot)," ready")
        if page==5:
            intro._seek_shot(2,0.95)
            assert((intro.shot_root.get_node("ChainCutaway") as Node3D).visible)
            intro._seek_shot(3,0.95)
            assert(intro.final_title.visible)
    intro._seek_shot(0)
    intro._review_shot(-1)
    assert(intro.page==4 and intro._shot_index()==3)
    intro._review_shot(1)
    assert(intro.page==5 and intro._shot_index()==0)
    intro._toggle_review()
    assert(not intro.review_mode)
    intro.queue_free()
    await process_frame
    print("INTRO_REVIEW_PASS shots=24 duration=75")
    quit()
