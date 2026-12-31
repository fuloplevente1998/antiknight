extends RefCounted
# Where the playful parts of stages 2-10 stand. A pure function of the finished
# course: the same seed always gives the same places, and nothing already on
# the course is moved for them.

# How many of each kind on easy, normal and hard. Kinds in GAPS bridge or
# guard a jump gap, the wheel takes the place of one long ferry, the rest
# stands on level ground.
const MIX := {
    2: {"gate":[4,6,8]},
    3: {"gust":[4,6,8]},
    4: {"melt":[2,3,4], "ice":[4,5,6]},
    5: {"spout":[3,4,5], "steam":[3,4,5]},
    6: {"wheel":[1,1,1], "plank":[3,4,6]},
    7: {"torch":[5,7,9]},
    8: {"crumble":[4,6,8]},
    9: {"bush":[5,7,8]},
    10: {"catapult":[3,4,5], "spout":[2,3,4], "crumble":[2,3,4]},
    11: {"plank":[3,4,6], "gust":[2,3,4]},
    12: {"crumble":[3,5,7], "gust":[2,3,4]},
    13: {"torch":[5,7,9], "crumble":[2,3,4]},
    14: {"bush":[4,6,8], "plank":[3,4,5]},
    15: {"gust":[3,5,6], "crumble":[3,4,6]},
}
const GAPS := ["gust", "melt", "spout", "plank", "crumble"]
const ROOM := {"gate":0.8, "ice":2.6, "steam":0.8, "torch":0.6, "bush":1.4, "catapult":2.2} # Half length.
const CLEAR := 1.2 # Free ground kept on both sides.
const FIRST := 20.0
const LAST := 16.0
const LEVEL_BANKS := 0.9 # A bridge slopes that much at most.
const WHEEL_GAP := 7.5

static func draw(course: Dictionary) -> Array:
    var plan := []
    var number: int = course["stage"]
    var level: int = course["level"]
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course["seed"], number, level, "gimmicks"])
    var last: float = course["end"]-(LAST if number != 10 else 40.0)
    var gaps := _free_gaps(course, last)
    var mix: Dictionary = MIX.get(number, {})
    for kind: String in mix:
        var count: int = mix[kind][level]
        if kind == "wheel":
            var wide := _wheel_gap(course, last)
            if wide == Vector2.ZERO:
                # No long ferry on this course: one more swinging bridge.
                plan += _over(rng, course, gaps, "plank", 1)
            else:
                plan.append(_gap_item(course, "wheel", wide))
        elif kind in GAPS:
            plan += _over(rng, course, gaps, kind, count)
        else:
            plan += _ground(rng, course, plan, kind, count, last)
    if number == 6:
        # Few of its gaps lie level enough for a bridge: gates fill the count.
        var wanted: int = mix["wheel"][level]+mix["plank"][level]
        for attempt in range(4):
            if plan.size() < wanted:
                plan += _ground(rng, course, plan, "gate", wanted-plan.size(), last)
    plan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["z"] < b["z"])
    return plan

# Jump gaps without a ferry.
static func _free_gaps(course: Dictionary, last: float) -> Array:
    var free := []
    for gap: Vector2 in course["gaps"]:
        var open := gap.x > FIRST-4.0 and gap.y < last and gap.y-gap.x < 5.0
        for ferry: Array in course["ferries"]:
            open = open and (ferry[0] < gap.x-0.1 or ferry[0] > gap.y+0.1)
        if open:
            free.append(gap)
    return free

static func _wheel_gap(course: Dictionary, last: float) -> Vector2:
    for gap: Vector2 in course["gaps"]:
        var inside := 0
        for ferry: Array in course["ferries"]:
            inside += 1 if ferry[0] > gap.x and ferry[0] < gap.y else 0
        if inside == 1 and gap.y-gap.x > WHEEL_GAP and gap.y-gap.x < 9.0 and gap.y < last:
            return gap
    return Vector2.ZERO

static func _gap_item(course: Dictionary, kind: String, gap: Vector2) -> Dictionary:
    var near := bank(course, gap.x)
    var far := bank(course, gap.y)
    return {"kind":kind, "z":(gap.x+gap.y)*0.5, "z0":gap.x, "z1":gap.y, "y":minf(near, far), "far":far, "near":near}

static func _over(rng: RandomNumberGenerator, course: Dictionary, gaps: Array, kind: String, count: int) -> Array:
    var able := []
    for gap: Vector2 in gaps:
        if kind in ["gust", "spout"] or absf(bank(course, gap.x)-bank(course, gap.y)) < LEVEL_BANKS:
            able.append(gap)
    var picked := []
    for i in range(mini(count, able.size())):
        # One out of each stretch, so that they spread over the whole road.
        var from := able.size()*i/count if able.size() > count else i
        var to := able.size()*(i+1)/count if able.size() > count else i+1
        var gap: Vector2 = able[rng.randi_range(from, to-1)]
        gaps.erase(gap)
        picked.append(_gap_item(course, kind, gap))
    return picked

static func _ground(rng: RandomNumberGenerator, course: Dictionary, taken: Array, kind: String, count: int, last: float) -> Array:
    var half: float = ROOM[kind]
    var spots := []
    var z := FIRST
    while z < last:
        if clear(course, z, half+CLEAR, taken, kind):
            spots.append(z)
        z += 0.5
    var picked := []
    for i in range(count):
        var from := lerpf(FIRST, last, float(i)/count)
        var to := lerpf(FIRST, last, float(i+1)/count)
        var here := spots.filter(func(spot: float) -> bool: return spot >= from+2.0 and spot < to-2.0)
        if here.is_empty():
            continue
        var at: float = here[rng.randi_range(0, here.size()-1)]
        picked.append({"kind":kind, "z":at, "z0":at-half, "z1":at+half, "y":ground(course, at)})
    return picked

# Level ground with nothing else on it.
static func clear(course: Dictionary, z: float, half: float, taken: Array, kind := "") -> bool:
    var level := false
    for part: Array in course["terrain"]:
        level = level or (part[0] <= z-half and part[1] >= z+half and is_equal_approx(part[2], part[3]))
    if not level:
        return false
    for block: Array in course["blocks"]:
        if absf(float(block[0])-z) < half+1.6:
            return false
    for trap: Array in course["traps"]:
        if absf(float(trap[1])-z) < half+2.0:
            return false
    for banner: float in course["checkpoints"]:
        if absf(banner-z) < half+1.6:
            return false
    if kind != "torch":
        for foe: Array in course["foes"]:
            if absf(float(foe[1])-z) < half+(0.6 if kind in ["bush", "ice"] else 2.0):
                return false
        for part: Array in course.get("upper", []):
            if str(part[3]) == "step" and part[1] > z-half and part[0] < z+half:
                return false
    for other: Dictionary in taken:
        if other["z1"] > z-half-2.0 and other["z0"] < z+half+2.0:
            return false
    return true

static func ground(course: Dictionary, z: float) -> float:
    for part: Array in course["terrain"]:
        if part[0] <= z and part[1] >= z:
            return lerpf(part[2], part[3], (z-part[0])/maxf(0.001, part[1]-part[0]))
    return 0.0

# Height of the ground at the edge of a gap.
static func bank(course: Dictionary, edge: float) -> float:
    for part: Array in course["terrain"]:
        if absf(part[0]-edge) < 0.02:
            return part[2]
        if absf(part[1]-edge) < 0.02:
            return part[3]
    return 0.0
