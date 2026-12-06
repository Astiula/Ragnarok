extends SceneTree
const Intro = preload("res://scripts/intro.gd")
const Story = preload("res://scripts/intro_story.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    assert(Intro.SHOT_CAPTIONS.size()==6)
    var seen := {}
    var total := 0.0
    for page in range(6):
        assert(Story.STARTS[page].size()==4 and Story.STARTS[page][0]==0.0)
        assert(Intro.SHOT_CAPTIONS[page].size()==4)
        for shot in range(4):
            assert(Story.shot_end(page,shot)>Story.STARTS[page][shot])
            var line: String = Intro.SHOT_CAPTIONS[page][shot]
            assert(not line.strip_edges().is_empty() and line.length()<=110)
            assert(not seen.has(line))
            seen[line] = true
        total += Story.LENGTHS[page]
    assert(total==120.0 and seen.size()==24)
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
            assert(intro.caption.text==Intro.SHOT_CAPTIONS[page][shot])
            assert(is_instance_valid(intro.shot_root))
            assert(intro.camera.position.is_finite())
            assert(intro.camera.fov>20 and intro.camera.fov<=120.0)
            assert(intro.modulate.a==1.0)
            assert(intro.shot_root.find_children("*","CPUParticles3D",true,false).is_empty())
            if page==0:
                assert(intro.scene_environment.background_mode==Environment.BG_COLOR)
                assert(intro.scene_environment.background_color==Color.BLACK)
                assert(intro.scene_environment.sky==null)
                assert(not intro.scene_environment.fog_enabled)
                assert(not intro.scene_environment.glow_enabled)
                assert(not intro.shot_root.has_node("CosmicDust"))
                assert(intro.scene_environment.volumetric_fog_enabled == Story.VFX.volumetric())
                if Story.VFX.volumetric():
                    assert(is_equal_approx(intro.scene_environment.volumetric_fog_sky_affect,1.0))
                assert(not intro.shot_root.has_node("Ice") and not intro.shot_root.has_node("Fire"))
                assert(intro.shot_root.has_node("IceVortex") if shot!=2 else intro.shot_root.has_node("FireVortex"))
                assert(intro.shot_root.has_node("IceVeil") == (shot!=2))
                assert(intro.shot_root.has_node("FireVeil") == (shot>=2))
                if shot!=2:
                    var cold := intro.shot_root.get_node("IceVeilFront") as Node3D
                    var cold_mat := Story.VFX.fog_material(cold)
                    assert(cold_mat.shader.resource_path.ends_with("intro_volume.gdshader" if Story.VFX.volumetric() else "intro_mist_mit.gdshader"))
                    assert(bool(cold_mat.get_shader_parameter("frost")))
                if shot>=2:
                    var fire := intro.shot_root.get_node("FireVeil") as Node3D
                    var fire_mat := Story.VFX.fog_material(fire)
                    assert(fire_mat.shader.resource_path.ends_with("intro_volume.gdshader" if Story.VFX.volumetric() else "intro_mist_mit.gdshader"))
                    assert(not bool(fire_mat.get_shader_parameter("frost")))
                if shot==3:
                    var steam := intro.shot_root.get_node("CollisionSteam") as Node3D
                    var mat := Story.VFX.fog_material(steam)
                    intro._seek_shot(3,0.1)
                    var early := float(mat.get_shader_parameter("density"))
                    intro._seek_shot(3,0.9)
                    assert(float(mat.get_shader_parameter("density"))>early)
                    assert(intro.shot_root.has_node("CollisionBoltSecond/LightningShader"))
                    if Story.VFX.volumetric():
                        assert(intro.shot_root.has_node("CollisionBolt/BoltGeometry"))
                        assert(intro.shot_root.has_node("CollisionBolt/LightningVolume"))
                        var bolt_volume := intro.shot_root.get_node("CollisionBolt/LightningVolume") as FogVolume
                        assert(bolt_volume.shape==RenderingServer.FOG_VOLUME_SHAPE_BOX)
                        var lightning_mat := bolt_volume.material as ShaderMaterial
                        assert(lightning_mat.get_shader_parameter("segment_starts").size()==19)
                        assert(lightning_mat.get_shader_parameter("segment_ends").size()==19)
            if page==2 and shot>=2:
                var river := intro.shot_root.get_node("River")
                assert(river.get_child_count()==22)
                var water := (river.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
                assert(water.shader.resource_path.ends_with("intro_river.gdshader"))
            if page==1:
                assert(intro.shot_root.has_node("Ymir"))
            if page==3 and shot==3:
                assert(intro.shot_root.has_node("WorldTree/BroadleafCanopy"))
                assert(intro.shot_root.has_node("WorldTree/FlutedTrunk"))
                assert(intro.shot_root.has_node("WorldTree/BatchedBranches"))
                assert((intro.shot_root.get_node("WorldTree/BroadleafCanopy") as MeshInstance3D).mesh.get_surface_count()==1)
            if page==3 and shot==0:
                assert(intro.scene_environment.background_mode==Environment.BG_SKY)
                assert(intro.shot_root.has_node("AbyssDepth"))
                assert(intro.shot_root.has_node("FloatingIslandCore"))
            if page==4:
                assert(intro.shot_root.has_node("StoneSeat") and not intro.shot_root.has_node("Bench"))
                var loki := intro.shot_root.get_node("SeatedLoki") as Node3D
                assert(loki.position.y>=1.135 and loki.position.y<=1.481)
                assert(intro.camera.position.z>loki.position.z)
                assert((intro.shot_root.get_node("Portents") as Node3D).visible)
                if shot==3:
                    intro._seek_shot(3,0.95)
                assert(intro.shot_root.get_node("RockEnclosure").get_child_count()==18)
                assert(intro.shot_root.get_node("ForestEnclosure").get_child_count()==40)
                for spruce in intro.shot_root.get_node("ForestEnclosure").get_children():
                    assert(not bool(spruce.get_meta("intro_terrain_fallback",true)))
                    var near_mesh := spruce.find_child("TreeNear",true,false) as MeshInstance3D
                    assert(near_mesh!=null and near_mesh.visibility_range_end>8.0)
                    var found_shader := false
                    for surface in range(near_mesh.mesh.get_surface_count()):
                        var mat := near_mesh.get_active_material(surface) as ShaderMaterial
                        if mat!=null and mat.shader.resource_path.ends_with("intro_tree.gdshader"):
                            found_shader = true
                    assert(found_shader)
            if page==5 and shot==1:
                assert(intro.shot_root.has_node("FrostGround"))
                assert(intro.shot_root.has_node("ColdHaze"))
            if page==5 and shot==2:
                assert(intro.shot_root.has_node("SmokeCanopy"))
                assert(intro.shot_root.has_node("HeatHaze"))
            if page==5 and shot==3:
                assert(intro.shot_root.has_node("RainBattle"))
                assert(intro.shot_root.has_node("BattleBolt"))
            print("INTRO_SHOT ",Story.code(page,shot)," ready")
        if page==5:
            intro._seek_shot(3,0.0)
            assert(absf(intro.camera.fov-70.0)<0.01)
            assert(absf(intro.camera.position.distance_to(Vector3(0,1,0))-5.0)<0.01)
            intro.elapsed=20.0
            intro._update_camera()
            assert(absf(intro.camera.fov-120.0)<0.01)
            assert(absf(intro.camera.position.distance_to(Vector3(0,1,0))-40.0)<0.01)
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
    print("INTRO_REVIEW_PASS shots=24 duration=120")
    quit()
