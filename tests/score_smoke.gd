extends SceneTree
# Points: rows of blows, what ends them, the bonuses at the goal and the best
# score in the save.

const Progress = preload("res://scripts/progress.gd")
const Score = preload("res://scripts/score.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const PATH := "user://reverse_platformer_progress.cfg"

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280, 720)
    if not _rules() or not _saves(): return
    if not await _played(): return
    DirAccess.remove_absolute(PATH)
    print("SCORE_SMOKE_OK: rows, bonuses, best scores, points on a real stage")
    quit(0)

func _rules() -> bool:
    if not _check(Score.grouped(0) == "0" and Score.grouped(950) == "950" and Score.grouped(1250) == "1 250" and Score.grouped(1234567) == "1 234 567", "Numbers are grouped wrong"): return false
    var score = Score.new()
    root.add_child(score)
    for i in range(3): score.hit()
    if not _check(score.points == 30 and score.factor() == 1, "Three blows: %d" % score.points): return false
    score.hit()
    if not _check(score.points == 50 and score.factor() == 2, "The fourth blow doubles: %d" % score.points): return false
    score.hurt(10, true)
    if not _check(score.hits == 4, "A warded blow ended the row"): return false
    score.hurt(10, false)
    if not _check(score.hits == 0 and score.factor() == 1, "A wound must end the row"): return false
    for i in range(40): score.hit()
    if not _check(score.factor() == Score.TOP_FACTOR, "The factor has no top"): return false
    score._process(Score.WINDOW + 0.1)
    if not _check(score.hits == 0, "Time must end the row"): return false
    score.points = 0
    if not _check(score.finish(50.0, 60.0, 0.5, 2) == 900, "Bonuses at the goal: %d" % score.points): return false
    score.points = 0
    score.level = 2
    if not _check(score.finish(90.0, 60.0, 1.0, 0) == 2000, "A slow run on hard: %d" % score.points): return false
    score.free()
    return true

func _saves() -> bool:
    DirAccess.remove_absolute(PATH)
    var first := Progress.record_score(4, 1, 1200)
    var lower := Progress.record_score(4, 1, 900)
    var other := Progress.record_score(4, 2, 100)
    return _check(first["score_record"] and not lower["score_record"] and lower["score_best"] == 1200 and other["score_record"] and Progress.record_score(5, 1, 0)["score_record"] == false, "Best scores: %s %s %s" % [first, lower, other])

func _played() -> bool:
    var file := ConfigFile.new()
    file.set_value("progress", "unlocked_stage", 2)
    file.set_value("progress", "difficulty", 0)
    file.save(PATH)
    var stage = load("res://scenes/stage2.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    await physics_frame
    var player = stage.player
    var enemy: Node3D
    for guard: Node3D in get_nodes_in_group("enemies"):
        if not guard.is_in_group("captains") and (enemy == null or guard.global_position.z < enemy.global_position.z):
            enemy = guard
    enemy.take_damage(100000)
    await process_frame
    if not _check(stage.score.points == Score.GUARD, "A guard brings %d" % stage.score.points): return false
    CaptainFall.now(self)
    await process_frame
    if not _check(stage.score.points == Score.GUARD + Score.CAPTAIN, "The captain brings %d" % stage.score.points): return false
    if not _check(not stage.score.get_global_rect().intersects(stage.get_node("UI/Controls/PauseMenu").get_global_rect()), "The score lies on the menu button"): return false
    stage._on_goal_body_entered(player)
    await process_frame
    var card = stage.result_screen
    if not _check(card != null and card.panel.has_node("Score") and not stage.score.visible, "No score on the summary"): return false
    file = ConfigFile.new()
    file.load(PATH)
    if not _check(file.get_value("progress", "best_scores")[1][0] == stage.score.points and stage.score.points > Score.GUARD + Score.CAPTAIN, "The best score was not saved"): return false
    stage.queue_free()
    await process_frame
    return true
