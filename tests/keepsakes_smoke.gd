extends SceneTree
# Lilies and journal pages: on every stage and difficulty, each in a place of its
# own, kept for good once taken, and never lost to an old or broken save.

const Progress = preload("res://scripts/progress.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Journal = preload("res://scripts/journal.gd")
const PATH := "user://reverse_platformer_progress.cfg"

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    if not _saves() or not _words(): return
    for number in range(1, 16):
        for level in ([0,1,2] if number in [1,2,10] else [number % 3]):
            if not await _laid(number, level): return
    if not await _taken(): return
    if not await _journal(): return
    DirAccess.remove_absolute(PATH)
    print("KEEPSAKES_SMOKE_OK: 3, 4 or 5 lilies and a page on ten stages, taken once, capes at %s, ten pages in both languages" % [Progress.CAPE_AT])
    quit(0)

func _write(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value("progress", key, values[key])
    file.save(PATH)

func _saves() -> bool:
    _write({"unlocked_stage":4})
    if not _check(Progress.total_lilies() == 0 and Progress.cape() == 0 and Progress.pages().is_empty(), "An old save must start without keepsakes"): return false
    _write({"lilies":[3,"x",-1,99,null], "pages":[4,"7",44,4,1]})
    if not _check(Progress.read()["lilies"].size() == 15 and Progress.read()["lilies"].all(func(mask): return mask >= 0 and mask < 32), "A broken lily list must be tidied: %s" % [Progress.read()["lilies"]]): return false
    if not _check(Progress.pages() == [1,4], "A broken page list must be tidied: %s" % [Progress.pages()]): return false
    _write({"lilies":7, "pages":"all"})
    if not _check(Progress.total_lilies() == 0 and Progress.pages().is_empty(), "Broken keepsakes must read as none"): return false
    _write({"unlocked_stage":4, "later":"kept"})
    for index in range(20):
        if not _check(Progress.cape() == (1 if index >= 10 else 0), "Wrong cape at %d lilies" % index): return false
        Progress.keep(index/5+1, "lily", index % 5)
        Progress.keep(index/5+1, "lily", index % 5)
    Progress.keep(3, "page", 0)
    Progress.keep(3, "page", 0)
    if not _check(Progress.total_lilies() == 20 and Progress.cape() == 2 and Progress.pages() == [3], "Each keepsake must count once"): return false
    var file := ConfigFile.new()
    file.load(PATH)
    return _check(file.get_value("progress", "later") == "kept" and Progress.read()["unlocked_stage"] == 4, "Keepsakes must leave the rest of the save alone")

func _words() -> bool:
    for page: Array in Journal.PAGES:
        for text: String in page:
            var other := str(TranslationServer.get_translation_object("en").get_message(text))
            if not _check(not other.is_empty() and other != text, "Not translated: %s" % text.left(40)): return false
    return _check(Journal.PAGES.size() == 15, "The journal must have fifteen pages")

func _open(number: int) -> Node3D:
    var stage: Node3D = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    for enemy in get_nodes_in_group("enemies"): enemy.process_mode = Node.PROCESS_MODE_DISABLED
    return stage

func _close(stage: Node3D) -> void:
    stage.queue_free()
    paused = false
    await process_frame
    await process_frame

func _laid(number: int, level: int) -> bool:
    _write({"unlocked_stage":10, "difficulty":level, "open_level":2})
    var stage: Node3D = await _open(number)
    var tag := " (stage %d, level %d)" % [number, level]
    var items := get_nodes_in_group("keepsakes")
    var lilies := items.filter(func(item): return item.kind == "lily")
    var slots := lilies.map(func(item): return item.slot)
    slots.sort()
    if not _check(slots == range(Progress.lily_count(level)) and items.size() == slots.size()+1, "Wrong keepsakes: %s" % [slots]+tag): return false
    if not _check(items.filter(func(item): return item.upper).size() >= 2, "Most keepsakes belong on the second route"+tag): return false
    var others := items+get_nodes_in_group("pickups")+get_nodes_in_group("upper_pickups")
    for item in items:
        if not _check(item.position.z > 6.0 and item.position.z < stage.goal.position.z, "A keepsake out of reach at %s" % item.position+tag): return false
        for other in others:
            if not _check(other == item or other.global_position.distance_to(item.global_position) > 1.8, "Two items in one place at %s" % item.global_position+tag): return false
    await _close(stage)
    return true

func _taken() -> bool:
    _write({"unlocked_stage":10, "difficulty":0, "lilies":[1,31,7]})
    var stage: Node3D = await _open(1)
    var player: CharacterBody3D = stage.player
    for side: bool in [true,false]:
        player.get_node("CameraPivot").set_view(side)
        for item in get_nodes_in_group("keepsakes"):
            if item.kind == ("page" if side else "lily"):
                player.global_position = item.global_position+Vector3(0,-0.3,0)
                player.velocity = Vector3.ZERO
                player.reset_physics_interpolation()
                for i in range(6): await physics_frame
    if not _check(Progress.pages() == [1], "The page was not taken"): return false
    if not _check(Progress.read()["lilies"][0] == 7 and Progress.total_lilies() == 11, "The lilies were not taken: %s" % [Progress.read()["lilies"]]): return false
    if not _check(stage.new_cape == 1, "The tenth lily must bring the black cape"): return false
    await _close(stage)
    stage = await _open(1)
    var left := get_nodes_in_group("keepsakes")
    if not _check(left.size() == 3 and left.all(func(item): return item.had and item.body_entered.get_connections().is_empty()), "What was taken must only leave its shade"): return false
    await _close(stage)
    return true

func _journal() -> bool:
    for size: Vector2i in [Vector2i(1280,720), Vector2i(720,1280), Vector2i(2400,1080)]:
        root.size = size
        _write({"pages":range(1,16)})
        var menu: Control = load("res://scenes/title.tscn").instantiate()
        root.add_child(menu)
        for i in range(3): await process_frame
        menu.journal_button.pressed.emit()
        for number in range(1, 16):
            menu.journal.show_page(number)
            for i in range(2): await process_frame
            var text: Label = menu.journal._text
            var view := root.get_visible_rect()
            if not _check(view.grow(1).encloses(text.get_global_rect()), "Page %d hangs off the screen at %s" % [number, size]): return false
            if not _check(text.get_line_count() <= text.get_visible_line_count(), "Page %d is cut off at %s" % [number, size]): return false
        menu.queue_free()
        await process_frame
    return true
