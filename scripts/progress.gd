extends RefCounted
# The save file and the star rules, in one place. Every new key has a default, so
# old saves load as they are and a broken value falls back instead of failing.

const SideCourse = preload("res://scripts/side_course.gd")
const SideWorlds = preload("res://scripts/side_worlds.gd")
const Daily = preload("res://scripts/daily.gd")

const SAVE_PATH := "user://reverse_platformer_progress.cfg"
const SECTION := "progress"
const STAGES := 15
const OPENS := 10 # Winning this one opens the next difficulty; the rest follow after it.
const LEVELS := 3

# Bits of a stage's star mask.
const STAR_FINISH := 1
const STAR_GUARDS := 2
const STAR_MASTER := 4 # Par time and health left, not necessarily the same run.

# What the stars ask for on easy, normal and hard.
const GUARD_SHARE := [70, 80, 90] # Percent of a stage's foes, for the second star.
const HEALTH_SHARE := [50, 70, 90] # Percent of health left at the goal.
const PAR_SPEED := [1.44, 2.0, 2.55] # Par is the course length at this speed, m/s.
# What the captain at the end takes, on top of the road.
const CAPTAIN_TIME := [12.0, 16.0, 20.0]
# The stage whose captain teaches it.
const TEACHES := {3: "double", 5: "dash", 7: "break"}

const LILIES := 5 # On a stage, on hard; the easier levels have the first 3 or 4.
const SECRETS := 3 # On hard; the easier levels have the first two.
const CAPE_AT := [10, 20] # Lilies for the black cape and for the one hemmed in gold.

# The smithy (upgrades.gd): sword, armour, shield, flask. A lily brings one
# point and a mission two; what is spent follows from the steps owned.
const UPGRADE_KINDS := 4
const UPGRADE_COSTS := [4, 8, 12] # Of the first, second and third step.
const MISSION_POINTS := 2

# Set while the self test plays: these keys replace the saved ones and nothing
# is written, so a test round never touches the player's own progress.
static var visit := {}

static func length(number: int, level: int) -> float:
    return SideCourse.ENDS[level] if number == 1 else SideWorlds.end_z(number, level)

static func par_time(number: int, level: int) -> float:
    return snappedf(length(number, level) / PAR_SPEED[level] + CAPTAIN_TIME[level], 0.1)

# The whole save, cleaned: per stage arrays are indexed by stage - 1, and
# best_times[stage - 1][level] is 0.0 until that level was finished.
static func read() -> Dictionary:
    var state := parse(_open())
    state.merge(visit, true)
    return state

# The furthest stage open on the chosen difficulty.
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

static func lily_count(level: int) -> int:
    return LILIES - 2 + level

static func secret_count(level: int) -> int:
    return SECRETS if level == LEVELS - 1 else SECRETS - 1

static func total_lilies() -> int:
    var total := 0
    for mask: int in read()["lilies"]:
        total += _ones(mask)
    return total

# 0 is the cape he set out in; it follows from the lilies, so it is not saved.
static func cape() -> int:
    var lilies := total_lilies()
    return CAPE_AT.filter(func(needed): return lilies >= needed).size()

static func pages() -> Array:
    return read()["pages"]

# Saved the moment it is picked up: a fall later on does not take it back.
static func keep(number: int, kind: String, slot: int) -> bool:
    var file := _open()
    var state := parse(file)
    if kind == "page":
        if number not in state["pages"]:
            state["pages"].append(number)
            state["pages"].sort()
        file.set_value(SECTION, "pages", state["pages"])
    elif kind == "secret":
        state["secrets"][number - 1] |= 1 << slot
        file.set_value(SECTION, "secrets", state["secrets"])
    else:
        state["lilies"][number - 1] |= 1 << slot
        file.set_value(SECTION, "lilies", state["lilies"])
    return _store(file)

# What a stage's summary says about them.
static func keepsakes(number: int, level: int) -> Dictionary:
    var state := read()
    var there := lily_count(level)
    var hidden := secret_count(level)
    return {
        "lilies": _ones(state["lilies"][number - 1] & ((1 << there) - 1)), "lily_total": there, "page": number in state["pages"],
        "secrets": _ones(state["secrets"][number - 1] & ((1 << hidden) - 1)), "secret_total": hidden,
    }

