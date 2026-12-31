extends RefCounted
# Kept games on the phone itself. Slot 0 is the save the game writes on its own;
# the others are copies made by hand, each with the date and time it was made.

const Progress = preload("res://scripts/progress.gd")

const SLOTS := 3
const OWN := ["language", "sound"] # Belong to the phone, not to the kept game.

static func path(slot: int) -> String:
    return Progress.SAVE_PATH if slot == 0 else "user://antiknight_save_%d.cfg" % slot

# What a slot holds, or {} for an empty or unreadable one.
static func info(slot: int) -> Dictionary:
    var file := _open(slot)
    if file == null:
        return {}
    var state := Progress.parse(file)
    var stars := 0
    var lilies := 0
    for index in range(Progress.STAGES):
        stars += Progress.star_count(state["stars"][index])
        lilies += Progress.star_count(state["lilies"][index] & 7) + Progress.star_count(state["lilies"][index] >> 3)
    return {
        "time": _time_text(file.get_value(Progress.SECTION, "saved_at", ""), path(slot)),
        "stage": state["unlocked_stage"], "level": state["difficulty"], "stars": stars, "lilies": lilies,
    }

# Copies the running game into a slot, over whatever was there.
static func keep(slot: int) -> bool:
    var file := _open(0)
    if slot < 1 or slot > SLOTS or file == null or not Progress.visit.is_empty():
        return false
    return Progress.write(file, path(slot))

# Goes on from a kept game. The slot itself stays as it is.
static func restore(slot: int) -> bool:
    var file := _open(slot)
    if slot < 1 or slot > SLOTS or file == null or not Progress.visit.is_empty():
        return false
    var now := _open(0)
    for key: String in OWN:
        if now != null and now.has_section_key(Progress.SECTION, key):
            file.set_value(Progress.SECTION, key, now.get_value(Progress.SECTION, key))
        elif file.has_section_key(Progress.SECTION, key):
            file.erase_section_key(Progress.SECTION, key)
    return Progress.write(file, path(0))

static func _open(slot: int) -> ConfigFile:
    var file := ConfigFile.new()
    if file.load(path(slot)) != OK or not file.has_section(Progress.SECTION):
        return null
    return file

# "2026-12-31 05:20:09" becomes "2026. 12. 31.  05:20". Saves from before the
# stamp fall back on the date of the file.
static func _time_text(stamp: Variant, from: String) -> String:
    var date := {}
    if stamp is String and stamp.length() == 19:
        date = Time.get_datetime_dict_from_datetime_string(stamp, false)
    if date.is_empty() or date["year"] < 2020:
        var shift: int = Time.get_time_zone_from_system()["bias"] * 60
        date = Time.get_datetime_dict_from_unix_time(int(FileAccess.get_modified_time(from)) + shift)
    return "%d. %02d. %02d.  %02d:%02d" % [date["year"], date["month"], date["day"], date["hour"], date["minute"]]
