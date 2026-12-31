extends SceneTree
# The smithy: points from lilies and missions, prices, the refund, broken saves,
# what the steps give the hero, nothing on the daily course, and the page.

const Progress = preload("res://scripts/progress.gd")
const Upgrades = preload("res://scripts/upgrades.gd")
const Daily = preload("res://scripts/daily.gd")
const SaveSlots = preload("res://scripts/save_slots.gd")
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

func _rich(extra := {}) -> void:
    var values := {"unlocked_stage": 10, "difficulty": 0, "lilies": [31, 31, 31, 31, 31, 31, 31, 31, 31, 31], "missions": [7, 7, 7, 7, 7, 7, 7, 7, 7, 7]}
    values.merge(extra)
    _write(values)

func _verify() -> void:
    root.size = Vector2i(1280, 720)
    if not _rules(): return
    if not await _hero(): return
    if not await _page(): return
    Daily.stop()
    DirAccess.remove_absolute(PATH)
    print("UPGRADES_SMOKE_OK: points, prices, refund, broken saves, the hero, the page")
    quit(0)

func _rules() -> bool:
    _write({"lilies": [7, 1], "missions": [3]})
    if not _check(Progress.points() == 3 + 1 + 4 and Progress.upgrades() == [0, 0, 0, 0], "Points of an old save: %d" % Progress.points()): return false
    if not _check(Progress.buy(0) and Progress.upgrades() == [1, 0, 0, 0] and Progress.points() == 4, "The first step"): return false
    if not _check(not Progress.buy(0) and Progress.buy(1) and not Progress.buy(2) and Progress.points() == 0, "Bought without points"): return false
    if not _check(Progress.total_lilies() == 4 and Progress.cape() == 0, "The lilies were spent"): return false
    if not _check(Progress.refund() and Progress.points() == 8 and Progress.upgrades() == [0, 0, 0, 0], "The refund"): return false
    _write({"lilies": [7], "upgrades": [3, 0, 0, 0]})
    if not _check(Progress.upgrades() == [0, 0, 0, 0] and Progress.points() == 3, "More spent than earned"): return false
    _rich({"upgrades": [9, -1, "x"]})
    if not _check(Progress.upgrades() == [0, 0, 0, 0], "A broken list"): return false
    _rich({"upgrades": "x"})
    if not _check(Progress.upgrades() == [0, 0, 0, 0] and Progress.points() == Progress.total_lilies() + 60, "A broken value"): return false
    for index in range(4):
        for step in range(3):
            if not _check(Progress.buy(index) == (Progress.upgrades()[index] == step + 1), "Buying says wrong"): return false
    var levels := Progress.upgrades()
    var left := Progress.points()
    if not _check(left >= 0 and Progress.spent(levels) + left == Progress.total_lilies() + 60, "Points do not add up: %s %d" % [levels, left]): return false
    # A manual save slot carries them.
    SaveSlots.keep(1)
    Progress.refund()
    SaveSlots.restore(1)
    var same := Progress.upgrades() == levels and Progress.missions(10) == 7
    DirAccess.remove_absolute(SaveSlots.path(1))
    return _check(same, "A save slot lost the smithy")

func _hero_of(levels: Array) -> Array:
    _rich({"upgrades": levels})
    var stage = load("res://scenes/stage2.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    await physics_frame
    var player = stage.player
    var values := [player.attack_damage, player.max_hp, player.hp, player.block_share, player.heal_amount, int(stage.hp_bar.max_value)]
    stage.queue_free()
    await process_frame
    return values

func _hero() -> bool:
    var plain := await _hero_of([0, 0, 0, 0])
    if not _check(plain == [30, 170, 170, 0.28, 40, 170], "The hero without upgrades: %s" % [plain]): return false
    var two := await _hero_of([2, 2, 0, 0])
    if not _check(two[0] == 35 and two[1] == 197 and two[2] == 197 and two[5] == 197, "Two steps: %s" % [two]): return false
    var full := await _hero_of([3, 3, 3, 3])
    if not _check(full[0] == 37 and full[1] == 211 and is_equal_approx(full[3], 0.16) and full[4] == 58, "Three steps: %s" % [full]): return false
    Daily.start()
    var daily := await _hero_of([3, 3, 3, 3])
    Daily.stop()
    return _check(daily[0] == 30 and daily[3] == 0.28 and daily[4] == 40 and daily[1] == daily[5] and daily[1] <= 170, "The daily course uses upgrades: %s" % [daily])

func _page() -> bool:
    _write({"unlocked_stage": 2, "difficulty": 0, "lilies": [31, 7]})
    var title = load("res://scenes/title.tscn").instantiate()
    root.add_child(title)
    await process_frame
    for size: Vector2i in [Vector2i(1280, 720), Vector2i(720, 1280)]:
        root.size = size
        root.content_scale_size = size
        title.smithy_button.pressed.emit()
        await process_frame
        await process_frame
        var page: Control = title.smithy
        var area := page.get_global_rect().grow(1.0)
        var parts: Array = page.find_children("Card*", "Panel", false, false)
        parts.append_array([page.get_node("Back"), page.get_node("Refund")])
        for part: Control in parts:
            if not _check(area.encloses(part.get_global_rect()), "%s leaves a %s page" % [part.name, size]): return false
        for first: Control in parts:
            for second: Control in parts:
                if first != second and not _check(not first.get_global_rect().grow(-2.0).intersects(second.get_global_rect().grow(-2.0)), "%s covers %s at %s" % [first.name, second.name, size]): return false
        var buy: Button = page.get_node("Card0/Buy")
        if not _check(not buy.disabled and page.get_node("Card0/Pip0") != null, "Nothing can be bought"): return false
        buy.pressed.emit()
        if not _check(Progress.upgrades() == [1, 0, 0, 0] and buy.disabled, "Buying from the page"): return false
        page.get_node("Refund").pressed.emit()
        if not _check(Progress.upgrades() == [0, 0, 0, 0], "Refunding from the page"): return false
        page.get_node("Back").pressed.emit()
        await process_frame
        if not _check(title.smithy == null, "The page stayed"): return false
    title.queue_free()
    await process_frame
    return true
