extends SceneTree
# The endless run: it starts from the title, sections follow each other and
# grow harder without piling up, a fall ends it with a record, old saves load
# and the ordinary progress is left alone.

const Progress = preload("res://scripts/progress.gd")
const Endless = preload("res://scripts/endless.gd")
const SideWorldStage = preload("res://scripts/side_world_stage.gd")
const Course = preload("res://scripts/side_world_course.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const StageDoor = preload("res://scripts/stage_door.gd")
const PATH := "user://reverse_platformer_progress.cfg"

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _write(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value("progress", key, values[key])
    file.save(PATH)

func _verify() -> void:
    root.size = Vector2i(1280, 720)
    if not _saves(): return
    if not _road(): return
    if not await _run(): return
    Endless.stop()
    DirAccess.remove_absolute(PATH)
    print("ENDLESS_SMOKE_OK: start, sections, harder, no leak, fall, record, old save, progress untouched")
    quit(0)

func _saves() -> bool:
    _write({"unlocked_stage": 3, "difficulty": 1, "stars": [7]})
    if not _check(Progress.endless_best(0) == 0 and Progress.endless_best(2) == 0 and Progress.unlocked_stage() == 3 and Progress.stars(1) == 7, "An old save did not load"): return false
    _write({"endless": [5, "x", -3]})
    if not _check(Progress.endless_best(0) == 5 and Progress.endless_best(1) == 0 and Progress.endless_best(2) == 0, "A broken record value"): return false
    _write({"endless": 9})
    if not _check(Progress.endless_best(0) == 0, "A broken record list"): return false
    DirAccess.remove_absolute(PATH)
    return _check(Progress.record_endless(1, 300) and not Progress.record_endless(1, 200) and Progress.endless_best(1) == 300 and Progress.endless_best(0) == 0, "Records per difficulty")

# Every world, every level, far into the run: the gaps are the course's own and
# nothing added stands near one.
func _road() -> bool:
    for number in range(2, 11):
        for level in range(3):
            var course := Course.compose(number, 1000 + number, level)
            var gaps: Array = course["gaps"].duplicate()
            var traps: int = course["traps"].size()
            var foes: int = course["foes"].size()
            Endless.harden(course, 20)
            if not _check(course["gaps"] == gaps, "Gaps changed"): return false
            if not _check(course["traps"].size() > traps and course["foes"].size() > foes, "World %d level %d is no harder: %d %d" % [number, level, course["traps"].size() - traps, course["foes"].size() - foes]): return false
            for i in range(traps, course["traps"].size()):
                var z: float = course["traps"][i][1]
                for gap: Vector2 in gaps:
                    if not _check(z <= gap.x - 4.0 or z >= gap.y + 4.0, "A trap at a gap: %s %s" % [z, gap]): return false
    return _check(Endless.stage_of(0) == 1 and Endless.stage_of(1) == 2 and Endless.stage_of(14) == 15 and Endless.stage_of(15) == 2 and Endless.health_factor(5) > Endless.health_factor(1) and Endless.health_factor(99) <= 2.2, "Order or factors")

func _settle() -> Node:
    await process_frame
    while StageDoor.closed(self): await process_frame
    for i in range(6): await process_frame
    await physics_frame
    await physics_frame
    return current_scene

func _run() -> bool:
    var lilies := [7, 1, 0, 0, 0, 0, 0, 0, 0, 0]
    _write({"unlocked_stage": 2, "difficulty": 0, "lilies": lilies, "upgrades": [1, 0, 0, 0]})
    var before := Progress.read()
    change_scene_to_file("res://scenes/title.tscn")
    var title: Node = await _settle()
    title.endless_button.pressed.emit()
    var stage: Node = await _settle()
    if not _check(Endless.active and stage.stage_number == 1 and stage.missions == null, "The run did not start"): return false
    if not _check(stage.player.attack_damage == 30 and stage.player.hp == 170, "Upgrades count on the endless run"): return false
    if not _check(get_nodes_in_group("keepsakes").is_empty() and stage.get_node_or_null("Secrets") == null, "Things to collect on the endless run"): return false
    stage.player.hp = 60
    var nodes: Array[int] = []
    var far := 0
    var points := 0
    for section in range(16):
        for enemy: Node in get_nodes_in_group("enemies"):
            enemy.process_mode = Node.PROCESS_MODE_DISABLED
        CaptainFall.now(self)
        var held: int = stage.player.hp
        stage._on_goal_body_entered(stage.player)
        if not _check(Endless.segment == section + 1 and Endless.hp == mini(170, held + 34), "Health did not travel: %d %d" % [held, Endless.hp]): return false
        if not _check(Endless.metres() > far and Endless.points > points, "Metres or points did not grow: %d %d" % [Endless.metres(), Endless.points]): return false
        far = Endless.metres()
        points = Endless.points
        stage = await _settle()
        if not _check(stage.stage_number == Endless.stage_of(section + 1) and stage.score.points == points and stage.player.hp == Endless.hp, "Section %d arrives wrong" % (section + 2)): return false
        if not _check(Progress.endless_best(0) > 0, "The record was not kept on the way"): return false
        nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
    # The same world fourteen sections later is no bigger but for the added actors.
    if not _check(nodes[14] < nodes[0] + 250 and nodes[15] < nodes[1] + 250 and get_nodes_in_group("captains").size() <= 2, "Sections pile up: %s" % [nodes]): return false
    if not _check(stage.objective_label.text.contains("17") and stage.kill_label.text.contains(str(Endless.metres())), "The HUD: %s / %s" % [stage.objective_label.text, stage.kill_label.text]): return false
    var guard: Node = get_nodes_in_group("enemies").filter(func(foe) -> bool: return not foe.is_in_group("captains"))[0]
    if not _check(guard.damage > 0 and guard.max_hp == guard.hp, "A guard of a late section"): return false
    # A fall ends the run.
    stage.player.take_damage(100000)
    await process_frame
    var screen: Control = stage.result_screen
    if not _check(stage.ended and screen != null and screen.result["record"] and screen.result["segment"] == 17 and screen.result["distance"] >= far, "No end panel"): return false
    if not _check(Progress.endless_best(0) == screen.result["distance"] and Progress.endless_best(1) == 0, "The record was not saved"): return false
    if not _check(stage.restart_button.visible and stage.home_button.visible and not stage.next_button.visible, "The end buttons"): return false
    var card: Rect2 = screen.panel.get_global_rect()
    if not _check(not card.intersects(stage.restart_button.get_global_rect()) and not card.intersects(stage.home_button.get_global_rect()), "The panel covers a button"): return false
    var after := Progress.read()
    for key: String in ["unlocked", "stars", "lilies", "pages", "secrets", "missions", "upgrades", "daily", "best_times", "best_scores"]:
        if before.has(key) and not _check(before[key] == after[key], "The endless run changed " + key): return false
    if not _check(Progress.unlocked_stage() == 2, "A stage was opened"): return false
    # Again from the start; home stops the run.
    stage.restart_button.pressed.emit()
    stage = await _settle()
    if not _check(Endless.active and Endless.segment == 0 and stage.stage_number == 1 and stage.player.hp == 170 and stage.score.points == 0, "Again does not start over"): return false
    stage._open_pause()
    stage._go_home()
    title = await _settle()
    if not _check(not Endless.active, "Home did not stop the run"): return false
    title._enter(1)
    stage = await _settle()
    if not _check(stage.missions != null and stage.player.attack_damage == 32 and get_nodes_in_group("keepsakes").size() == 4, "An ordinary stage after the run"): return false
    stage.queue_free()
    await process_frame
    return true
