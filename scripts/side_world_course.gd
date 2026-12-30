extends RefCounted
# Shuffles the courses of stages 2-10 from whole, hand-measured pieces. The
# stage decides how many pieces of each group appear, the seed which ones and
# in what order. Every piece starts and ends on the zero level.
#
# land: [length, height at start, height at end] or [length] for a gap.
# A height change without a ramp is a wall to jump (0.8 m, never more).
# ferries: [z, travel, height]; blocks: [z, [possible heights]]; traps: [z].
# foes stand at least five metres from every edge.
const Worlds = preload("res://scripts/side_worlds.gd")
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
    "hole_rise":{"group":"hole", "land":[[6,0,0],[4,0,.8],[4,.8,.8],[3],[10,.8,.8],[4,.8,0]], "foe":22.0},
    "hole_double":{"group":"hole", "land":[[7,0,0],[3],[5,0,0],[3],[10,0,0]], "foe":23.0},
    "hole_drop":{"group":"hole", "land":[[4,0,.8],[4,.8,1.6],[6,1.6,1.6],[3],[10,.8,.8],[4,.8,0]], "foe":22.0},
    "ferry_short":{"group":"ferry", "land":[[7,0,0],[8],[10,0,0]], "ferries":[[11.0,2.4,0.0]], "foe":20.0},
    "ferry_high":{"group":"ferry", "land":[[4,0,.8],[6,.8,.8],[10],[10,.8,.8],[4,.8,0]], "ferries":[[15.0,3.3,.8]], "foe":25.0},
    "ferry_two":{"group":"ferry", "land":[[7,0,0],[14],[10,0,0]], "ferries":[[10.7,1.9,0.0],[17.3,1.9,0.0]], "foe":26.0},
    "island_climb":{"group":"island", "land":[[7,0,0],[3],[3,.8,.8],[3],[3,1.6,1.6],[3],[10,.8,.8],[4,.8,0]], "foe":27.0},
    "island_low":{"group":"island", "land":[[7,0,0],[3],[3,0,0],[3],[3,.8,.8],[3],[10,0,0]], "foe":27.0},
    "step_mound":{"group":"step", "land":[[4,0,0],[6,.8,.8],[10,1.6,1.6],[6,.8,.8],[2,0,0]], "foe":15.0},
    "step_tower":{"group":"step", "land":[[4,0,0],[5,.8,.8],[5,1.6,1.6],[12,2.4,2.4],[4,2.4,1.6],[4,1.6,.8],[4,.8,0]], "foe":20.0},
    "step_leap":{"group":"step", "land":[[4,0,0],[5,.8,.8],[6,1.6,1.6],[3],[10,.8,.8],[4,.8,0]], "foe":23.0},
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

static func compose(number: int, seed_value: int) -> Dictionary:
    var world: Dictionary = Worlds.WORLDS[number]
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value*31+number
    var end: float = world["end"]
    var finish := end-(THRONE if number == 10 else FINISH)
    var order := _pick(rng, world["mix"], finish-OPENING_END)
    var rests := _rests(rng, order, finish-OPENING_END)
    var course := {"seed":seed_value, "stage":number, "order":order, "terrain":[], "gaps":[], "water":[],
        "blocks":[], "traps":[], "ferries":[], "foes":[], "extra":[], "joints":[], "checkpoints":[]}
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
    var foes: Array = world["foes"].duplicate()
    _shuffle(rng, foes)
    _shuffle(rng, spots)
    for kind: String in foes:
        course["foes"].append([kind, spots.pop_back()])
    for kind: String in world["extra"]:
        course["extra"].append([kind, spots.pop_back()])
    if number == 10:
        course["foes"].append(["captain", end-19.0])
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
    return course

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
            _shuffle(rng, pool)
            for i in range(mix[group]):
                picked.append(pool[i % pool.size()])
        for id: String in picked:
            total += length(id)
        if total > room-SHORTEST_REST*picked.size() or total < room-LONGEST_REST*0.95*picked.size():
            continue
        for shuffle in range(200):
            _shuffle(rng, picked)
            if _alternates(picked):
                return picked
    push_error("No course fits this stage's length")
    return []

# Two jumps over nothing in a row would read as one long chasm.
static func _alternates(order: Array) -> bool:
    for i in range(order.size()-1):
        if family(order[i]) == family(order[i+1]):
            return false
    return true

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

static func _shuffle(rng: RandomNumberGenerator, items: Array) -> void:
    for i in range(items.size()-1, 0, -1):
        var j := rng.randi_range(0, i)
        var held = items[i]
        items[i] = items[j]
        items[j] = held
