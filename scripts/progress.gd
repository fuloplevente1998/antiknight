extends RefCounted
# The save file and the star rules, in one place. Every new key has a default, so
# old saves load as they are and a broken value falls back instead of failing.

const SideCourse = preload("res://scripts/side_course.gd")
const SideWorlds = preload("res://scripts/side_worlds.gd")

const SAVE_PATH := "user://reverse_platformer_progress.cfg"
const SECTION := "progress"
const STAGES := 10
const LEVELS := 3

# Bits of a stage's star mask.
const STAR_FINISH := 1
const STAR_GUARDS := 2
const STAR_MASTER := 4 # Par time and an unhurt run, not necessarily the same run.

# Temporary: par is the course length at 2.5 m/s, scaled by difficulty.
# To be tuned after trying it on a phone.
const PAR_SPEED := 2.5
const PAR_SCALE := [1.25, 1.0, 0.9] # Easy, normal, hard.

static func length(number: int, level: int) -> float:
    return SideCourse.ENDS[level] if number == 1 else SideWorlds.end_z(number, level)

static func par_time(number: int, level: int) -> float:
    return snappedf(length(number, level) / PAR_SPEED * PAR_SCALE[level], 0.1)

# The whole save, cleaned: per stage arrays are indexed by stage - 1, and
# best_times[stage - 1][level] is 0.0 until that level was finished.
static func read() -> Dictionary:
    return _parse(_open())

static func unlocked_stage() -> int:
    return read()["unlocked_stage"]

static func difficulty() -> int:
    return read()["difficulty"]

static func stars(number: int) -> int:
    return read()["stars"][number - 1]

static func star_count(mask: int) -> int:
    return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)

static func total_stars() -> int:
    var total := 0
    for mask: int in read()["stars"]:
        total += star_count(mask)
    return total

static func unlock(number: int) -> bool:
    var file := _open()
    file.set_value(SECTION, "unlocked_stage", clampi(maxi(_parse(file)["unlocked_stage"], number), 1, STAGES))
    return file.save(SAVE_PATH) == OK

static func sound() -> bool:
    return read()["sound"]

static func set_sound(on: bool) -> bool:
    var file := _open()
    file.set_value(SECTION, "sound", on)
    return file.save(SAVE_PATH) == OK

static func set_difficulty(level: int) -> bool:
    var file := _open()
    file.set_value(SECTION, "difficulty", clampi(level, 0, LEVELS - 1))
    return file.save(SAVE_PATH) == OK

# "hu" or "en" once the player picked one; "" follows the phone (or --language).
static func language() -> String:
    var value = _open().get_value(SECTION, "language", "")
    return value if value is String and value in ["hu", "en"] else ""

static func set_language(code: String) -> bool:
    var file := _open()
    file.set_value(SECTION, "language", code)
    return file.save(SAVE_PATH) == OK

# Adds a finished run to `state` (as returned by read) and reports on it.
# Nothing earned is ever taken back and a best time only gets shorter.
static func apply_run(state: Dictionary, number: int, level: int, seconds: float, defeated: int, total: int, hurt: bool) -> Dictionary:
    var index := number - 1
    var time := floorf(seconds * 10.0 + 0.001) / 10.0 # Judged as shown: in tenths.
    var par := par_time(number, level)
    var before: int = state["stars"][index]
    state["star3_time"][index] = state["star3_time"][index] or time <= par + 0.001
    state["star3_flawless"][index] = state["star3_flawless"][index] or not hurt
    var mask := before | STAR_FINISH
    if defeated >= total:
        mask |= STAR_GUARDS
    if state["star3_time"][index] and state["star3_flawless"][index]:
        mask |= STAR_MASTER
    state["stars"][index] = mask
    var best: float = state["best_times"][index][level]
    var record := time > 0.0 and (best <= 0.0 or time < best)
    if record:
        best = time
        state["best_times"][index][level] = best
    return {
        "stage": number, "level": level, "time": time, "par": par,
        "best": best, "record": record, "defeated": defeated, "total": total, "hurt": hurt,
        "stars": mask, "new_stars": mask & ~before,
        "time_done": state["star3_time"][index], "flawless_done": state["star3_flawless"][index],
    }

static func record_run(number: int, level: int, seconds: float, defeated: int, total: int, hurt: bool) -> Dictionary:
    var file := _open()
    var state := _parse(file)
    var result := apply_run(state, number, level, seconds, defeated, total, hurt)
    for key in ["stars", "star3_time", "star3_flawless", "best_times"]:
        file.set_value(SECTION, key, state[key])
    if file.save(SAVE_PATH) != OK:
        push_error("Unable to save the stage result")
    return result

static func _open() -> ConfigFile:
    var file := ConfigFile.new()
    file.load(SAVE_PATH) # A missing or unreadable file is an empty one.
    return file

static func _parse(file: ConfigFile) -> Dictionary:
    var state := {
        "unlocked_stage": clampi(int(_number(file.get_value(SECTION, "unlocked_stage", 1), 1)), 1, STAGES),
        "difficulty": clampi(int(_number(file.get_value(SECTION, "difficulty", 1), 1)), 0, LEVELS - 1),
        "sound": not (file.get_value(SECTION, "sound", true) is bool) or file.get_value(SECTION, "sound", true),
        "stars": [], "star3_time": [], "star3_flawless": [], "best_times": [],
    }
    var masks = file.get_value(SECTION, "stars", [])
    var quick = file.get_value(SECTION, "star3_time", [])
    var unhurt = file.get_value(SECTION, "star3_flawless", [])
    var times = file.get_value(SECTION, "best_times", [])
    for index in range(STAGES):
        var mask = _item(masks, index)
        mask = mask & 7 if mask is int else 0
        # Saves from before the stars: an unlocked stage proves the one before it.
        state["stars"].append(mask | STAR_FINISH if index + 1 < state["unlocked_stage"] else mask)
        var flag = _item(quick, index)
        state["star3_time"].append(flag if flag is bool else false)
        flag = _item(unhurt, index)
        state["star3_flawless"].append(flag if flag is bool else false)
        var row = _item(times, index)
        var best := []
        for level in range(LEVELS):
            best.append(maxf(0.0, _number(_item(row, level), 0.0)))
        state["best_times"].append(best)
    return state

static func _item(list: Variant, index: int) -> Variant:
    return list[index] if list is Array and index < list.size() else null

static func _number(value: Variant, fallback: float) -> float:
    if (value is int or value is float) and is_finite(value):
        return value
    return fallback
