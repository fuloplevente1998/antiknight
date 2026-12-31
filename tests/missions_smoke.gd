extends SceneTree
# Missions: three on every stage, met on easy, saved at the goal only, never on
# the daily course, and an old or broken save reads as none done.

const Progress = preload("res://scripts/progress.gd")
const Missions = preload("res://scripts/missions.gd")
const Daily = preload("res://scripts/daily.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const PATH := "user://reverse_platformer_progress.cfg"

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _scene(number: int) -> String:
    return "res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number

func _write(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value("progress", key, values[key])
    file.save(PATH)

func _verify() -> void:
    root.size = Vector2i(1280, 720)
    if not _saves(): return
    if not await _stages(): return
    if not await _played(): return
    if not await _daily(): return
    Daily.stop()
    DirAccess.remove_absolute(PATH)
    print("MISSIONS_SMOKE_OK: table, save, ten stages on easy, goal only, not daily")
    quit(0)

func _saves() -> bool:
    _write({"unlocked_stage": 3, "difficulty": 1})
    if not _check(Progress.missions(1) == 0 and Progress.points() == 0, "An old save has missions"): return false
    _write({"missions": "x"})
    if not _check(Progress.missions(1) == 0, "A broken value counts"): return false
    _write({"missions": [255, "a", 2]})
    if not _check(Progress.missions(1) == 7 and Progress.missions(2) == 0 and Progress.missions(3) == 2 and Progress.missions(10) == 0, "Masks are not cleaned"): return false
    DirAccess.remove_absolute(PATH)
    if not _check(Progress.record_missions(4, 5) == 5 and Progress.record_missions(4, 7) == 2 and Progress.record_missions(4, 3) == 0, "New bits are wrong"): return false
    return _check(Progress.missions(4) == 7 and Progress.points() == 6, "Three missions bring %d points" % Progress.points())

# Every task can be read and asks for no more than the easy course holds.
func _stages() -> bool:
    var abilities := ["secret", "upper", "lilies", "guards", "unhurt", "dry", "arena", "row", "captain", "trapless", "fast"]
    _write({"unlocked_stage": 10, "difficulty": 0})
    for number in range(1, 11):
        var stage = load(_scene(number)).instantiate()
        root.add_child(stage)
        await process_frame
        await physics_frame
        var missions = stage.missions
        if not _check(missions != null and Missions.TABLE[number].size() == 3, "Stage %d watches no missions" % number): return false
        var hazards: int = stage.find_children("*", "Area3D", true, false).filter(func(node) -> bool: return node.get_script() != null and node.get_script().resource_path.ends_with("stage_hazard.gd")).size()
        for index in range(3):
            var task: Array = Missions.TABLE[number][index]
            var line := Missions.text(number, index)
            if not _check(task[0] in abilities and line != "" and not line.contains("%"), "Stage %d task %d: %s" % [number, index, line]): return false
            match task[0]:
                "secret":
                    var secrets = stage.get_node("Secrets").spots.size()
                    if not _check(secrets >= task[1], "Stage %d has %d secrets" % [number, secrets]): return false
                "upper":
                    if not _check(missions.upper_needed() > 0, "Stage %d has no upper way" % number): return false
                "trapless":
                    if not _check(number > 1, "Stage 1 has no trap to avoid (%d)" % hazards): return false
                "lilies":
                    if not _check(get_nodes_in_group("keepsakes").filter(func(item) -> bool: return item.kind == "lily").size() == Progress.lily_count(0), "Stage %d lacks lilies" % number): return false
                "arena":
                    var gate = stage.find_child("CaptainGate", true, false)
                    if not _check(gate != null and gate.arena != null, "Stage %d has no arena trap" % number): return false
        if not _check(stage.enemies_total > 0 and not get_nodes_in_group("captains").is_empty(), "Stage %d has nobody to beat" % number): return false
        stage.queue_free()
        await process_frame
    return true

func _open(number: int) -> Node3D:
    var stage = load(_scene(number)).instantiate()
    root.add_child(stage)
    await process_frame
    await physics_frame
    for enemy: Node in get_nodes_in_group("enemies"):
        enemy.process_mode = Node.PROCESS_MODE_DISABLED
    return stage

func _close(stage: Node3D) -> void:
    paused = false # The summary stops the tree.
    stage.queue_free()
    await process_frame

func _played() -> bool:
    DirAccess.remove_absolute(PATH)
    _write({"unlocked_stage": 2, "difficulty": 0})
    # Stage 1: dry, guards, unhurt. Leaving or dying keeps nothing.
    var stage = await _open(1)
    for enemy: Node in get_nodes_in_group("enemies"):
        if not enemy.is_in_group("captains"):
            enemy.take_damage(100000)
    CaptainFall.now(self)
    await process_frame
    stage.player.take_damage(100000)
    await process_frame
    if not _check(stage.ended and Progress.missions(1) == 0, "A death kept a mission"): return false
    await _close(stage)
    # A hurt run that fell meets only the guards.
    stage = await _open(1)
    stage.player.take_damage(5)
    stage.player.global_position.y = -20.0
    await physics_frame
    await physics_frame
    for enemy: Node in get_nodes_in_group("enemies"):
        if not enemy.is_in_group("captains"):
            enemy.take_damage(100000)
    CaptainFall.now(self)
    await process_frame
    if not _check(stage.missions.fell and stage.missions.hurt and Progress.missions(1) == 0, "Saved before the goal, or not seen"): return false
    stage._on_goal_body_entered(stage.player)
    await process_frame
    if not _check(Progress.missions(1) == 2, "Only the guards: %d" % Progress.missions(1)): return false
    if not _check(stage.result_screen.panel.has_node("Missions/Task0") and not stage.result_screen.panel.has_node("Missions/Task1"), "The summary does not name the new mission"): return false
    var plate: Rect2 = stage.result_screen.panel.get_node("Missions").get_rect()
    for part: String in ["Buttons", "Rows"]:
        var other: Node = stage.result_screen.panel.get_node_or_null(part)
        if other is Control and not _check(not plate.intersects(other.get_rect()), "The missions cover the " + part): return false
    await _close(stage)
    # A clean run adds the other two; nothing old is told again.
    stage = await _open(1)
    for enemy: Node in get_nodes_in_group("enemies"):
        if not enemy.is_in_group("captains"):
            enemy.take_damage(100000)
    CaptainFall.now(self)
    await process_frame
    stage._open_pause()
    await process_frame
    var list: Control = stage.pause_panel.get_node("Missions")
    if not _check(list.get_node("Tick1").done and not list.get_node("Tick0").done and list.get_node("Task2").text == Missions.text(1, 2), "The pause list is wrong"): return false
    for button: Button in stage.pause_panel.find_children("*", "Button", true, false):
        if not _check(not button.get_global_rect().intersects(list.get_global_rect()), "The missions cover " + button.name): return false
    stage._on_goal_body_entered(stage.player)
    await process_frame
    if not _check(Progress.missions(1) == 7 and Progress.points() >= 6, "All three: %d" % Progress.missions(1)): return false
    await _close(stage)
    return await _measures()

# The tasks that are decided along the way.
func _measures() -> bool:
    var stage = await _open(4)
    var missions = stage.missions
    stage.player.take_trap_damage(20)
    if not _check(stage.player.trap_hits == 1 and missions.met() & 1 == 0, "A trap went unseen"): return false
    for i in range(10): stage.player.hit_landed.emit()
    if not _check(missions.met() & 4 != 0, "A row of ten: %d" % missions.row): return false
    CaptainFall.now(self)
    if not _check(missions.met() & 2 != 0, "A quick captain: %s" % missions.fight): return false
    missions.fight = 26.0
    if not _check(missions.met() & 2 == 0, "A slow captain passes"): return false
    await _close(stage)
    stage = await _open(2)
    missions = stage.missions
    if not _check(missions.met() == 0, "Stage 2 starts done: %d" % missions.met()): return false
    var secrets = stage.get_node("Secrets")
    secrets.open(secrets.spots[0])
    for i in range(missions.upper_needed()): missions.platforms[i] = true
    for item: Area3D in get_nodes_in_group("keepsakes"):
        if item.kind == "lily":
            stage.player.global_position = item.global_position
            item._on_body_entered(stage.player)
    if not _check(missions.met() == 7, "Secret, upper way, lilies: %d %s" % [missions.met(), missions.lilies]): return false
    await _close(stage)
    # Lilies taken earlier are shades; passing through them counts.
    stage = await _open(2)
    missions = stage.missions
    for item: Area3D in get_nodes_in_group("keepsakes"):
        if item.kind == "lily":
            stage.player.global_position = item.global_position
            if not _check(item.had, "The lily was not kept"): return false
            stage.player.velocity = Vector3.ZERO
            stage.player.reset_physics_interpolation()
            for i in range(4): await physics_frame
    if not _check(missions.met() & 4 != 0, "Shades do not count: %s" % missions.lilies): return false
    await _close(stage)
    return true

func _daily() -> bool:
    DirAccess.remove_absolute(PATH)
    _write({"unlocked_stage": 10, "difficulty": 0})
    var stage = await _open(Daily.start())
    if not _check(stage.missions == null and not stage.pause_panel.has_node("Missions"), "The daily course has missions"): return false
    CaptainFall.now(self)
    stage._on_goal_body_entered(stage.player)
    await process_frame
    for number in range(1, 11):
        if not _check(Progress.missions(number) == 0, "The daily course saved a mission"): return false
    await _close(stage)
    return true
