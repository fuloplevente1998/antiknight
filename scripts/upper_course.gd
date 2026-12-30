extends RefCounted
# Draws the second route of any side-view course into course["upper"] and
# course["upper_archers"]. No nodes here; upper_way.gd builds it.
# `low` and `high` of a grid are ground heights every CELL metres, without and
# with the blocks on it; `blocks` holds [z, top], `closed` what no fall may end in.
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

# Draws the upper route with its own dice, so the lower one of a seed never
# changes. One chain between two checkpoints (two on easy): steps up, a run of
# platforms, a drop back down. No hole up there is over a pit or a trap.
static func draw(course: Dictionary, height_at: Callable, start: float, finish: float) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course["seed"], course["level"], "upper"])
    var level: int = course["level"]
    var grid := _grid(course, height_at, start)
    var bounds: Array = [9.0-FLAG_ROOM]+course["checkpoints"]+[finish+FLAG_ROOM]
    var chains := []
    for i in range(bounds.size()-1):
        var lo: float = bounds[i]+FLAG_ROOM
        var hi: float = bounds[i+1]-FLAG_ROOM
        var found := []
        if level == 0 and hi-lo >= 30.0:
            var mid := roundf((lo+hi)*0.5)
            found = [_way(level, grid, rng, lo, mid-1.0), _way(level, grid, rng, mid+1.0, hi)]
        if found.is_empty() or found[0].is_empty() or found[1].is_empty():
            found = [_way(level, grid, rng, lo, hi)]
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
    shuffle(rng, posts)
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

static func _grid(course: Dictionary, height_at: Callable, start: float) -> Dictionary:
    var low := PackedFloat32Array()
    for i in range(int((course["end"]-start)/CELL)+1):
        low.append(height_at.call(course, start+i*CELL))
    var high := low.duplicate()
    var blocks := []
    for block: Array in course["blocks"]:
        # Stage one names its blocks: [name, height, z]; the others are [z, height].
        var z: float = block[2] if block.size() > 2 else block[0]
        var top: float = height_at.call(course, z)+block[1]
        blocks.append([z, top])
        for i in range(maxi(0, ceili((z-1.0-start)/CELL)), mini(high.size(), floori((z+1.0-start)/CELL)+1)):
            high[i] = maxf(high[i], top)
    var closed: Array = course["gaps"].duplicate()
    for trap in course.get("spikes", [])+course.get("traps", []):
        var z: float = trap[1] if trap is Array else trap
        closed.append(Vector2(z-1.0, z+1.0))
    return {"start":start, "low":low, "high":high, "blocks":blocks, "closed":closed}

# Smallest and largest height from `a` to `b`.
static func _range(grid: Dictionary, row: String, a: float, b: float) -> Vector2:
    var samples: PackedFloat32Array = grid[row]
    var start: float = grid["start"]
    var out := Vector2(INF, -INF)
    for i in range(maxi(0, floori((a-start)/CELL)), mini(samples.size(), ceili((b-start)/CELL)+1)):
        out.x = minf(out.x, samples[i])
        out.y = maxf(out.y, samples[i])
    return out

# No pit (and no trap, with its own width) reaches into [a, b].
static func _safe(grid: Dictionary, a: float, b: float) -> bool:
    return not grid["closed"].any(func(span: Vector2): return a < span.y and b > span.x)

# One chain between `lo` and `hi`: steps, platforms and a clean way down.
static func _way(level: int, grid: Dictionary, rng: RandomNumberGenerator, lo: float, hi: float) -> Array:
    var last := hi
    while last > lo+6.0 and not _safe(grid, last-0.5, last+6.5):
        last -= 0.5
    # A crowded stretch (stairs, twin pits) gets steps standing closer to them.
    for tight: bool in [false, true]:
        var from := lo+STEP_LENGTH+STEP_SPACE
        while from <= last-6.0:
            var run := _run(level, grid, rng, from, last)
            var steps := _steps(grid, lo, from, run[0][2], tight)
            if not steps.is_empty():
                return steps+run
            from += CELL
    return []

static func _run(level: int, grid: Dictionary, rng: RandomNumberGenerator, from: float, to: float) -> Array:
    var width: float = UPPER_WIDTH[level]
    var hole: Vector2 = UPPER_HOLE[level]
    var run := []
    var z := from
    while z < to-0.01:
        var span: float = width*rng.randi_range(UPPER_SPANS[level].x, UPPER_SPANS[level].y)
        if to-(z+span) < width+hole.x:
            span = to-z
        var over := _range(grid, "low", z-0.5, z+span+0.5).y+UPPER_CLEAR
        over = maxf(over, _range(grid, "high", z-4.5, z+span+4.5).y+UPPER_OVER)
        run.append([z, z+span, ceilf(over*20.0-0.001)/20.0, "walk"])
        z += span
        if z < to-0.01 and rng.randf() < UPPER_HOLES[level]:
            var gap := snappedf(rng.randf_range(hole.x, hole.y), 0.1)
            # A missed leap drops several metres further on, or back.
            if to-(z+gap) >= width and _safe(grid, minf(z-0.5, z+gap-3.0), maxf(z+gap+0.5, z+6.0)):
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
static func _steps(grid: Dictionary, lo: float, from: float, top: float, tight: bool) -> Array:
    # The first step is measured from the lowest ground under it.
    var count := 1
    var base := 0.0
    while count < 4:
        var first := from-count*(STEP_LENGTH+STEP_SPACE)
        base = _range(grid, "low", first, first+STEP_LENGTH).x
        if (top-base)/(count+1) <= STEP_RISE:
            break
        count += 1
    var steps := []
    for i in range(count):
        var z1 := from-STEP_SPACE-(count-1-i)*(STEP_LENGTH+STEP_SPACE)
        var z0 := z1-STEP_LENGTH
        var height := base+(top-base)*(i+1)/(count+1)
        if z0 < lo or height-base > 1.6 and i == 0 or not _safe(grid, z0-(0.3 if tight else 1.5), z1+(0.3 if tight else 1.5)):
            return []
        for block: Array in grid["blocks"]:
            if block[0]+1.0 > z0-0.5 and block[0]-1.0 < z1+0.5:
                if not tight or height < block[1]+0.8:
                    return []
        var under := _range(grid, "low", z0, z1)
        if height-under.y < 0.8:
            return []
        steps.append([z0, z1, snappedf(height, 0.01), "step"])
    return steps

static func shuffle(rng: RandomNumberGenerator, items: Array) -> void:
    for i in range(items.size()-1, 0, -1):
        var j := rng.randi_range(0, i)
        var held = items[i]
        items[i] = items[j]
        items[j] = held
