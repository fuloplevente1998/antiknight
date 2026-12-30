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
# The second route (course["upper"]): one-way platforms [z0, z1, top, kind],
# kind "step" | "walk" | "tower". Per level: own platform width (a run is a
# multiple of it), hole lengths, chance of a hole and archers up there.
const UPPER_WIDTH := [3.0, 2.4, 1.8]
const UPPER_HOLE := [Vector2(0.9,1.5), Vector2(1.2,2.2), Vector2(1.8,3.0)]
const UPPER_HOLES := [0.45, 0.7, 0.9]
const UPPER_SPANS := [Vector2i(2,3), Vector2i(1,3), Vector2i(1,2)]
const UPPER_ARCHERS := [0, 1, 2]
const UPPER_CLEAR := 3.0 # Over the ground right under a platform.
const UPPER_OVER := 2.35 # Over anything a leap below may start from (a jump is 2.1).
const UPPER_RISE := 1.5 # Most one platform stands above its neighbour.
const STEP_RISE := 1.55
const STEP_LENGTH := 1.8
const STEP_SPACE := 0.7
const FLAG_ROOM := 2.5
const CELL := 0.5 # Grid of the height samples.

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
    _upper(course)
    return course

# Draws the upper route with its own dice, so the lower one of a seed never
# changes. One chain between two checkpoints (two on easy): steps up, a run of
# platforms, a drop back down. No hole up there is over a pit or a trap.
static func _upper(course: Dictionary) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course["seed"], course["level"], "upper"])
    var level: int = course["level"]
    var grid := _grid(course)
    var bounds: Array = [9.0-FLAG_ROOM]+course["checkpoints"]+[course["end"]-7.0+FLAG_ROOM]
    var chains := []
    for i in range(bounds.size()-1):
        var lo: float = bounds[i]+FLAG_ROOM
        var hi: float = bounds[i+1]-FLAG_ROOM
        var found := []
        if level == 0 and hi-lo >= 30.0:
            var mid := roundf((lo+hi)*0.5)
            found = [_way(course, grid, rng, lo, mid-1.0), _way(course, grid, rng, mid+1.0, hi)]
        if found.is_empty() or found[0].is_empty() or found[1].is_empty():
            found = [_way(course, grid, rng, lo, hi)]
        for chain: Array in found:
            if not chain.is_empty():
                chains.append(chain)
    # Archers hold the far end of a long run, never in the first chain.
    var posts := []
    for i in range(1, chains.size()):
        for part: Array in chains[i]:
            if part[3] == "walk" and part[1]-part[0] >= 3.6:
                posts.append([i, part])
    var archers := []
    var taken := []
    _shuffle(rng, posts)
    for strict: bool in [true, false]:
        for post: Array in posts:
            if archers.size() < UPPER_ARCHERS[level] and post[1][3] == "walk" and not (strict and post[0] in taken):
                taken.append(post[0])
                post[1][3] = "tower"
                archers.append(post[1][1]-1.3)
    # Every other chain gets a tower of its own as a landmark.
    for i in range(chains.size()):
        if i in taken:
            continue
        var best := []
        for part: Array in chains[i]:
            if part[3] == "walk" and (best.is_empty() or part[1]-part[0] > best[1]-best[0]):
                best = part
        if not best.is_empty() and best[1]-best[0] >= 3.6:
            best[3] = "tower"
    archers.sort()
    var upper := []
    for chain: Array in chains:
        upper.append_array(chain)
    course["upper"] = upper
    course["upper_archers"] = archers

# Ground height every CELL metres, without and with the blocks standing on it.
static func _grid(course: Dictionary) -> Dictionary:
    var low := PackedFloat32Array()
    for i in range(int((course["end"]-START)/CELL)+1):
        low.append(WorldCourse.height_at(course, START+i*CELL))
    var high := low.duplicate()
    for block: Array in course["blocks"]:
        var top: float = WorldCourse.height_at(course, block[2])+block[1]
        for i in range(maxi(0, ceili((block[2]-1.0-START)/CELL)), mini(high.size(), floori((block[2]+1.0-START)/CELL)+1)):
            high[i] = maxf(high[i], top)
    return {"low":low, "high":high}

# Smallest and largest of the samples from `a` to `b`.
static func _range(samples: PackedFloat32Array, a: float, b: float) -> Vector2:
    var out := Vector2(INF, -INF)
    for i in range(maxi(0, floori((a-START)/CELL)), mini(samples.size(), ceili((b-START)/CELL)+1)):
        out.x = minf(out.x, samples[i])
        out.y = maxf(out.y, samples[i])
    return out