# The longest endless run of a difficulty, in metres (endless.gd).
static func endless_best(level: int) -> int:
    return read()["endless"][level]

static func record_endless(level: int, metres: int) -> bool:
    var file := _open()
    var best: Array = parse(file)["endless"]
    if metres <= best[level]:
        return false
    best[level] = metres
    file.set_value(SECTION, "endless", best)
    if not _store(file):
        push_error("Unable to save the endless record")
    return true

# The tasks done on a stage, as a bit mask (missions.gd).
static func missions(number: int) -> int:
    return read()["missions"][number - 1]

# Adds what a finished run met and returns the bits that are new.
static func record_missions(number: int, mask: int) -> int:
    var file := _open()
    var state := parse(file)
    var fresh: int = mask & 7 & ~state["missions"][number - 1]
    if fresh != 0:
        state["missions"][number - 1] |= fresh
        file.set_value(SECTION, "missions", state["missions"])
        if not _store(file):
            push_error("Unable to save the missions")
    return fresh

static func upgrades() -> Array:
    return read()["upgrades"]

static func spent(levels: Array) -> int:
    var total := 0
    for level: int in levels:
        for step in range(level):
            total += UPGRADE_COSTS[step]
    return total

static func earned(state: Dictionary) -> int:
    var total := 0
    for index in range(STAGES):
        total += _ones(state["lilies"][index]) + MISSION_POINTS * _ones(state["missions"][index])
    return total

# Points still to spend.
static func points() -> int:
    var state := read()
    return earned(state) - spent(state["upgrades"])

static func buy(index: int) -> bool:
    var file := _open()
    var state := parse(file)
    var levels: Array = state["upgrades"]
    var level: int = levels[index]
    if level >= UPGRADE_COSTS.size() or earned(state) - spent(levels) < UPGRADE_COSTS[level]:
        return false
    levels[index] = level + 1
    file.set_value(SECTION, "upgrades", levels)
    return _store(file)

# Every point back, free of charge.
static func refund() -> bool:
    var file := _open()
    file.set_value(SECTION, "upgrades", [0, 0, 0, 0])
    return _store(file)

static func _ones(mask: int) -> int:
    var count := 0
    for bit in range(LILIES):
        count += (mask >> bit) & 1
    return count

# Opens a stage on the chosen difficulty and on every easier one.
static func unlock(number: int) -> bool:
    var file := _open()
    var state := parse(file)
    for level in range(state["difficulty"] + 1):
        state["reach"][level] = clampi(maxi(state["reach"][level], number), 1, STAGES)
    _put_reach(file, state)
    return _store(file)

# The hardest difficulty that may be played; finishing the last stage on it
# opens the next one.
static func open_level() -> int:
    return read()["open_level"]

static func reach(level: int) -> int:
    return read()["reach"][level]

static func next_level(level: int) -> int:
    return level + 1 if level < open_level() else 0

static func side_view() -> bool:
    return read()["side_view"]

# The view the player last chose; every stage starts in it.
static func set_side_view(on: bool) -> bool:
    var file := _open()
    file.set_value(SECTION, "side_view", on)
    return _store(file)

static func sound() -> bool:
    return read()["sound"]

static func set_sound(on: bool) -> bool:
    var file := _open()
    file.set_value(SECTION, "sound", on)
    return _store(file)

static func set_difficulty(level: int) -> bool:
    var file := _open()
    var state := parse(file)
    state["difficulty"] = clampi(level, 0, state["open_level"])
    _put_reach(file, state)
    return _store(file)

# "hu" or "en" once the player picked one; "" follows the phone (or --language).
static func language() -> String:
    var value = _open().get_value(SECTION, "language", "")
    return value if value is String and value in ["hu", "en"] else ""

static func set_language(code: String) -> bool:
    var file := _open()
    file.set_value(SECTION, "language", code)
    return _store(file)

