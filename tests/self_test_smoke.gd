extends SceneTree
# The test app's own round: plays on by itself, tells what it saw and leaves
# the player's save alone.
const SelfTest = preload("res://scripts/self_test.gd")
const Progress = preload("res://scripts/progress.gd")
const PATH := "user://reverse_platformer_progress.cfg"

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    DirAccess.remove_absolute(PATH)
    Progress.set_side_view(true)
    var saved := FileAccess.get_file_as_string(PATH)
    var test = SelfTest.start(self)
    if not _check(test.legs == [[10, true], [10, false], [1, true], [1, false]], "The hardest and the simplest stage belong to the round"): return
    test.legs = [[1, true], [1, false], [4, true], [10, false]]
    test.leg_time = 7.0
    test.captain_time = 3.0
    var met := []
    var limit := Time.get_ticks_msec() + 90000
    while test.report == "" and Time.get_ticks_msec() < limit:
        await process_frame
        for captain in get_nodes_in_group("captains"):
            if captain.aware and test._at not in met:
                met.append(test._at)
    if not _check(met.size() == 4, "The round must meet the captains: %s" % [met]): return
    if not _check(test.results.size() == 4, "The round did not end: %d legs" % test.results.size()): return
    for leg: Dictionary in test.results:
        print(leg)
        if not _check(leg["reached"] > 12.0 and leg["fps"] > 0.0 and leg["worst"] >= leg["p95"], "Nothing was played: %s" % [leg]): return
    for i in range(5): await process_frame
    if not _check(current_scene != null and current_scene.scene_file_path == "res://scenes/title.tscn", "The menu did not come back"): return
    if not _check(Progress.visit.is_empty() and FileAccess.get_file_as_string(PATH) == saved and Progress.unlocked_stage() == 1, "The save was touched"): return
    if not _check(test.report.count("FPS") == 5 and FileAccess.get_file_as_string("user://selftest.txt") == test.report, "Wrong report: "+test.report): return
    test.find_child("Close", true, false).pressed.emit()
    await process_frame
    await process_frame
    if not _check(not is_instance_valid(test), "The report cannot be closed"): return
    print("SELF_TEST_SMOKE_OK: plays by itself in both views, reports and saves nothing")
    quit(0)
