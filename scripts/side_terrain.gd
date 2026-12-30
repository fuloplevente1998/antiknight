extends RefCounted
# How the stretches of a course meet, shared by the side view and the 3D view.
# `parts` is a list of [start, end, height at start, height at end].
const BEND := 1.4 # Longest reach of the rounding where the slope changes.
const DRIFT := 0.04 # The rounding stays this close to the collision line.

# How part `i` joins the one before it: ["gap"], ["step", height], ["bend",
# change of the slope, reach of the rounding] or ["flat"].
static func joint(parts: Array, i: int) -> Array:
    if i <= 0 or i >= parts.size():
        return ["flat"]
    var a: Array = parts[i-1]
    var b: Array = parts[i]
    if a[1] < b[0]-0.01:
        return ["gap"]
    if absf(b[2]-a[3]) > 0.05:
        return ["step", b[2]-a[3]]
    var turn: float = (b[3]-b[2])/(b[1]-b[0])-(a[3]-a[2])/(a[1]-a[0])
    if absf(turn) < 0.01:
        return ["flat"]
    return ["bend", turn, minf(minf(BEND, 4.0*DRIFT/absf(turn)), 0.45*minf(a[1]-a[0], b[1]-b[0]))]

# Where part `i` has to be cut: its ends and the rounding of its bends.
static func rows(parts: Array, i: int) -> Array:
    var part: Array = parts[i]
    var out := [part[0], part[1]]
    var enter := joint(parts, i)
    var leave := joint(parts, i+1)
    if enter[0] == "bend":
        out.append(part[0]+enter[2])
    if leave[0] == "bend":
        out.append(part[1]-leave[2])
    return out

# All cuts in order, without doubles, inside the stretch from `a` to `b`.
static func cuts(all: Array, a := -INF, b := INF) -> Array:
    var sorted := all.filter(func(z: float) -> bool: return z > a-0.001 and z < b+0.001)
    sorted.sort()
    var out := [sorted[0]]
    for z: float in sorted:
        if z-out[-1] > 0.01:
            out.append(z)
    return out

# The walkway on part `i`; its bends are rounded by a few centimetres.
static func path_at(parts: Array, i: int, z: float) -> float:
    var part: Array = parts[i]
    var height: float = lerpf(part[2], part[3], (z-part[0])/(part[1]-part[0]))
    for k in range(2):
        var meet := joint(parts, i+k)
        if meet[0] == "bend":
            height += meet[1]*pow(maxf(0.0, meet[2]-absf(z-part[k])), 2.0)/(4.0*meet[2])
    return height