# `health`: the share of the hero's health left at the goal, 0 to 1.
# Adds a finished run to `state` (as returned by read) and reports on it.
# Nothing earned is ever taken back and a best time only gets shorter.
static func apply_run(state: Dictionary, number: int, level: int, seconds: float, defeated: int, total: int, health: float) -> Dictionary:
    var index := number - 1
    var time := floorf(seconds * 10.0 + 0.001) / 10.0 # Judged as shown: in tenths.
    var par := par_time(number, level)
    var before: int = state["stars"][index]
    state["star3_time"][index] = state["star3_time"][index] or time <= par + 0.001
    state["star3_flawless"][index] = state["star3_flawless"][index] or health * 100.0 >= HEALTH_SHARE[level] - 0.001
    var mask := before | STAR_FINISH
    if defeated >= ceili(total * GUARD_SHARE[level] / 100.0 - 0.001):
        mask |= STAR_GUARDS
    if state["star3_time"][index] and state["star3_flawless"][index]:
        mask |= STAR_MASTER
    state["stars"][index] = mask
    var best: float = state["best_times"][index][level]
    var record := time > 0.0 and (best <= 0.0 or time < best)
    if record:
        best = time
        state["best_times"][index][level] = best
    var opened := -1
    if number == OPENS and level == state["open_level"] and level + 1 < LEVELS:
        opened = level + 1
        state["open_level"] = opened
    return {
        "stage": number, "level": level, "time": time, "par": par,
        "best": best, "record": record, "defeated": defeated, "total": total, "health": health,
        "stars": mask, "new_stars": mask & ~before,
        "time_done": state["star3_time"][index], "flawless_done": state["star3_flawless"][index],
        "opened": opened, # The difficulty this run opened, or -1.
    }

# What the hero has learnt. A won stage teaches it, on any difficulty, so a save
# from before the abilities knows them at once.
static func has(ability: String) -> bool:
    return ability in read()["abilities"]

static func _learn(state: Dictionary) -> void:
    for number: int in TEACHES:
        if state["stars"][number - 1] & STAR_FINISH and TEACHES[number] not in state["abilities"]:
            state["abilities"].append(TEACHES[number])

static func record_run(number: int, level: int, seconds: float, defeated: int, total: int, health: float) -> Dictionary:
    var file := _open()
    var state := parse(file)
    var knew: Array = state["abilities"].duplicate()
    var result := apply_run(state, number, level, seconds, defeated, total, health)
    _learn(state)
    for ability: String in state["abilities"]:
        if ability not in knew:
            result["ability"] = ability
    file.set_value(SECTION, "abilities", state["abilities"])
    for key in ["stars", "star3_time", "star3_flawless", "best_times"]:
        file.set_value(SECTION, key, state[key])
    _put_reach(file, state)
    if not _store(file):
        push_error("Unable to save the stage result")
    return result

# A finished daily challenge. It earns no stars and opens nothing: it counts for
# the day's badge, the streak of days and the best times.
static func apply_daily(state: Dictionary, day: int, level: int, seconds: float) -> Dictionary:
    var number := Daily.stage_of(day)
    var time := floorf(seconds * 10.0 + 0.001) / 10.0
    var last: int = state["daily_last_date"]
    var since := Daily.index_of(day) - Daily.index_of(last)
    # A day that lies far ahead in the save came from a wrong clock.
    var badge := last == 0 or since > 0 or since < -1
    if badge:
        state["daily_streak"] = state["daily_streak"] + 1 if last > 0 and since == 1 else 1
        state["daily_badges"] += 1
        state["daily_last_date"] = day
        state["daily_times"] = [0.0, 0.0, 0.0]
    var today: float = state["daily_times"][level]
    var record: bool = state["daily_last_date"] == day and time > 0.0 and (today <= 0.0 or time < today)
    if record:
        today = time
        state["daily_times"][level] = time
    var row: Array = state["daily_best"][number - 1]
    if time > 0.0 and (row[level] <= 0.0 or time < row[level]):
        row[level] = time
    return {
        "daily": day, "stage": number, "level": level, "time": time, "best": today, "record": record,
        "stage_best": row[level], "badge": badge, "streak": state["daily_streak"], "badges": state["daily_badges"],
    }

static func record_daily(day: int, level: int, seconds: float) -> Dictionary:
    var file := _open()
    var state := parse(file)
    var result := apply_daily(state, day, level, seconds)
    for key in ["daily_last_date", "daily_streak", "daily_badges", "daily_times", "daily_best"]:
        file.set_value(SECTION, key, state[key])
    if not _store(file):
        push_error("Unable to save the daily result")
    return result

