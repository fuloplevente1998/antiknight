extends RefCounted
# Shuffles the courses of stages 2-10 from whole, hand-measured pieces. The
# stage decides how many pieces of each group appear, the seed which ones and
# in what order; a harder level stretches both the road and the mix. Every piece starts and ends on the zero level.
#
# land: [length, height at start, height at end] or [length] for a gap.
# A height change without a ramp is a wall to jump (0.8 m, never more).
# ferries: [z, travel, height]; blocks: [z, [possible heights]]; traps: [z].
# foes stand at least five metres from every edge.
# Before a gap the way runs level for eight metres and the far bank is never the
# lower one, so that every gap shows in time (tests/gap_sight_smoke.gd).
const Worlds = preload("res://scripts/side_worlds.gd")
const GimmickPlan = preload("res://scripts/gimmick_plan.gd")
const Upper = preload("res://scripts/upper_course.gd")
const START := -35.0
const OPENING_END := 16.0
const FINISH := 26.0
const THRONE := 38.0 # Room for the captain in front of the last gate.
const SHORTEST_REST := 3.0
const LONGEST_REST := 12.0
const CHECKPOINT_EVERY := 78.0
const PIECES := {
    "hole_flat":{"group":"hole", "land":[[8,0,0],[3],[10,0,0]], "foe":16.0},
    "hole_wide":{"group":"hole", "land":[[8,0,0],[4],[11,0,0]], "foe":18.0},
    "hole_rise":{"group":"hole", "land":[[2,0,0],[4,0,.8],[8,.8,.8],[3],[10,.8,.8],[4,.8,0]], "foe":22.0},
    "hole_double":{"group":"hole", "land":[[7,0,0],[3],[5,0,0],[3],[10,0,0]], "foe":23.0},
    "hole_drop":{"group":"hole", "land":[[4,0,.8],[2,.8,.8],[4,.8,0],[8,0,0],[3],[10,0,0]], "foe":26.0},
    "ferry_short":{"group":"ferry", "land":[[7,0,0],[8],[10,0,0]], "ferries":[[11.0,2.4,0.0]], "foe":20.0},
    "ferry_high":{"group":"ferry", "land":[[4,0,.8],[8,.8,.8],[10],[10,.8,.8],[4,.8,0]], "ferries":[[17.0,3.3,.8]], "foe":27.0},
    "ferry_two":{"group":"ferry", "land":[[7,0,0],[14],[10,0,0]], "ferries":[[10.7,1.9,0.0],[17.3,1.9,0.0]], "foe":26.0},
    "island_climb":{"group":"island", "land":[[7,0,0],[3],[3,.8,.8],[3],[3,1.6,1.6],[3],[10,.8,.8],[4,.8,0]], "foe":27.0},
    "island_low":{"group":"island", "land":[[7,0,0],[3],[3,0,0],[3],[3,.8,.8],[3],[10,0,0]], "foe":27.0},
    "step_mound":{"group":"step", "land":[[4,0,0],[6,.8,.8],[10,1.6,1.6],[6,.8,.8],[2,0,0]], "foe":15.0},
    "step_tower":{"group":"step", "land":[[4,0,0],[5,.8,.8],[5,1.6,1.6],[12,2.4,2.4],[4,2.4,1.6],[4,1.6,.8],[4,.8,0]], "foe":20.0},
    "step_leap":{"group":"step", "land":[[3,0,0],[8,.8,.8],[3],[4,.8,.8],[10,1.6,1.6],[4,.8,0]], "foe":23.0},
    "hill_small":{"group":"hill", "land":[[4,0,.8],[12,.8,.8],[4,.8,0]], "foe":10.0},
    "hill_big":{"group":"hill", "land":[[4,0,.8],[5,.8,.8],[4,.8,1.6],[12,1.6,1.6],[4,1.6,.8],[5,.8,.8],[4,.8,0]], "foe":19.0},
    "hill_trap":{"group":"hill", "land":[[4,0,.8],[18,.8,.8],[4,.8,0]], "traps":[9.0], "foe":17.0},
    "block_pair":{"group":"block", "land":[[24,0,0]], "blocks":[[4.0,[.8,1.0]],[20.0,[1.0,1.3]]], "foe":12.0},
    "block_stair":{"group":"block", "land":[[23,0,0]], "blocks":[[5.0,[.8]],[7.0,[1.5]],[9.0,[.8]]], "foe":17.0},
    "block_run":{"group":"block", "land":[[25,0,0]], "blocks":[[4.0,[.8,1.0]],[9.0,[1.2,1.4]]], "foe":18.0},
    "trap_one":{"group":"trap", "land":[[22,0,0]], "traps":[6.0], "foe":15.0},
    "trap_two":{"group":"trap", "land":[[27,0,0]], "traps":[5.0,21.0], "foe":13.0},
    "trap_block":{"group":"trap", "land":[[26,0,0]], "traps":[5.0], "blocks":[[12.0,[.8,1.2]]], "foe":19.0},
}

