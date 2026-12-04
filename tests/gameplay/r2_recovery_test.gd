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

func reset(advanced: bool) -> void:
    g.pieces.clear()
    g.retreat_queue.clear()
    g.pool_queue.clear()
    g.pending_retreat.clear()
    g.pool_amount = 0
    g.collapsed.clear()
    g.current_side = 0
    g.turn_number = 1
    g.attack_phase = false
    g.advanced = advanced
    g.game_over = false
    g.setup_active = false
    g.bridge_active = false
    g.hela_active = false
    g.hela_home = Vector2i(8,5)
    g.command_points[0] = 5
    g.command_points[1] = 5
    g.chosen = -1
    g.attackers.clear()
    g.storm_target = {}
    g.heal_source = {}
    g.solo = false

func add(label: String, team: int, cell: Vector2i, hp: int = -1) -> Dictionary:
    g._add_piece(label,team,1,cell)
    var p: Dictionary = g.pieces.back()
    if hp>=0:
        p.hp = hp
    return p

func _run() -> void:
    g = (load("res://main.tscn") as PackedScene).instantiate()
    g.play_intro_on_start = false
    root.add_child(g)
    g.set_process(false)
    g.game_started = true
    for advanced in [false,true]:
        reset(advanced)
        var thor := add("Thor",0,Vector2i(1,4),4)
        var fenris := add("Fenris",1,Vector2i(2,4),6)
        g.attack_phase = true
        var group: Array[Dictionary] = [thor]
        check(g._combat_group(group,fenris,4,false),"Victory legal")
        check(thor.hp==5 and fenris.hp==5 and thor.battle_healed==1,"Victory +1, loser remains wounded")
        check(not g._combat_group(group,fenris,4,false),"No repeat attack")
        reset(advanced)
        thor = add("Thor",0,Vector2i(1,4),2)
        var odin := add("Odin",0,Vector2i(2,3),3)
        fenris = add("Fenris",1,Vector2i(2,4),6)
        g.attack_phase = true
        group = [thor,odin]
        check(g._combat_group(group,fenris,6,false),"Group combat")
        check(g.pool_amount==2 and g.pool_heal,"Two points shared across group")
        g._allocate_pool(thor)
        g._allocate_pool(odin)
        check(thor.hp==3 and odin.hp==4 and g.pool_amount==0,"Shared healing allocated, not duplicated")
        check(R2.recover(thor,5,true)==1 and R2.recover(thor,2,true)==0,"Round cap two")
        reset(advanced)
        thor = add("Thor",0,Vector2i(0,4),2)
        var tree := add("Yggdrasill",0,Vector2i(0,5),4)
        var loki := add("Loki",1,Vector2i(5,4),3)
        var moved := add("Tyr",0,Vector2i(1,5),2)
        moved.rest_blocked = true
        g._rest_end_round()
        check(thor.hp==3 and loki.hp==4,"Safe idle units recover")
        check(tree.hp==4 and moved.hp==2,"Tree and active unit do not rest-heal")
        thor.battle_healed = 2
        g._rest_end_round()
        check(thor.battle_healed==0,"Next round resets combat cap")
        reset(advanced)
        thor = add("Thor",0,Vector2i(0,4),2)
        loki = add("Loki",1,Vector2i(1,4))
        g._mark_rest_danger()
        loki.q = 4
        g._rest_end_round()
        check(thor.hp==2,"Transient enemy adjacency cancels rest")
        check(g._command_heal(thor) and thor.hp==3 and g.command_points[0]==3,"PD heals one for two")
        check(g._command_heal(thor) and thor.hp==4 and not g._command_heal(thor),"Insufficient PD cannot heal")
        reset(advanced)
        tree = add("Yggdrasill",0,Vector2i(0,5),4)
        thor = add("Thor",0,Vector2i(0,4),2)
        var valk := add("Walkirie",0,Vector2i(1,4),3)
        check(g._support_heal(tree,{}) and thor.hp==3 and tree.hp==4 and g.command_points[0]==2,"Tree heals nearby allies only")
        check(g._support_heal(valk,thor) and thor.hp==5 and g.command_points[0]==0,"Valkyrie heals two")
        g.command_points[0] = 8
        tree.acted = false
        check(not g._support_heal(tree,{}),"Cooldown prevents repeat")
        check(not g._command_heal(tree) and R2.recover(tree,10,false)==0,"Tree cannot heal")
        reset(advanced)
        thor = add("Thor",0,Vector2i(0,4),3)
        add("Garm",1,Vector2i(1,4),4)
        g._damage(thor,3)
        check(not g.pieces.has(thor) and R2.recover(thor,2,false)==0,"Dead unit cannot recover")
        reset(advanced)
        thor = add("Thor",0,Vector2i(7,5),6)
        add("Hela",2,g.hela_home)
        g._apply_hela_hazards()
        check(not g.pieces.has(thor),"Hela kills regardless of HP")
    reset(false)
    var saved := add("Thor",0,Vector2i(1,4),2)
    saved.battle_healed = 1
    saved.rest_blocked = true
    saved.heal_ready = 4
    g.command_points[0] = 3
    g.command_points[1] = 7
    g.save_game()
    saved.hp = 5
    g.load_game()
    var loaded: Dictionary = g.pieces[0]
    check(loaded.hp==2 and loaded.battle_healed==1 and loaded.rest_blocked and loaded.heal_ready==4 and g.command_points==[3,7],"Save/load recovery states")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE_PATH))
    for score in range(-10,30):
        var result := R2.resolve(score)
        check(int(result.heal)<=2 and int(result.a)>=0 and int(result.d)>=0,"Table bounds")
    g.free()
    if failures==0:
        print("PASS R2 recovery")
    else:
        print("FAIL R2 recovery: %d" % failures)
    quit(0 if failures==0 else 1)