# What the menu and the daily page show for a day.
static func daily(day: int, level: int) -> Dictionary:
    var state := read()
    var last: int = state["daily_last_date"]
    var since := Daily.index_of(day) - Daily.index_of(last)
    var alive := last > 0 and absi(since) <= 1
    return {
        "done": alive and since <= 0, "badges": state["daily_badges"],
        "streak": state["daily_streak"] if alive else 0, # A missed day ends it.
        "best": state["daily_times"][level] if last == day else 0.0,
        "stage_best": state["daily_best"][Daily.stage_of(day) - 1][level],
    }

# The best score of a stage on a difficulty; tells whether this one is it.
static func record_score(number: int, level: int, points: int) -> Dictionary:
    var file := _open()
    var state := parse(file)
    var row: Array = state["best_scores"][number - 1]
    var record: bool = points > row[level]
    if record:
        row[level] = points
        file.set_value(SECTION, "best_scores", state["best_scores"])
        if not _store(file):
            push_error("Unable to save the score")
    return {"score": points, "score_best": row[level], "score_record": record}

static func _store(file: ConfigFile) -> bool:
    return not visit.is_empty() or write(file, SAVE_PATH)

# Stamped with the local date and time, and put in place in one step: a game
# that is stopped while it saves leaves the previous save whole.
static func write(file: ConfigFile, path: String) -> bool:
    file.set_value(SECTION, "saved_at", Time.get_datetime_string_from_system(false, true))
    var fresh := path + ".new"
    return file.save(fresh) == OK and DirAccess.rename_absolute(fresh, path) == OK

# These always go together: a save with "reach" is never taken for an old one.
static func _put_reach(file: ConfigFile, state: Dictionary) -> void:
    file.set_value(SECTION, "difficulty", state["difficulty"])
    file.set_value(SECTION, "open_level", state["open_level"])
    file.set_value(SECTION, "reach", state["reach"])
    file.set_value(SECTION, "unlocked_stage", state["reach"].max())

static func _open() -> ConfigFile:
    var file := ConfigFile.new()
    file.load(SAVE_PATH) # A missing or unreadable file is an empty one.
    return file

static func parse(file: ConfigFile) -> Dictionary:
    var state := {
        "side_view": not (file.get_value(SECTION, "side_view", true) is bool) or file.get_value(SECTION, "side_view", true),
        "sound": not (file.get_value(SECTION, "sound", true) is bool) or file.get_value(SECTION, "sound", true),
        "stars": [], "star3_time": [], "star3_flawless": [], "best_times": [],
        "lilies": [], "pages": [], "secrets": [], "abilities": [],
    }
    var furthest := clampi(int(_number(file.get_value(SECTION, "unlocked_stage", 1), 1)), 1, STAGES)
    var masks = file.get_value(SECTION, "stars", [])
    var quick = file.get_value(SECTION, "star3_time", [])
    var unhurt = file.get_value(SECTION, "star3_flawless", [])
    var times = file.get_value(SECTION, "best_times", [])
    var lilies = file.get_value(SECTION, "lilies", [])
    var found = file.get_value(SECTION, "pages", [])
    var secrets = file.get_value(SECTION, "secrets", [])
    for index in range(STAGES):
        var flowers = _item(lilies, index)
        state["lilies"].append(flowers & ((1 << LILIES) - 1) if flowers is int else 0)
        var hidden = _item(secrets, index)
        state["secrets"].append(hidden & ((1 << SECRETS) - 1) if hidden is int else 0)
        if found is Array and found.any(func(page): return page is int and page == index + 1):
            state["pages"].append(index + 1)
        var mask = _item(masks, index)
        mask = mask & 7 if mask is int else 0
        # Saves from before the stars: an unlocked stage proves the one before it.
        state["stars"].append(mask | STAR_FINISH if index + 1 < furthest else mask)
        var flag = _item(quick, index)
        state["star3_time"].append(flag if flag is bool else false)
        flag = _item(unhurt, index)
        state["star3_flawless"].append(flag if flag is bool else false)
        var row = _item(times, index)
        var best := []
        for level in range(LEVELS):
            best.append(maxf(0.0, _number(_item(row, level), 0.0)))
        state["best_times"].append(best)
    _parse_daily(file, state)
    _parse_levels(file, state, furthest)
    var learnt = file.get_value(SECTION, "abilities", [])
    for ability: String in TEACHES.values():
        if learnt is Array and ability in learnt:
            state["abilities"].append(ability)
    _learn(state)
    _parse_smithy(file, state)
    var runs = file.get_value(SECTION, "endless", [])
    state["endless"] = []
    for level in range(LEVELS):
        var metres = _item(runs, level)
        state["endless"].append(metres if metres is int and metres > 0 else 0)
    return state