static func length(id: String) -> float:
    var total := 0.0
    for part: Array in PIECES[id]["land"]:
        total += part[0]
    return total

static func compose(number: int, seed_value: int, level: int) -> Dictionary:
    var world: Dictionary = Worlds.WORLDS[number]
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value*31+number
    var end := Worlds.end_z(number, level)
    var finish := end-(THRONE if number == 10 else FINISH)
    var order := _pick(rng, mix(number, level), finish-OPENING_END)
    var rests := _rests(rng, order, finish-OPENING_END)
    var course := {"seed":seed_value, "stage":number, "level":level, "end":end, "order":order, "terrain":[], "gaps":[], "water":[],
        "blocks":[], "traps":[], "ferries":[], "foes":[], "joints":[], "checkpoints":[]}
    var kinds: Array = world["traps"]
    var turn := rng.randi() % kinds.size()
    var spots := []
    _land(course, START, OPENING_END, 0.0, 0.0)
    var z := OPENING_END
    for i in range(order.size()):
        _land(course, z, z+rests[i], 0.0, 0.0)
        z += rests[i]
        course["joints"].append(z)
        var piece: Dictionary = PIECES[order[i]]
        var at := z
        for part: Array in piece["land"]:
            if part.size() == 1:
                course["gaps"].append(Vector2(at, at+part[0]))
            else:
                _land(course, at, at+part[0], part[1], part[2])
            at += part[0]
        for block: Array in piece.get("blocks", []):
            course["blocks"].append([z+block[0], block[1][rng.randi() % block[1].size()]])
        for spot: float in piece.get("traps", []):
            course["traps"].append([kinds[turn % kinds.size()], z+spot])
            turn += 1
        for ferry: Array in piece.get("ferries", []):
            course["ferries"].append([z+ferry[0], ferry[1], ferry[2]])
        spots.append(z+piece["foe"])
        z = at
    _land(course, z, end, 0.0, 0.0)
    if world.has("liquid"):
        for gap: Vector2 in course["gaps"]:
            course["water"].append(Vector3(gap.x, gap.y, minf(_bank(course, gap.x), _bank(course, gap.y))))
    var foes := crowd(number, level)
    Upper.shuffle(rng, foes)
    Upper.shuffle(rng, spots)
    for kind: String in foes:
        course["foes"].append([kind, spots.pop_back()])
    if number == 9: # His archer stands behind him.
        course["foes"].append(["archer", end-8.5])
    # Banners stand on the level rest just before a piece.
    var joints: Array = course["joints"].slice(1)
    var count := roundi((finish-OPENING_END)/CHECKPOINT_EVERY)
    for k in range(count):
        var target := OPENING_END+(finish-OPENING_END)*(k+0.8)/(count+0.3)
        var best: float = joints[0]
        for joint: float in joints:
            if absf(joint-target) < absf(best-target):
                best = joint
        joints.erase(best)
        course["checkpoints"].append(best-1.5)
    course["checkpoints"].sort()
    # The captain waits on open ground.
    Upper.draw(course, height_at, START, end-THRONE if number == 10 else end-7.0)
    course["gimmicks"] = GimmickPlan.draw(course)
    return course

# The easy mix stretched to the longer road, the odd pieces going to the groups
# that lost most by rounding, plus one more trap for each harder level.
static func mix(number: int, level: int) -> Dictionary:
    var easy: Dictionary = Worlds.WORLDS[number]["mix"]
    if level == 0:
        return easy
    var fixed := OPENING_END+(THRONE if number == 10 else FINISH)
    var share := (Worlds.end_z(number, level)-fixed)/(Worlds.end_z(number, 0)-fixed)
    var result := {}
    var total := 0.0
    var placed := 0
    for group: String in easy:
        result[group] = floori(easy[group]*share)
        total += easy[group]*share
        placed += result[group]
    var groups := easy.keys()
    groups.sort_custom(func(a, b): return fposmod(easy[a]*share, 1.0) > fposmod(easy[b]*share, 1.0))
    for i in range(roundi(total)-placed):
        result[groups[i]] += 1
    result["trap"] += level
    return result

