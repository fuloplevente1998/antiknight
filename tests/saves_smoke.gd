extends SceneTree
# Kept games: the date and time on every save, copying into a slot and back, no
# loss from a single tap or a broken file, and the page fits every screen.

const Progress = preload("res://scripts/progress.gd")
const Slots = preload("res://scripts/save_slots.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    _clear()
    if not _slots() or not _broken(): return
    if not await _page(): return
    _clear()
    print("SAVES_SMOKE_OK: stamped saves, three slots, broken and old files, page on four screens in two languages")
    quit(0)

func _clear() -> void:
    for slot in range(Slots.SLOTS + 1):
        for ending in ["", ".new"]:
            DirAccess.remove_absolute(Slots.path(slot) + ending)

func _write(slot: int, values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value(Progress.SECTION, key, values[key])
    file.save(Slots.path(slot))

func _slots() -> bool:
    if not _check(Slots.info(0).is_empty() and not Slots.keep(1) and not Slots.restore(1), "An empty phone has nothing to keep or bring back"): return false
    # A save from before the stamp still has a date: that of its file.
    _write(0, {"unlocked_stage": 4, "difficulty": 0, "language": "hu"})
    var now := Time.get_datetime_dict_from_system()
    var today := "%d. %02d. %02d." % [now["year"], now["month"], now["day"]]
    if not _check(Slots.info(0)["time"].begins_with(today) and Slots.info(0)["stage"] == 4, "An old save without a stamp: %s" % Slots.info(0)): return false
    Progress.set_difficulty(0)
    var file := ConfigFile.new()
    file.load(Slots.path(0))
    var stamp: String = file.get_value(Progress.SECTION, "saved_at", "")
    if not _check(stamp.length() == 19 and absi(Time.get_unix_time_from_datetime_string(stamp) - Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system())) < 5, "The save is not stamped: %s" % stamp): return false
    if not _check(not FileAccess.file_exists(Slots.path(0) + ".new"), "A half save was left behind"): return false
    if not _check(Slots.keep(1) and Slots.info(1)["stage"] == 4 and Slots.info(2).is_empty(), "Keeping a game"): return false
    if not _check(not Slots.keep(0) and not Slots.keep(4) and not Slots.restore(0), "Only the three slots can be written"): return false
    # He goes on, then wants the kept one back. The phone's settings stay.
    _write(0, {"unlocked_stage": 7, "difficulty": 0, "language": "en", "sound": false, "saved_at": "2026-03-05 07:08:09"})
    if not _check(Slots.info(0)["time"] == "2026. 03. 05.  07:08", "The date reads wrong: %s" % Slots.info(0)["time"]): return false
    if not _check(Slots.restore(1) and Progress.unlocked_stage() == 4, "The kept game did not come back"): return false
    if not _check(Progress.language() == "en" and not Progress.read()["sound"], "Loading a game changed the phone's settings"): return false
    if not _check(Slots.info(1)["stage"] == 4, "Loading emptied the slot"): return false
    # The self test must never touch a kept game.
    Progress.visit = {"unlocked_stage": 10}
    var untouched := not Slots.keep(1) and not Slots.restore(1)
    Progress.visit = {}
    return _check(untouched and Slots.info(1)["stage"] == 4, "The self test wrote a kept game")

func _broken() -> bool:
    var file := FileAccess.open(Slots.path(2), FileAccess.WRITE)
    file.store_string("not a save at all")
    file.close()
    if not _check(Slots.info(2).is_empty() and not Slots.restore(2) and Progress.unlocked_stage() == 4, "A broken slot must read as empty"): return false
    _write(3, {"unlocked_stage": 5, "saved_at": "2026-99-99 xx:yy:zz"})
    if not _check(Slots.info(3)["stage"] == 5, "A broken stamp must not cost the game"): return false
    _write(3, {"unlocked_stage": 5, "saved_at": 12})
    return _check(Slots.info(3)["time"].length() == 20, "A stamp of the wrong kind: %s" % Slots.info(3)["time"])

func _inside(node: Control, frame: Rect2) -> bool:
    for child in node.get_children():
        if child is Control and child.visible:
            var place: Rect2 = child.get_global_rect()
            if child is Label:
                place.size = place.size.max(child.get_minimum_size())
            if not _check(frame.grow(0.5).encloses(place), "%s sticks out: %s of %s" % [child.name, place, frame]): return false
    return true

func _apart(controls: Array) -> bool:
    for one: Control in controls:
        for other: Control in controls:
            if not _check(one == other or not one.get_global_rect().intersects(other.get_global_rect()), "%s covers %s" % [one.name, other.name]): return false
    return true

func _page() -> bool:
    for locale in ["hu", "en"]:
        for area in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(720, 1280), Vector2i(720, 1560)]:
            _clear()
            _write(0, {"unlocked_stage": 10, "difficulty": 0, "language": locale, "stars": [7, 7, 7, 7, 7, 7, 7, 7, 7, 7], "lilies": [31, 31, 31, 31, 31, 31, 31, 31, 31, 31]})
            root.size = area
            var title = load("res://scenes/title.tscn").instantiate()
            root.add_child(title)
            await process_frame
            await process_frame
            var screen: Rect2 = title.get_viewport_rect()
            var buttons := [title._star_total, title.save_button, title.language_button, title.sound_button, title._title, title._play, title._stages, title.journal_button, title.daily_button, title.difficulty_button]
            for button: Control in buttons:
                if not _check(screen.encloses(button.get_global_rect()), "%s is off the screen" % button.name): return false
            if title._self_test:
                buttons.append(title._self_test)
            if not _apart(buttons): return false
            title.save_button.pressed.emit()
            await process_frame
            var page = title.save_page
            var keep: Button = page.rows[1].get_node("Keep")
            var back: Button = page.rows[1].get_node("Restore")
            if not _check(back.disabled and not keep.disabled, "An empty slot can only be written"): return false
            keep.pressed.emit()
            if not _check(Slots.info(1).get("stage", 0) == 10 and not back.disabled, "One tap keeps the game in an empty slot"): return false
            await process_frame
            for row: Panel in page.rows:
                if not _check(screen.encloses(row.get_global_rect()), "%s does not fit %s: %s" % [row.name, area, row.get_global_rect()]): return false
                if not _inside(row, row.get_global_rect()) or not _apart(row.get_children().filter(func(child): return child.visible)): return false
            if not _apart(page.rows + [page._hint, page._back]) or not _check(screen.encloses(page._hint.get_global_rect()), "The hint is off the screen"): return false
            # Over a kept game, and back to one: only on the second tap.
            _write(0, {"unlocked_stage": 2, "difficulty": 0, "language": locale})
            keep.pressed.emit()
            if not _check(Slots.info(1)["stage"] == 10, "A single tap wrote over a kept game"): return false
            back.pressed.emit()
            if not _check(Progress.unlocked_stage() == 2, "A single tap dropped the running game"): return false
            keep.pressed.emit()
            if not _check(Slots.info(1)["stage"] == 10, "Taps on two buttons counted as one answer"): return false
            back.pressed.emit()
            back.pressed.emit()
            await process_frame
            await process_frame
            if not _check(Progress.unlocked_stage() == 10 and title.save_page == null and title.unlocked_stage == 10, "The kept game did not come back to the menu"): return false
            if not _check("10" in title._play.text, "The menu still offers the old stage: %s" % title._play.text): return false
            title.save_button.pressed.emit()
            await process_frame
            title.save_page.back_pressed.emit()
            await process_frame
            if not _check(title.save_page == null, "The page stays open"): return false
            root.remove_child(title)
            title.free()
            await process_frame
    return true