# Missions and upgrades; steps that cost more than was ever earned count as none.
static func _parse_smithy(file: ConfigFile, state: Dictionary) -> void:
    var done = file.get_value(SECTION, "missions", [])
    var bought = file.get_value(SECTION, "upgrades", [])
    state["missions"] = []
    for index in range(STAGES):
        var mask = _item(done, index)
        state["missions"].append(mask & 7 if mask is int else 0)
    var levels := []
    for index in range(UPGRADE_KINDS):
        var level = _item(bought, index)
        levels.append(level if level is int and level >= 0 and level <= UPGRADE_COSTS.size() else 0)
    state["upgrades"] = levels if spent(levels) <= earned(state) else [0, 0, 0, 0]

static func _parse_daily(file: ConfigFile, state: Dictionary) -> void:
    state["daily_last_date"] = Daily.valid(_count(file.get_value(SECTION, "daily_last_date", 0)))
    var played: bool = state["daily_last_date"] > 0
    state["daily_streak"] = maxi(1, _count(file.get_value(SECTION, "daily_streak", 0))) if played else 0
    state["daily_badges"] = maxi(state["daily_streak"], _count(file.get_value(SECTION, "daily_badges", 0)))
    state["daily_times"] = []
    state["daily_best"] = []
    state["best_scores"] = []
    var times = file.get_value(SECTION, "daily_times", [])
    var bests = file.get_value(SECTION, "daily_best", [])
    var scores = file.get_value(SECTION, "best_scores", [])
    for level in range(LEVELS):
        state["daily_times"].append(maxf(0.0, _number(_item(times, level), 0.0)))
    for index in range(STAGES):
        var quickest := []
        var highest := []
        for level in range(LEVELS):
            quickest.append(maxf(0.0, _number(_item(_item(bests, index), level), 0.0)))
            highest.append(_count(_item(_item(scores, index), level)))
        state["daily_best"].append(quickest)
        state["best_scores"].append(highest)

static func _count(value: Variant) -> int:
    return int(clampf(_number(value, 0.0), 0.0, 999999999.0))

# Difficulty, how far each one is open, and the hardest open one. Saves from
# before the lock keep every difficulty they were already playing.
static func _parse_levels(file: ConfigFile, state: Dictionary, furthest: int) -> void:
    var old: bool = not file.has_section_key(SECTION, "reach")
    var played := ["unlocked_stage", "difficulty", "stars", "best_times"].any(func(key): return file.has_section_key(SECTION, key))
    var chosen := clampi(int(_number(file.get_value(SECTION, "difficulty", 1), 1)), 0, LEVELS - 1) if played else 0
    var open := chosen if old else clampi(int(_number(file.get_value(SECTION, "open_level", 0), 0)), 0, LEVELS - 1)
    for level in range(LEVELS):
        if old and state["best_times"].any(func(row): return row[level] > 0.0):
            open = maxi(open, level)
        if state["best_times"][OPENS - 1][level] > 0.0:
            open = maxi(open, mini(level + 1, LEVELS - 1))
    var saved = file.get_value(SECTION, "reach", [])
    state["reach"] = []
    for level in range(LEVELS):
        var far := clampi(int(_number(_item(saved, level), 1)), 1, STAGES)
        far = (furthest if level <= open else 1) if old else far
        # A save from when stage 10 was the last one goes on after it.
        if far == OPENS and state["best_times"][OPENS - 1][level] > 0.0:
            far += 1
        state["reach"].append(far)
    state["open_level"] = open
    state["difficulty"] = mini(chosen, open)
    state["unlocked_stage"] = state["reach"][state["difficulty"]]

static func _item(list: Variant, index: int) -> Variant:
    return list[index] if list is Array and index < list.size() else null

static func _number(value: Variant, fallback: float) -> float:
    if (value is int or value is float) and is_finite(value):
        return value
    return fallback
