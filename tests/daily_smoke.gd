extends SceneTree
# The daily challenge: the date alone makes the course, the streak follows the
# calendar, broken saves load, and the pages fit lying down and upright.

const Progress = preload("res://scripts/progress.gd")
const Daily = preload("res://scripts/daily.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
const StageOne = preload("res://scripts/side_stage_one.gd")
const WorldStage = preload("res://scripts/side_world_stage.gd")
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
    if not _calendar() or not _streak() or not _broken(): return
    if not await _course(): return
    if not await _pages(): return
    Daily.stop()
    DirAccess.remove_absolute(PATH)
    print("DAILY_SMOKE_OK: calendar, streak, broken saves, same course twice, badge at the goal, pages lying down and upright")
    quit(0)

func _write(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value("progress", key, values[key])
    file.save(PATH)

func _calendar() -> bool:
    var months := [[20261231, 20270101], [20280228, 20280229], [20280229, 20280301], [20270228, 20270301], [20260430, 20260501]]
    for pair in months:
        if not _check(Daily.index_of(pair[1]) - Daily.index_of(pair[0]) == 1, "Not neighbours: %s" % [pair]): return false
    var seen := {}
    for day in range(20270101, 20270116):
        seen[Daily.stage_of(day)] = true
    if not _check(seen.size() == 15, "Fifteen days must bring fifteen stages: %s" % [seen.keys()]): return false
    for bad in [0, -5, 5, 20261301, 20260100, 20260132, 999999999999]:
        if not _check(Daily.valid(bad) == 0, "Taken for a date: %d" % bad): return false
    return _check(Daily.valid(20261231) == 20261231 and Daily.text(20270105) == "2027. 01. 05." and Daily.valid(Daily.today()) > 0, "The date is wrong")

func _streak() -> bool:
    _write({"unlocked_stage": 3, "later": "kept"})
    var first := Progress.record_daily(20261230, 0, 80.0)
    if not _check(first["badge"] and first["streak"] == 1 and first["badges"] == 1 and first["record"] and first["best"] == 80.0, "First day: %s" % first): return false
    var again := Progress.record_daily(20261230, 0, 90.0)
    if not _check(not again["badge"] and again["badges"] == 1 and not again["record"] and again["best"] == 80.0, "A slower second run: %s" % again): return false
    var faster := Progress.record_daily(20261230, 0, 70.0)
    if not _check(faster["record"] and faster["best"] == 70.0 and faster["streak"] == 1, "A faster run: %s" % faster): return false
    Progress.record_daily(20261231, 1, 60.0)
    var third := Progress.record_daily(20270101, 1, 60.0)
    if not _check(third["streak"] == 3 and third["badges"] == 3, "Three days in a row: %s" % third): return false
    var next := Progress.daily(20270102, 1)
    if not _check(not next["done"] and next["streak"] == 3 and next["best"] == 0.0, "The morning after: %s" % next): return false
    var missed := Progress.daily(20270103, 1)
    if not _check(not missed["done"] and missed["streak"] == 0 and missed["badges"] == 3, "A missed day: %s" % missed): return false
    if not _check(Progress.daily(20270101, 1)["done"], "The day is not done"): return false
    # One day back is a time zone: nothing is won twice. Far back is a wrong clock.
    var west := Progress.record_daily(20261231, 1, 50.0)
    if not _check(not west["badge"] and west["badges"] == 3, "A day back: %s" % west): return false
    var late := Progress.record_daily(20270110, 1, 50.0)
    if not _check(late["badge"] and late["streak"] == 1 and late["badges"] == 4, "After a gap: %s" % late): return false
    Progress.record_daily(20350101, 1, 50.0)
    var back := Progress.record_daily(20270111, 1, 50.0)
    if not _check(back["badge"] and back["streak"] == 1, "A wrong clock must not end the badges: %s" % back): return false
    var file := ConfigFile.new()
    file.load(PATH)
    return _check(Progress.unlocked_stage() == 3 and Progress.total_stars() == 2 and file.get_value("progress", "later") == "kept", "The daily run changed the journey")

func _broken() -> bool:
    for bad in ["text", 5, -3, true, [], {}, ["x"], NAN, INF, [[INF, -2.0], "a"], 1e30]:
        _write({"daily_last_date": bad, "daily_streak": bad, "daily_badges": bad, "daily_times": bad, "daily_best": bad, "best_scores": bad})
        var state := Progress.daily(20270101, 2)
        if not _check(not state["done"] and state["streak"] == 0 and state["badges"] >= 0 and state["best"] == 0.0 and state["stage_best"] == 0.0, "Broken value %s: %s" % [bad, state]): return false
        var run := Progress.record_daily(20270101, 2, 40.0)
        if not _check(run["badge"] and run["streak"] == 1 and run["best"] == 40.0, "No daily run after %s: %s" % [bad, run]): return false
        if not _check(Progress.record_score(3, 1, 500)["score_record"], "No score after %s" % [bad]): return false
    return true

func _path(number: int) -> String:
    return "res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number

func _open(number: int) -> Node:
    var stage = load(_path(number)).instantiate()
    root.add_child(stage)
    await process_frame
    await physics_frame
    return stage

func _close(node: Node) -> void:
    node.queue_free()
    await process_frame
    await process_frame

# Stage 1 and one of the others, both closed to this save.
func _course() -> bool:
    for wanted in [1, 6]:
        _write({"unlocked_stage": 1, "difficulty": 0})
        var day := 20270101
        while Daily.stage_of(day) != wanted:
            day += 1
        var laid := []
        for turn in range(2):
            # What an ordinary run left behind must not matter.
            StageGenerator.keep_course(turn == 1)
            StageOne.course_seed = 5
            WorldStage.course_seed = 5
            var number := Daily.start(day)
            var stage = await _open(number)
            laid.append(var_to_str(StageOne.course if number == 1 else WorldStage.course).hash())
            if not _check(stage.objective_label.text.contains(Daily.text(day)), "The date is not on the plate: " + stage.objective_label.text): return false
            CaptainFall.now(self)
            stage._on_goal_body_entered(stage.player)
            stage._on_goal_body_entered(stage.player)
            await process_frame
            var kept := Progress.daily(day, 0)
            if not _check(stage.ended and kept["done"] and kept["badges"] == 1, "No badge on stage %d: %s" % [number, kept]): return false
            if not _check(Progress.unlocked_stage() == 1 and Progress.total_stars() == 0 and not stage.next_button.visible, "The daily run opened a stage"): return false
            var card = stage.result_screen
            if not _check(card != null and card._medal.won and card.panel.has_node("Streak") and card.panel.has_node("Score"), "No daily summary on stage %d" % number): return false
            await _close(stage)
        if not _check(laid[0] == laid[1], "Stage %d differs within a day" % wanted): return false
        var other := day + 15 if day + 15 <= 20270131 else day - 15
        if not _check(Daily.stage_of(other) == wanted, "Fifteen days later is another stage"): return false
        Daily.start(other)
        var later = await _open(wanted)
        if not _check(var_to_str(StageOne.course if wanted == 1 else WorldStage.course).hash() != laid[0], "Stage %d is the same ten days later" % wanted): return false
        await _close(later)
    return true

func _inside(node: Control, area: Rect2) -> bool:
    if node is Label and node.is_visible_in_tree():
        var text := Rect2(node.global_position, node.get_minimum_size())
        if not _check(area.grow(1).encloses(text), "Out of the card: %s %s in %s" % [node.name, text, area]): return false
    for child in node.get_children():
        if child is Control and not _inside(child, area): return false
    return true

func _pages() -> bool:
    var day := Daily.today()
    for done in [false, true]:
        _write({"unlocked_stage": 1, "difficulty": 0})
        if done:
            Progress.record_daily(day, 0, 83.4)
        for locale in ["hu", "en"]:
            TranslationServer.set_locale(locale)
            for area in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(720, 1280), Vector2i(720, 1560)]:
                root.size = area
                Daily.start(day)
                var title = load("res://scenes/title.tscn").instantiate()
                root.add_child(title)
                await process_frame
                await process_frame
                if not _check(not Daily.active, "The menu must end the daily run"): return false
                var screen: Rect2 = title.get_viewport_rect()
                var buttons := [title._play, title._stages, title.journal_button, title.daily_button, title.difficulty_button]
                for button: Button in buttons:
                    if not _check(screen.encloses(button.get_global_rect()), "Menu button off the screen: %s" % button.name): return false
                    for other: Button in buttons:
                        if not _check(button == other or not button.get_global_rect().intersects(other.get_global_rect()), "Menu buttons overlap: %s %s" % [button.name, other.name]): return false
                title.daily_button.pressed.emit()
                await process_frame
                var page = title.daily_page
                var card: Control = page.get_node("Card")
                var start: Button = page.start_button
                if not _check(screen.encloses(card.get_global_rect()) and screen.encloses(start.get_global_rect()) and not card.get_global_rect().intersects(start.get_global_rect()), "The daily page does not fit %s: %s %s" % [area, card.get_global_rect(), start.get_global_rect()]): return false
                if not _inside(card, card.get_global_rect()): return false
                if not _check(card.get_node("Medal").won == done and card.get_node("Badges").text == ("1" if done else "0"), "The badge is wrong"): return false
                page.back_pressed.emit()
                await process_frame
                if not _check(title.daily_page == null, "The daily page stays open"): return false
                await _close(title)
    return true
