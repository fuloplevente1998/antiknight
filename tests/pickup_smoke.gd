extends SceneTree
# Helpers on every course, what they do, and a goal that waits for the banner.

const Stage = preload("res://scripts/side_world_stage.gd")
const StageOne = preload("res://scripts/side_stage_one.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    for number in range(1,11):
        if not await _course(number): return
    print("PICKUP_SMOKE_OK: helpers on 10 courses, four effects, goal only at the banner")
    quit(0)

func _course(number: int) -> bool:
    var tag := " (stage %d)" % number
    for script in [Stage, StageOne]:
        script.keep_course = false
    var stage = load("res://scenes/main.tscn" if number==1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    for group in ["enemies","hazards"]:
        for actor in get_nodes_in_group(group): actor.process_mode = Node.PROCESS_MODE_DISABLED
    var player = stage.player
    var course: Dictionary = stage.get_meta("side_course")
    var found := get_nodes_in_group("pickups")
    if not _check(found.size()>=4 and found.size()>=course["end"]/50.0 and found.size()<=course["end"]/18.0,"Unexpected number of helpers: %d" % found.size()+tag): return false
    var kinds := {}
    for item in found:
        kinds[item.kind] = item
        var z: float = item.position.z
        if not _check(not course["gaps"].any(func(gap): return z>gap.x-1.0 and z<gap.y+1.0),"Helper over a gap at %s" % z+tag): return false
        if not _check(absf(item.position.y-stage.side_ground_height(z)-1.25)<0.05,"Helper out of reach at %s" % z+tag): return false
    if not _check(kinds.size()==4,"Every kind must appear: %s" % [kinds.keys()]+tag): return false
    # Walking into one takes it and grants its effect.
    player.hp = 60
    var before := {"heal":60.0, "shield":0.0, "power":0.0, "haste":0.0}
    var value := func(kind: String) -> float:
        return {"heal":float(player.hp), "shield":float(player.shield_hits), "power":player.power_time, "haste":player.haste_time}[kind]
    for kind: String in kinds:
        var item: Node3D = kinds[kind]
        player.velocity = Vector3.ZERO
        player.global_position = item.global_position
        for i in range(4): await physics_frame
        if not _check(value.call(kind)>before[kind],"%s has no effect" % kind+tag): return false
        if not _check(not is_instance_valid(item) or item.is_queued_for_deletion() or not item.is_in_group("pickups") or not item.monitoring,"%s stays on the course" % kind+tag): return false
    player.grace = 0.0
    var health: int = player.hp
    player.take_damage(30)
    if not _check(player.hp==health and player.shield_hits==2,"The shield must take the blow"+tag): return false
    # The goal waits for the banner, whatever else is asked for.
    CaptainFall.now(self)
    for i in range(3): await physics_frame # The gate lifts, or it would push the hero.
    for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
    var flag: Node3D = stage.get_node("Goal")
    var end: float = flag.global_position.z
    player.velocity = Vector3.ZERO
    player.global_position = Vector3(0,stage.side_ground_height(end-3.0)+1.1,end-3.0)
    for i in range(6): await physics_frame
    if not _check(not stage.ended,"Won three metres before the banner"+tag): return false
    for i in range(90):
        player.touch_axis = Vector2(1,0)
        await physics_frame
        if stage.ended: break
    if not _check(stage.ended,"The banner does not end the stage"+tag): return false
    # The banner itself stands 1.55 m before the middle of the goal area.
    if not _check(not stage.ended or player.position.z>end-1.8,"Won too early at %s of %s" % [player.position.z,end]+tag): return false
    stage.queue_free()
    paused = false
    await process_frame
    return true
