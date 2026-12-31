extends RefCounted
# The endless run: stage after stage until the hero falls. Every section is a
# stage scene built anew (so the last one is freed whole) from a fresh seed, a
# world further on and a step harder; health, points and metres travel in these
# static values. It opens nothing and gives nothing but its own record, and the
# smithy's upgrades do not count, so that records compare.

const Progress = preload("res://scripts/progress.gd")
const HEAL := 0.2 # Of the full health, on reaching the next section.
const FOES := 6 # Extra guards and traps of a section at most.
const TRAPS := 4
const ROOM := 4.0 # A new trap keeps this far from anything that matters.

static var active := false
static var segment := 0 # Sections behind the hero.
static var hp := 0 # Carried over; 0 is full health.
static var points := 0
static var covered := 0.0 # Metres of the finished sections.
static var best_before := 0
static var _from := 0.0
static var _far := 0.0

static func start() -> void:
    active = true
    segment = 0
    hp = 0
    points = 0
    covered = 0.0
    _from = 0.0
    _far = 0.0
    best_before = Progress.endless_best(Progress.difficulty())

static func stop() -> void:
    active = false

# The first section is the gentle first stage, then worlds 2-15 round and round.
static func stage_of(index: int) -> int:
    return 1 if index == 0 else 2 + (index - 1) % 14

static func stage() -> int:
    return stage_of(segment)

static func health_factor(index: int) -> float:
    return minf(2.2, 1.0 + 0.08 * index)

static func damage_factor(index: int) -> float:
    return minf(1.8, 1.0 + 0.05 * index)

static func speed_factor(index: int) -> float:
    return minf(1.2, 1.0 + 0.02 * index)

# A section has been built: the hero arrives as he left the last one.
static func enter(game: Node3D) -> void:
    var player: CharacterBody3D = game.player
    if hp > 0:
        player.hp = mini(hp, player.max_hp)
    game.score.points = points
    game.score._show()
    _from = player.global_position.z
    _far = _from

static func reach(z: float) -> void:
    _far = maxf(_far, z)

static func metres() -> int:
    return int(covered + _far - _from)

# The banner of a section: keep what travels on. The level is not opened.
static func cross(game: Node3D) -> void:
    var player: CharacterBody3D = game.player
    reach(game.goal.global_position.z)
    points = game.score.finish(game.run_time, Progress.par_time(game.stage_number, game.difficulty_index), float(player.hp) / player.max_hp, 0)
    hp = mini(player.max_hp, player.hp + roundi(player.max_hp * HEAL))
    covered += _far - _from
    _from = _far
    segment += 1
    Progress.record_endless(game.difficulty_index, int(covered))

# The hero has fallen; what the end panel shows.
static func finish(game: Node3D) -> Dictionary:
    var distance := metres()
    Progress.record_endless(game.difficulty_index, distance)
    return {"distance": distance, "segment": segment + 1, "score": game.score.points,
        "best": maxi(best_before, distance), "record": distance > best_before}

# More guards and traps on the same road. The gaps stay as the course drew
# them, and nothing is put near them, a flag, the start or the captain's court.
static func harden(course: Dictionary, index: int) -> void:
    if index <= 0:
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = int(course["seed"]) * 7 + index
    var kinds: Array = []
    for trap: Array in course["traps"]:
        kinds.append(trap[0])
    var guards: Array = []
    for foe: Array in course["foes"]:
        guards.append(foe[0])
    var spots := _spots(course)
    for i in range(mini(index, TRAPS)):
        var z := _take(rng, spots, course, ROOM)
        if z > -INF and not kinds.is_empty():
            course["traps"].append([kinds[rng.randi() % kinds.size()], z])
    for i in range(mini(index, FOES)):
        var z := _take(rng, spots, course, 2.5)
        if z > -INF and not guards.is_empty():
            course["foes"].append([guards[rng.randi() % guards.size()], z])

# Metre by metre the places on flat ground, well inside their piece of land.
static func _spots(course: Dictionary) -> Array:
    var spots: Array = []
    for land: Array in course["terrain"]:
        if not is_equal_approx(land[2], land[3]):
            continue
        var z := maxf(land[0] + 3.0, 22.0)
        while z <= minf(land[1] - 3.0, course["end"] - 34.0):
            spots.append(z)
            z += 1.0
    return spots

static func _take(rng: RandomNumberGenerator, spots: Array, course: Dictionary, room: float) -> float:
    while not spots.is_empty():
        var z: float = spots.pop_at(rng.randi() % spots.size())
        if _free(course, z, room):
            return z
    return -INF

static func _free(course: Dictionary, z: float, room: float) -> bool:
    for flag: float in course["checkpoints"]:
        if absf(flag - z) < 6.0:
            return false
    for thing: Array in course["traps"] + course["foes"]:
        if absf(float(thing[1]) - z) < room:
            return false
    for block: Array in course["blocks"]:
        if absf(float(block[0]) - z) < room:
            return false
    for gap: Vector2 in course["gaps"]:
        if z > gap.x - room and z < gap.y + room:
            return false
    for part: Dictionary in course.get("gimmicks", []):
        if z > part["z0"] - 2.0 and z < part["z1"] + 2.0:
            return false
    return true
