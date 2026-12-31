extends SceneTree
# Secrets: two on easy and normal, three on hard, on every stage. Each opens
# only in the view that shows it, gives its helper, and is counted once for good.
# Optional arguments pick the stages: -- 2 3

const Progress = preload("res://scripts/progress.gd")
const Stage = preload("res://scripts/side_world_stage.gd")
const PATH := "user://reverse_platformer_progress.cfg"

var tag := ""
var stage: Node3D
var player: CharacterBody3D
var kinds := {}

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message+tag)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    var numbers := []
    for text in OS.get_cmdline_user_args():
        if text.is_valid_int(): numbers.append(int(text))
    if numbers.is_empty(): numbers = range(1,16)
    if not _saves(): return
    for number: int in numbers:
        for level: int in [number % 2, 2]:
            tag = " (stage %d, level %d)" % [number,level]
            if not await _hunt(number,level): return
    DirAccess.remove_absolute(PATH)
    print("SECRETS_SMOKE_OK: stages %s, each secret opens in its own view only and counts once %s" % [numbers,kinds])
    quit(0)

func _write(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values: file.set_value("progress",key,values[key])
    file.save(PATH)

func _saves() -> bool:
    _write({"unlocked_stage":4,"lilies":[3]})
    if not _check(Progress.keepsakes(1,0)["secrets"]==0,"An old save must start without secrets"): return false
    _write({"unlocked_stage":4,"secrets":["x",-3,99,null,1]})
    if not _check(Progress.keepsakes(5,0)["secrets"]==1 and Progress.keepsakes(1,0)["secrets"]==0 and Progress.keepsakes(3,2)["secrets"]<=3,"A broken list of secrets must be tidied"): return false
    Progress.keep(7,"secret",1)
    Progress.keep(7,"secret",1)
    return _check(Progress.keepsakes(7,0)["secrets"]==1 and Progress.keepsakes(7,0)["secret_total"]==2 and Progress.keepsakes(7,2)["secret_total"]==3 and Progress.read()["unlocked_stage"]==4,"Secrets must count once and leave the rest alone")

func _put(at: Vector3) -> void:
    player.position = at
    player.velocity = Vector3.ZERO
    player.touch_axis = Vector2.ZERO
    player.hp = player.max_hp

func _wait(steps: int) -> void:
    for i in range(steps): await physics_frame

func _hunt(number: int, level: int) -> bool:
    _write({"difficulty":level,"unlocked_stage":15})
    Stage.course_seed = 300+number
    stage = load("res://scenes/main.tscn" if number==1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    await _wait(3)
    player = stage.player
    for enemy in get_nodes_in_group("enemies"): enemy.process_mode = Node.PROCESS_MODE_DISABLED
    for hazard in get_nodes_in_group("hazards"): hazard.process_mode = Node.PROCESS_MODE_DISABLED
    var spots: Array = stage.get_node("Secrets").spots
    if not _check(spots.size()==(3 if level==2 else 2),"Wrong number of secrets: %d" % spots.size()): return false
    var found := 0
    for spot: Dictionary in spots:
        kinds[spot["kind"]] = kinds.get(spot["kind"],0)+1
        var right: bool = spot["kind"]=="crack"
        if spot["kind"]=="path":
            if not await _climb(spot): return false
        else:
            var x: float = 0.0 if right else spot["x"]*0.6
            player.get_node("CameraPivot").set_view(not right)
            await _wait(3)
            _put(Vector3(x if not right else 0.0,spot["y"]+1.02,spot["z"]-1.0))
            await _wait(5)
            player.attack_performed.emit()
            await _wait(2)
            if not _check(not spot["open"],"%s must stay shut in the wrong view" % spot["kind"]): return false
            player.get_node("CameraPivot").set_view(right)
            await _wait(3)
            _put(Vector3(x,spot["y"]+1.02,spot["z"]-1.0))
            await _wait(5)
            player.attack_performed.emit()
            await _wait(2)
            if not _check(spot["open"],"%s must open in its own view" % spot["kind"]): return false
            if right:
                if not await _enter(spot): return false
                found += 1
                continue
            _put(Vector3(0,spot["y"]+1.02,spot["z"]-2.0))
            await _wait(100)
            var prize: Area3D = stage.get_node_or_null("SecretPrize%d" % spot["slot"])
            if not _check(prize!=null and prize.monitoring and absf(prize.position.x)<0.1,"The helper must come out"): return false
            _put(Vector3(0,spot["y"]+1.02,prize.position.z))
            await _wait(8)
            if not _check(not is_instance_valid(prize) or prize.taken,"The helper must be there to take"): return false
        found += 1
        var state := Progress.keepsakes(number,level)
        if not _check(state["secrets"]==found and state["secret_total"]==spots.size(),"Not counted: %s" % state): return false
    stage.queue_free()
    await process_frame
    return true

# On foot through the chamber behind the wall: the helper is only in there.
func _enter(spot: Dictionary) -> bool:
    var room: Node3D = spot["room"]
    var before: int = Progress.keepsakes(stage.stage_number,stage.difficulty_index)["secrets"]
    if not _check(not room.inside and room.prize.position.y>spot["y"]+20.0,"The helper must wait inside"): return false
    # A foe at the hero's heels keeps the door shut: fight first, then rest.
    # The nearest one is led to the door, so every chamber is put to this test.
    var door := Vector3(0,spot["y"]+0.95,spot["z"])
    var foes := get_nodes_in_group("enemies")
    foes.sort_custom(func(a,b): return a.global_position.distance_to(door)<b.global_position.distance_to(door))
    if not _check(not foes.is_empty(),"No foe to keep the door shut"): return false
    foes[0].global_position = door+Vector3(0,0,2.0)
    _put(Vector3(0,spot["y"]+1.02,spot["z"]))
    await _wait(60)
    if not _check(not room.inside,"No way in with a foe this close"): return false
    for foe in foes:
        if foe==foes[0] or foe.global_position.distance_to(door)<4.5:
            foe.take_damage(10000)
            if not foe.dead: # The bones: the first blow leaves a heap that would rise again.
                foe._clock = 0.0
                foe.take_damage(10000)
    _put(Vector3(0,spot["y"]+1.02,spot["z"]))
    await _wait(60)
    if not _check(room.inside and player.position.y>spot["y"]+20.0 and stage.side_ground_height(0.0)==room.position.y,"Standing in the doorway must lead inside: %s" % player.position): return false
    if not _check(Progress.keepsakes(stage.stage_number,stage.difficulty_index)["secrets"]==before+1,"The chamber must count"): return false
    var clock: float = stage.run_time
    player.get_node("CameraPivot").toggle_view()
    if not _check(stage.side_view,"No 3D view of the chamber"): return false
    player.touch_axis = Vector2(1,0)
    for frame in range(400):
        if player.position.z>spot["z"]-1.4 and player.position.z<spot["z"]+0.2 and player.is_on_floor(): player.touch_jump = true
        await physics_frame
        if not room.inside: break
    player.touch_axis = Vector2.ZERO
    if not _check(not room.inside and absf(player.position.y-spot["y"])<1.6 and absf(player.position.z-spot["z"])<1.5,"The far door must lead back to the road: %s" % player.position): return false
    if not _check(room.empty() and stage.run_time-clock<0.5,"The helper must be taken on the way, off the clock"): return false
    await _wait(60)
    return _check(not room.inside,"An empty chamber must stay shut")

# Over the stones only the 3D view shows, on foot from the end of the terrace.
func _climb(spot: Dictionary) -> bool:
    player.get_node("CameraPivot").set_view(false)
    await _wait(3)
    _put(Vector3(stage.upper_way.TERRACE_X,spot["y"]+1.0,spot["from"]-1.6))
    await _wait(10)
    for frame in range(400):
        var z := player.position.z
        player.touch_axis = Vector2(clampf((player.position.x-stage.upper_way.TERRACE_X)*0.5,-1.0,1.0),1.0)
        var on := false
        for part: Array in stage.upper_way.parts:
            on = on or (is_equal_approx(part[2],spot["y"]) and z+0.35>part[0] and z+0.35<part[1])
        if not on and player.is_on_floor(): player.touch_jump = true
        await physics_frame
        if spot["open"]: break
        if not _check(player.position.y>spot["y"]-0.5,"Fell off the stones at %s, spot %s" % [player.position,spot]): return false
    player.touch_axis = Vector2.ZERO
    return _check(spot["open"],"The stones must lead to the helper: %s, spot %s" % [player.position,spot])