# One foe a piece at most: each piece has a single safe spot.
static func crowd(number: int, level: int) -> Array:
    var world: Dictionary = Worlds.WORLDS[number]
    var roster: Array = world["foes"]+world["extra"]
    var pieces := 0
    for count: int in mix(number, level).values():
        pieces += count
    var result := []
    for i in range(mini(pieces, roundi(world["foes"].size()*Worlds.CROWDS[level]))):
        result.append(roster[i % roster.size()])
    return result

static func height_at(course: Dictionary, z: float) -> float:
    var terrain: Array = course.get("terrain", [])
    for segment in terrain:
        if z >= segment[0] and z <= segment[1]:
            return lerpf(segment[2], segment[3], (z-segment[0])/(segment[1]-segment[0]))
    # The camera follows the banks over a gap, never the bottom of the pit.
    for i in range(terrain.size()-1):
        if z > terrain[i][1] and z < terrain[i+1][0]:
            return lerpf(terrain[i][3], terrain[i+1][2], (z-terrain[i][1])/(terrain[i+1][0]-terrain[i][1]))
    return 0.0

static func _bank(course: Dictionary, z: float) -> float:
    for segment: Array in course["terrain"]:
        if is_equal_approx(segment[1], z):
            return segment[3]
        if is_equal_approx(segment[0], z):
            return segment[2]
    return 0.0

static func _pick(rng: RandomNumberGenerator, mix: Dictionary, room: float) -> Array:
    for attempt in range(400):
        var picked := []
        var total := 0.0
        for group: String in mix:
            var pool := PIECES.keys().filter(func(id): return PIECES[id]["group"] == group)
            Upper.shuffle(rng, pool)
            for i in range(mix[group]):
                picked.append(pool[i % pool.size()])
        for id: String in picked:
            total += length(id)
        if total > room-SHORTEST_REST*picked.size() or total < room-LONGEST_REST*0.95*picked.size():
            continue
        var order := arrange(rng, picked, family)
        if not order.is_empty():
            return order
    push_error("No course fits this stage's length")
    return []

# Random order without two neighbours of one family: two jumps over nothing in
# a row would read as one long chasm. Empty when a family fills over half.
static func arrange(rng: RandomNumberGenerator, items: Array, family_of: Callable) -> Array:
    var left := items.duplicate()
    Upper.shuffle(rng, left)
    var result := []
    var last := ""
    while not left.is_empty():
        var counts := {}
        for id: String in left:
            counts[family_of.call(id)] = counts.get(family_of.call(id), 0)+1
        var chosen := -1
        for i in range(left.size()):
            var candidate: String = family_of.call(left[i])
            if candidate == last:
                continue
            var fits := true
            for other: String in counts:
                var most := (left.size()-1)/2 if other == candidate else left.size()/2
                fits = fits and counts[other]-int(other == candidate) <= most
            if fits:
                chosen = i
                break
        if chosen < 0:
            return []
        result.append(left[chosen])
        last = family_of.call(left[chosen])
        left.remove_at(chosen)
    return result

static func family(id: String) -> String:
    var group: String = PIECES[id]["group"]
    return "hole" if group in ["ferry","island"] else group

static func _rests(rng: RandomNumberGenerator, order: Array, room: float) -> Array:
    var rests := []
    var spare := room
    for id: String in order:
        rests.append(SHORTEST_REST)
        spare -= length(id)+SHORTEST_REST
    while spare >= 1.0:
        var i := rng.randi() % rests.size()
        if rests[i] < LONGEST_REST:
            rests[i] += 1.0
            spare -= 1.0
    return rests

static func _land(course: Dictionary, z0: float, z1: float, y0: float, y1: float) -> void:
    if z1 <= z0:
        return
    var terrain: Array = course["terrain"]
    if not terrain.is_empty():
        var last: Array = terrain[-1]
        if last[1] == z0 and last[2] == last[3] and y0 == y1 and last[3] == y0:
            last[1] = z1 # One long flat instead of a seam.
            return
    terrain.append([z0, z1, y0, y1])
