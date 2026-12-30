extends RefCounted
# Draws up a stage-one course from a seed: a fixed opening and finish with
# hand-measured pieces shuffled between them. The same seed always gives the
# same course; a harder level draws a longer one. No nodes here; SideStageOne builds whatever this returns.
const WorldCourse = preload("res://scripts/side_world_course.gd")
const START := -15.0
const OPENING_END := 13.0
const FINISH := 20.0
const ENDS := [225.0, 320.0, 425.0] # Easy, normal, hard.
const CHECKPOINT_EVERY := 49.0
# Every piece starts and ends on level 0 with at least three flat metres.
# land: [length, start height, end height]; [length] alone is a hole.
# Slopes match the terrace kit (4 m climb 0.7333 m), lengths are whole metres.
# foes: the first spot comes first, the second only joins on harder modes; both
# stay five metres away from the ends, where a checkpoint may stand.
const PIECES := {
    "moat": {"group":"water", "land":[[10,0,0],[4],[12,0,0]], "foes":[21.0]},
    "canal": {"group":"water", "land":[[3,0,0],[4,0,-0.7333],[6,-0.7333,-0.7333],[4],[9,-0.7333,-0.7333],[4,-0.7333,0],[3,0,0]], "foes":[24.0]},
    "chasm": {"group":"hole", "land":[[9,0,0],[4],[11,0,0]], "foes":[19.0]},
    "pillar": {"group":"hole", "land":[[8,0,0],[3],[3,1.1,1.1],[3],[10,0,0]], "foes":[22.0]},
    "islands": {"group":"hole", "land":[[8,0,0],[3],[4,0,0],[2],[5,0,0],[3],[9,0,0]], "foes":[29.0]},
    "terrace": {"group":"high", "land":[[6,0,0],[4,1.1,1.1],[16,2.2,2.2],[12,2.2,0],[4,0,0]], "spikes":[21.5], "foes":[16.0,32.0]},
    "valley": {"group":"high", "land":[[4,0,0],[8,0,-1.4667],[8,-1.4667,-1.4667],[8,-1.4667,0],[4,0,0]], "blocks":[[17.0,[0.7,1.0]]], "foes":[13.5,25.0]},
    "hill": {"group":"high", "land":[[3,0,0],[8,0,1.4667],[9,1.4667,1.4667],[3],[9,1.4667,1.4667],[8,1.4667,0],[3,0,0]], "foes":[14.0,29.0]},
    "bastion": {"group":"high", "land":[[6,0,0],[4,1.1,1.1],[12,2.2,2.2],[4],[8,1.1,1.1],[8,0,0]], "foes":[17.0,31.0]},
    "cliff": {"group":"high", "land":[[3,0,0],[12,0,2.2],[10,2.2,2.2],[4,1.1,1.1],[7,0,0]], "foes":[20.0,27.0]},
    "ridge": {"group":"high", "land":[[3,0,0],[4,0,0.7333],[4,0.7333,0.7333],[4,0.7333,1.4667],[6,1.4667,1.4667],[4,1.4667,0.7333],[4,0.7333,0.7333],[4,0.7333,0],[3,0,0]], "blocks":[[18.0,[0.7]]], "foes":[9.5,27.0]},
    "stairs": {"group":"small", "land":[[25,0,0]], "blocks":[[7.0,[0.6]],[9.0,[1.2]],[11.0,[1.8]],[13.0,[1.2]],[15.0,[0.6]]], "foes":[20.0]},
    "hurdles": {"group":"small", "land":[[28,0,0]], "blocks":[[6.0,[0.7,1.2]],[18.0,[0.7,1.2]]], "foes":[12.0]},
    "spikes": {"group":"small", "land":[[26,0,0]], "spikes":[8.0,16.0], "foes":[21.0]},
    "tower": {"group":"small", "land":[[24,0,0]], "blocks":[[8.0,[1.1]],[10.0,[2.2]]], "foes":[18.0]},
}
# Pieces per group in an easy course; six or seven in all. Normal adds one of
# each group in MORE, hard joins two mixes.
const MIXES := [
    {"water":1,"hole":2,"high":2,"small":1}, {"water":1,"hole":1,"high":2,"small":2},
    {"water":1,"hole":2,"high":2,"small":2}, {"water":1,"hole":1,"high":3,"small":1},
]
const MORE := {"hole":1,"high":1,"small":1}
# Encounters between the opening and the finishing guard: the easy six, or one
# for every piece and some second spots, going round the same list.
const FOES := ["guard","scout","archer","brute","scout","guard"]
const SECONDS := [0, 2, 4]