# No pit (and no trap, with its own width) reaches into [a, b].
static func _safe(course: Dictionary, a: float, b: float) -> bool:
    for gap: Vector2 in course["gaps"]:
        if a < gap.y and b > gap.x:
            return false
    for trap: float in course["spikes"]:
        if a < trap+1.0 and b > trap-1.0:
            return false
    return true

# One chain between `lo` and `hi`: steps, platforms and a clean way down.
static func _way(course: Dictionary, grid: Dictionary, rng: RandomNumberGenerator, lo: float, hi: float) -> Array:
    var last := hi
    while last > lo+6.0 and not _safe(course, last-0.5, last+6.5):
        last -= 0.5
    # A crowded stretch (stairs, twin pits) gets steps standing closer to them.
    for tight: bool in [false, true]:
        var from := lo+STEP_LENGTH+STEP_SPACE
        while from <= last-6.0:
            var run := _run(course, grid, rng, from, last)
            var steps := _steps(course, grid, lo, from, run[0][2], tight)
            if not steps.is_empty():
                return steps+run
            from += CELL
    return []

static func _run(course: Dictionary, grid: Dictionary, rng: RandomNumberGenerator, from: float, to: float) -> Array:
    var level: int = course["level"]
    var width: float = UPPER_WIDTH[level]
    var hole: Vector2 = UPPER_HOLE[level]
    var run := []
    var z := from
    while z < to-0.01:
        var span: float = width*rng.randi_range(UPPER_SPANS[level].x, UPPER_SPANS[level].y)
        if to-(z+span) < width+hole.x:
            span = to-z
        var over := _range(grid["low"], z-0.5, z+span+0.5).y+UPPER_CLEAR
        over = maxf(over, _range(grid["high"], z-4.5, z+span+4.5).y+UPPER_OVER)
        run.append([z, z+span, ceilf(over*20.0-0.001)/20.0, "walk"])
        z += span
        if z < to-0.01 and rng.randf() < UPPER_HOLES[level]:
            var gap := snappedf(rng.randf_range(hole.x, hole.y), 0.1)
            # A missed leap drops several metres further on, or back.
            if to-(z+gap) >= width and _safe(course, minf(z-0.5, z+gap-3.0), maxf(z+gap+0.5, z+6.0)):
                z += gap
    for i in range(1, run.size()):
        run[i][2] = maxf(run[i][2], run[i-1][2]-UPPER_RISE)
    for i in range(run.size()-2, -1, -1):
        run[i][2] = maxf(run[i][2], run[i+1][2]-UPPER_RISE)
    for i in range(run.size()-1, 0, -1):
        if run[i][0]-run[i-1][1] < 0.01 and absf(run[i][2]-run[i-1][2]) < 0.01:
            run[i-1][1] = run[i][1]
            run.remove_at(i)
    return run

# Stepping stones up to a run starting at `from` with its top at `top`; empty
# if they would stand too high or in the way of a leap on the lower route.
static func _steps(course: Dictionary, grid: Dictionary, lo: float, from: float, top: float, tight: bool) -> Array:
    # The first step is measured from the lowest ground under it.
    var count := 1
    var base := 0.0
    while count < 4:
        var first := from-count*(STEP_LENGTH+STEP_SPACE)
        base = _range(grid["low"], first, first+STEP_LENGTH).x
        if (top-base)/(count+1) <= STEP_RISE:
            break
        count += 1
    var steps := []
    for i in range(count):
        var z1 := from-STEP_SPACE-(count-1-i)*(STEP_LENGTH+STEP_SPACE)
        var z0 := z1-STEP_LENGTH
        var height := base+(top-base)*(i+1)/(count+1)
        if z0 < lo or height-base > 1.6 and i == 0 or not _safe(course, z0-(0.3 if tight else 1.5), z1+(0.3 if tight else 1.5)):
            return []
        for block: Array in course["blocks"]:
            if block[2]+1.0 > z0-0.5 and block[2]-1.0 < z1+0.5:
                if not tight or height < WorldCourse.height_at(course, block[2])+block[1]+0.8:
                    return []
        var under := _range(grid["low"], z0, z1)
        if height-under.y < 0.8:
            return []
        steps.append([z0, z1, snappedf(height, 0.01), "step"])
    return steps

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
