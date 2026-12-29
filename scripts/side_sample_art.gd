extends RefCounted
# Side-view dressing of stage one: flat painted cut-outs from the backdrop.
# Everything stands behind the route (+X) or hangs on the walkway face (-X);
# nothing adds collision.
const Paint = preload("res://scripts/side_paint.gd")
const Course = preload("res://scripts/side_course.gd")
const END := Course.END_Z
# Each zone of the course gets one theme; a theme is a set of small groups
# [picture, offset, height in metres] and the free metres between groups.
const THEMES := {
    "garden": {"rest":[2.4,4.2], "groups":[[["pot",0.0,1.45]], [["pot",0.0,1.4],["cypress_b",2.1,2.9]], [["cypress_b",0.0,3.1]], [["pot",0.0,1.35],["cypress_a",2.2,3.4]]]},
    "grove": {"rest":[2.0,4.6], "groups":[[["cypress_a",0.0,3.9],["cypress_b",2.2,2.7]], [["cypress_b",0.0,2.5],["cypress_a",1.9,3.5],["cypress_b",3.9,2.9]], [["cypress_a",0.0,4.2]]]},
    "yard": {"rest":[2.4,4.6], "groups":[[["pot",0.0,1.4],["crate",2.3,0.68]], [["crate",0.0,0.72],["pot",2.4,1.35]], [["crate",0.0,0.72],["cypress_a",2.3,3.5]]]},
    "terrace": {"rest":[4.0,6.5], "groups":[[["pot",0.0,1.5]], [["cypress_a",0.0,3.3]], [["crate",0.0,0.72]], [["cypress_b",0.0,2.8],["pot",2.0,1.4]]]},
}
const PICTURES := ["pot","crate","cypress_a","cypress_b"]
const VINES := ["ivy_a","ivy_b","ivy_c"]
const AT_LEAST := 4 # Of every picture, so no course looks bare.
const HEIGHTS := {"pot":1.45, "crate":0.72, "cypress_a":3.7, "cypress_b":2.8}
const BARE := 9.0 # Metres without a picture before one more is tried.

static func build(game: Node3D, course: Dictionary) -> void:
    var root := Node3D.new()
    root.name = "SideArtSample"
    game.add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]
    for item in _props(course, game.side_ground_height, rng):
        # Rooted slightly behind the cap stones, so no cut edge shows.
        var x := 1.9 if item[0] in ["pot","crate"] else 3.4
        Paint.card(root, item[0], Vector3(x, game.side_ground_height(item[1])-0.04, item[1]), item[2], rng.randf() < 0.5)
    for item in _vines(course, rng):
        var height := _vine_size(item[0]).y
        Paint.card(root, item[0], Vector3(Paint.FACE_X-0.06, game.side_ground_height(item[1])+0.1-height, item[1]), height, rng.randf() < 0.5)
    game.set_meta("side_art_sample", true)

static func _props(course: Dictionary, ground: Callable, rng: RandomNumberGenerator) -> Array:
    var props := []
    var zones: Array = [Vector2(-13.0, course["zones"][0].x)]
    zones.append_array(course["zones"])
    var names := []
    for zone: Vector2 in zones:
        if names.is_empty():
            names = THEMES.keys()
            Course._shuffle(rng, names)
        var theme: Dictionary = THEMES[names.pop_back()]
        var z := zone.x+rng.randf_range(0.6, 2.0)
        var last := -1
        while z < zone.y-0.8:
            var pick: int = rng.randi() % theme["groups"].size()
            if pick == last:
                pick = (pick+1) % theme["groups"].size()
            last = pick
            var end := z
            for item: Array in theme["groups"][pick]:
                var at: float = z+item[1]
                if at < zone.y and _fits(item[0], at, course, ground, props):
                    props.append([item[0], at, item[2]*rng.randf_range(0.93, 1.07)])
                end = at
            z = end+rng.randf_range(theme["rest"][0], theme["rest"][1])
    # The finish is always dressed, whatever its theme left out.
    for id: String in ["cypress_a","cypress_b"]:
        if _fits(id, END-1.5, course, ground, props):
            props.append([id, END-1.5, 3.3])
    for id: String in PICTURES:
        var count := props.filter(func(item): return item[0] == id).size()
        for attempt in range(400):
            if count >= AT_LEAST:
                break
            var at := rng.randf_range(-12.0, 224.0)
            if _fits(id, at, course, ground, props):
                props.append([id, at, HEIGHTS[id]])
                count += 1
    _fill(course, ground, rng, props)
    return props

# One more picture in every long bare stretch where the route leaves room.
static func _fill(course: Dictionary, ground: Callable, rng: RandomNumberGenerator, props: Array) -> void:
    var z := -12.0
    var last := -13.0
    while z < END:
        for other: Array in props:
            if other[1] <= z:
                last = maxf(last, other[1])
        if z-last >= BARE*0.5 and not props.any(func(item): return item[1] > z and item[1] < last+BARE):
            var ids := PICTURES.duplicate()
            Course._shuffle(rng, ids)
            for id: String in ids:
                if _fits(id, z, course, ground, props):
                    props.append([id, z, HEIGHTS[id]*rng.randf_range(0.93, 1.07)])
                    break
        z += 0.5

static func _fits(id: String, z: float, course: Dictionary, ground: Callable, props: Array) -> bool:
    var low: bool = id in ["pot","crate"]
    if z > END-0.9:
        return false
    # Two metres of clear view at every jump edge.
    for gap: Vector2 in course["gaps"]:
        if z > gap.x-2.0 and z < gap.y+2.0:
            return false
    # A wide base needs level ground; a slim trunk may stand on a slope.
    var reach := 1.1 if low else 0.6
    for side: float in [-reach, reach]:
        if absf(ground.call(z+side)-ground.call(z)) > (0.02 if low else 0.15):
            return false
    if low:
        for block: Array in course["blocks"]:
            if absf(z-block[2]) < 2.2:
                return false
        for flag: float in course["checkpoints"]+[END-2.6, END-5.0]:
            if absf(z-flag) < 1.9:
                return false
    # Never crowded, and never the same picture twice in a row.
    var before := ["", -INF]
    var after := ["", INF]
    for other: Array in props:
        if absf(other[1]-z) < 1.7:
            return false
        if other[1] < z and other[1] > before[1]:
            before = other
        elif other[1] > z and other[1] < after[1]:
            after = other
    return before[0] != id and after[0] != id

# Greenery hanging over the walkway edge, always whole on one flat run.
static func _vines(course: Dictionary, rng: RandomNumberGenerator) -> Array:
    var vines := []
    var counts := {}
    var last := ""
    for run: Array in course["terrain"]:
        if run[2] != run[3]:
            continue
        var z: float = run[0]+rng.randf_range(0.3, 2.5)
        while z < run[1]-1.6:
            # The rarest picture that fits, but never the same twice running.
            var best := ""
            for id: String in VINES:
                if id != last and z+_vine_size(id).x <= run[1]-0.3 and (best == "" or counts.get(id, 0) < counts.get(best, 0)):
                    best = id
            if best == "":
                break
            var width := _vine_size(best).x
            vines.append([best, z+width*0.5])
            counts[best] = counts.get(best, 0)+1
            last = best
            z += width+rng.randf_range(2.0, 7.0)
    return vines

# Same scale as the painted stones: 164 image pixels per metre.
static func _vine_size(id: String) -> Vector2:
    return Paint.material(id).albedo_texture.get_size()/164.0
