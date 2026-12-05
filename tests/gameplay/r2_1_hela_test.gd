extends SceneTree
const R2 = preload("res://scripts/r2_combat.gd")
var g
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func add_unit(label: String, team: int, pos: Vector2i) -> Dictionary:
    g._add_piece(label,team,1,pos)
    return g.pieces.back()

func _run() -> void:
    g = (load("res://main.tscn") as PackedScene).instantiate()
    g.play_intro_on_start = false
    root.add_child(g)
    g.set_process(false)
    g.game_started = true
    g.pieces.clear()
    g.collapsed.clear()
    g.hela_traces.clear()
    g.turn_number = 1
    g.hela_home = Vector2i(8,5)
    g.hela_active = true
    var hela := add_unit("Hela",2,Vector2i(4,4))
    var thor := add_unit("Thor",0,Vector2i(6,4))
    var loki := add_unit("Loki",1,Vector2i(2,4))
    var tyr := add_unit("Tyr",0,Vector2i(5,4))
    check(g._distance(g._pos(hela),g._pos(thor))==2,"Fixture distance")
    g._apply_hela_hazards()
    check(not g.pieces.has(tyr),"Adjacent unit still eliminated")
    check(int(thor.get("hela_curse_round",0))==2,"Curse applies next round")
    check(int(loki.get("hela_curse_round",0))==0,"Loki immune")
    check(R2.attack(thor,1)==5 and R2.attack(thor,2)==4 and R2.attack(thor,3)==5,"Curse duration and attack")
    var trail: Vector2i = g._pos(hela)
    g._mark_hela_trace(trail)
    g._mark_hela_trace(trail)
    check(g.hela_traces.size()==1,"Duplicate trail suppressed")
    hela.q = 10
    hela.r = 3
    g.hela_active = false
    thor.q = trail.x
    thor.r = trail.y
    g._apply_hela_hazards()
    check(thor.hp==6,"Trace not active before next round")
    g.turn_number = 2
    g._apply_hela_hazards()
    g._apply_hela_hazards()
    check(thor.hp==5 and thor.rest_blocked,"Trace deals only one damage per round")
    g.save_game()
    g.hela_traces.clear()
    g.load_game()
    check(g.hela_traces.size()==1,"Trail restored")
    var loaded: Dictionary = {}
    for p in g.pieces:
        if p.label=="Thor":
            loaded = p
    check(not loaded.is_empty() and int(loaded.get("hp",0))==5 and int(loaded.get("hela_trace_damage_round",0))==2,"Load does not repeat trace damage")
    g.turn_number = 3
    g._apply_hela_hazards()
    check(int(loaded.get("hp",0))==5 and not g._is_hela_trace(trail,3),"Trace expires")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE_PATH))
    g.free()
    print("R2.1 Hela: %d failures" % failures)
    quit(0 if failures==0 else 1)