static func length(id: String) -> float:
    var total := 0.0
    for part: Array in PIECES[id]["land"]:
        total += part[0]
    return total

static func compose(seed_value: int, level: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var end: float = ENDS[level]
    var finish := end-FINISH
    var order := _pick(rng, level)
    var spare := roundi(finish-OPENING_END)
    for id: String in order:
        spare -= roundi(length(id))
    # Left-over metres become breathers of changing length between pieces.
    var rests := []
    rests.resize(order.size()+1)
    rests.fill(0)
    for i in range(spare):
        rests[rng.randi_range(0, order.size())] += 1
    var course := {"seed":seed_value, "level":level, "end":end, "order":order, "terrain":[], "gaps":[], "water":[],
        "blocks":[["CourtyardHurdle0",0.7,-3.0]], "spikes":[], "foes":[["guard",7.0]],
        "zones":[], "checkpoints":[]}
    var foes := []
    for i in range(FOES.size() if level == 0 else order.size()):
        foes.append(FOES[i % FOES.size()])
    _shuffle(rng, foes)
    var seconds := []
    var joints := []
    _land(course, START, OPENING_END, 0.0, 0.0)
    var z := OPENING_END
    for i in range(order.size()):
        var from := z
        _land(course, z, z+rests[i], 0.0, 0.0)
        z += rests[i]
        joints.append(z)
        var piece: Dictionary = PIECES[order[i]]
        var at := z
        for part: Array in piece["land"]:
            if part.size() == 1:
                course["gaps"].append(Vector2(at, at+part[0]))
                if piece["group"] == "water":
                    course["water"].append(Vector3(at, at+part[0], course["terrain"][-1][3]))
            else:
                _land(course, at, at+part[0], part[1], part[2])
            at += part[0]
        for block: Array in piece.get("blocks", []):
            course["blocks"].append(["JumpBlock%d" % int(z+block[0]), block[1][rng.randi() % block[1].size()], z+block[0]])
        for spot: float in piece.get("spikes", []):
            course["spikes"].append(z+spot)
        if i < foes.size():
            course["foes"].append([foes[i], z+piece["foes"][0]])
        if piece["foes"].size() > 1:
            seconds.append(z+piece["foes"][1])
        z = at
        course["zones"].append(Vector2(from, z))
    _land(course, z, end, 0.0, 0.0)
    course["zones"].append(Vector2(z, end))
    course["foes"].append(["guard",end-10.0])
    if level == 2:
        course["spikes"].append(finish+4.0)
    _shuffle(rng, seconds)
    for i in range(mini(SECONDS[level], seconds.size())):
        course["foes"].append([["scout","archer"][i % 2], seconds[i]])
    # The first joint is too close to the start to be worth a checkpoint.
    joints.pop_front()
    for k in range(roundi((end-60.0)/CHECKPOINT_EVERY)):
        var target := 60.0+CHECKPOINT_EVERY*k
        var best: float = joints[0]
        for joint: float in joints:
            if absf(joint-target) < absf(best-target):
                best = joint
        joints.erase(best)
        course["checkpoints"].append(best)
    course["checkpoints"].sort()
    return course

static func _pick(rng: RandomNumberGenerator, level: int) -> Array:
    var room: float = ENDS[level]-FINISH-OPENING_END
    while true:
        var mix: Dictionary = MIXES[rng.randi() % MIXES.size()].duplicate()
        var more: Dictionary = [{}, MORE, MIXES[rng.randi() % MIXES.size()]][level]
        for group: String in more:
            mix[group] += more[group]
        var picked := []
        var total := 0.0
        for group: String in mix:
            var pool := PIECES.keys().filter(func(id): return PIECES[id]["group"] == group)
            _shuffle(rng, pool)
            for i in range(mix[group]):
                picked.append(pool[i % pool.size()])
        for id: String in picked:
            total += length(id)
        if total > room or total < room-14.0-6.0*level:
            continue
        var order := WorldCourse.arrange(rng, picked, _family)
        if not order.is_empty():
            return order
    return []

# Water and dry holes play alike, so they never follow each other either.
static func _family(id: String) -> String:
    var group: String = PIECES[id]["group"]
    return "hole" if group == "water" else group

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
