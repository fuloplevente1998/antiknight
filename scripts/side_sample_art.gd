extends RefCounted
# Side-view dressing of stage one: flat painted cut-outs.
# Everything stands behind the route (+X) or hangs on the walkway face (-X);
# nothing adds collision.
const Upper = preload("res://scripts/upper_course.gd")
const Paint = preload("res://scripts/side_paint.gd")
const Course = preload("res://scripts/side_course.gd")
const WorldCourse = preload("res://scripts/side_world_course.gd")
# Every standing picture: height and width in metres. Trees grow further back;
# all others need level ground of their own width.
const PICTURES := {
    "planter": Vector2(1.3, 1.6), "urn": Vector2(1.7, 1.18), "statue": Vector2(2.6, 1.08),
    "lamp": Vector2(2.7, 0.9), "brazier": Vector2(1.9, 1.12), "barrel": Vector2(1.1, 0.98),
    "crate": Vector2(1.0, 1.04), "balustrade": Vector2(0.95, 2.5), "roses": Vector2(1.15, 2.3),
    "signpost": Vector2(1.55, 1.06), "cypress_a": Vector2(3.6, 1.1), "cypress_b": Vector2(3.2, 1.3),
    "lion": Vector2(2.4, 1.48), "fountain": Vector2(2.6, 3.56), "great_banner": Vector2(3.3, 1.77),
    "flower_urn": Vector2(2.0, 1.29), "fire_bowl": Vector2(1.55, 0.82), "cargo": Vector2(1.55, 2.82),
    "palisade": Vector2(1.3, 2.02), "arch": Vector2(3.1, 4.47),
}
const TREES := ["cypress_a", "cypress_b"]
# Big sights stay rare: they only come with their own groups.
const LANDMARKS := ["fountain", "arch"]
# Burning pictures: size of the flame, and its foot as a share of the height.
const FLAMES := {"brazier": Vector2(0.95, 0.9), "fire_bowl": Vector2(0.85, 0.96)}
const MIRRORED := ["planter", "lamp", "barrel", "roses", "cypress_a", "cypress_b", "ivy_a", "ivy_b", "flower_urn", "palisade", "cargo"]
# Each zone of the course gets one theme; a theme is a set of small groups
# [picture, offset] and the free metres between groups.
const THEMES := {
    "garden": {"rest":[2.4,4.2], "groups":[[["roses",0.0],["cypress_b",2.3]], [["planter",0.0],["cypress_a",2.2]], [["urn",0.0],["balustrade",2.2],["planter",4.6]], [["statue",0.0],["roses",2.3]], [["flower_urn",0.0],["fountain",3.0],["flower_urn",6.0]], [["arch",0.0],["roses",4.0]]]},
    "grove": {"rest":[2.2,4.6], "groups":[[["cypress_a",0.0],["cypress_b",2.1]], [["cypress_b",0.0],["roses",2.1],["cypress_a",4.0]], [["signpost",0.0],["cypress_a",2.0]], [["cypress_b",0.0],["arch",2.9],["cypress_a",5.8]], [["lion",0.0],["cypress_b",2.2]]]},
    "yard": {"rest":[2.4,4.6], "groups":[[["barrel",0.0],["crate",1.8]], [["crate",0.0],["lamp",1.9]], [["signpost",0.0],["barrel",2.0]], [["brazier",0.0],["cypress_b",2.2]], [["cargo",0.0],["palisade",2.8]], [["palisade",0.0],["great_banner",2.3]], [["great_banner",0.0],["cargo",2.7]]]},
    "terrace": {"rest":[3.4,5.6], "groups":[[["urn",0.0],["balustrade",2.1],["statue",4.2]], [["brazier",0.0],["balustrade",2.2]], [["lamp",0.0],["planter",2.0]], [["cypress_a",0.0],["urn",2.0]], [["fire_bowl",0.0],["lion",1.9],["fire_bowl",3.8]], [["great_banner",0.0],["flower_urn",2.2],["great_banner",4.4]]]},
}
const HANGING := ["ivy_a","ivy_b","banner"]
const AT_LEAST := 3 # Of every picture where the course is long enough.
const BARE := 9.0 # Metres without a picture before one more is tried.

static func build(game: Node3D, course: Dictionary) -> void:
    var root := Node3D.new()
    root.name = "SideArtSample"
    game.add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]
    for item in _props(course, game.side_ground_height, rng):
        # Rooted slightly behind the cap stones, so no cut edge shows.
        var x := 3.4 if item[0] in TREES else 1.9
        var card := Paint.card(root, item[0], Vector3(x, game.side_ground_height(item[1])-0.04, item[1]), item[2], _mirror(item[0], rng))
        if FLAMES.has(item[0]):
            Paint.flame(card, Vector3(0.02, item[2]*FLAMES[item[0]].y, 0), FLAMES[item[0]].x, rng.randf())
    for item in _vines(course, rng):
        var height := _vine_size(item[0]).y
        Paint.card(root, item[0], Vector3(Paint.FACE_X-0.06, game.side_ground_height(item[1])+0.1-height, item[1]), height, _mirror(item[0], rng))
    game.set_meta("side_art_sample", true)

# Lettered, armed or lit-from-one-side pictures keep their painted direction.
static func _mirror(id: String, rng: RandomNumberGenerator) -> bool:
    return id in MIRRORED and rng.randf() < 0.5

# The same mix of pictures for the 3D view, as [picture, z]; `sizes` holds
# height, width and kind like the data of the other worlds.
static func standing(course: Dictionary, rng: RandomNumberGenerator) -> Array:
    var ground := func(z: float) -> float: return WorldCourse.height_at(course, z)
    return _props(course, ground, rng).map(func(item): return [item[0], item[1]])

static func sizes() -> Dictionary:
    var props := {}
    for id: String in PICTURES:
        props[id] = [PICTURES[id].x, PICTURES[id].y, "tall" if id in TREES else "low"]
    return props

static func _props(course: Dictionary, ground: Callable, rng: RandomNumberGenerator) -> Array:
    var props := []
    var zones: Array = [Vector2(-13.0, course["zones"][0].x)]
    zones.append_array(course["zones"])
    # The widest pictures choose their level ground first.
    for id: String in LANDMARKS+["cargo"]:
        _ensure(id, 1, course, ground, rng, props)
    var names := []
    for zone: Vector2 in zones:
        if names.is_empty():
            names = THEMES.keys()
            Upper.shuffle(rng, names)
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
                    props.append([item[0], at, _tall(item[0], rng)])
                end = at
            z = end+rng.randf_range(theme["rest"][0], theme["rest"][1])
    # The finish is always dressed, whatever its theme left out.
    for id: String in TREES:
        if _fits(id, course["end"]-1.5, course, ground, props):
            props.append([id, course["end"]-1.5, 3.3])
    # Round by round, so a short course still shows a little of everything.
    for enough in range(1, AT_LEAST+1):
        for id: String in PICTURES:
            if id not in LANDMARKS:
                _ensure(id, enough, course, ground, rng, props)
    _fill(course, ground, rng, props)
    return props

# Adds copies at random places until the course has `enough` of a picture.
static func _ensure(id: String, enough: int, course: Dictionary, ground: Callable, rng: RandomNumberGenerator, props: Array) -> void:
    var count := props.filter(func(item): return item[0] == id).size()
    for attempt in range(400):
        if count >= enough:
            return
        var at := rng.randf_range(-12.0, course["end"]-1.0)
        if _fits(id, at, course, ground, props):
            props.append([id, at, _tall(id, rng)])
            count += 1
    # No room left: it takes the place of one of the many trees.
    for i in range(props.size()-1, -1, -1):
        if count >= enough:
            return
        var tree: Array = props[i]
        if tree[0] not in TREES or props.filter(func(item): return item[0] == tree[0]).size() <= AT_LEAST:
            continue
        props.remove_at(i)
        if _fits(id, tree[1], course, ground, props):
            props.append([id, tree[1], _tall(id, rng)])
            count += 1
        else:
            props.insert(i, tree)

# One more picture in every long bare stretch where the route leaves room.
static func _fill(course: Dictionary, ground: Callable, rng: RandomNumberGenerator, props: Array) -> void:
    var z := -12.0
    var last := -13.0
    while z < course["end"]:
        for other: Array in props:
            if other[1] <= z:
                last = maxf(last, other[1])
        if z-last >= BARE*0.5 and not props.any(func(item): return item[1] > z and item[1] < last+BARE):
            var ids := PICTURES.keys().filter(func(id): return id not in LANDMARKS)
            Upper.shuffle(rng, ids)
            for id: String in ids:
                if _fits(id, z, course, ground, props):
                    props.append([id, z, _tall(id, rng)])
                    break
        z += 0.5

# Plants vary in size, made things hardly.
static func _tall(id: String, rng: RandomNumberGenerator) -> float:
    var play := 0.08 if id in TREES+["roses"] else 0.02
    return PICTURES[id].x*rng.randf_range(1.0-play, 1.0+play)

static func _fits(id: String, z: float, course: Dictionary, ground: Callable, props: Array) -> bool:
    var low: bool = id not in TREES
    if z > course["end"]-0.9:
        return false
    # Two metres of clear view at every jump edge.
    for gap: Vector2 in course["gaps"]:
        if z > gap.x-2.0 and z < gap.y+2.0:
            return false
    # A wide base needs level ground; a slim trunk may stand on a slope.
    var reach := maxf(1.1, PICTURES[id].y*0.5+0.1) if low else 0.6
    for side: float in [-reach, reach]:
        if absf(ground.call(z+side)-ground.call(z)) > (0.02 if low else 0.15):
            return false
    if low:
        for block: Array in course["blocks"]:
            if absf(z-block[2]) < 1.3+maxf(0.9, PICTURES[id].y*0.5):
                return false
        for flag: float in course["checkpoints"]+[course["end"]-2.6]:
            if absf(z-flag) < 1.1+maxf(0.8, PICTURES[id].y*0.5):
                return false
    # Never crowded, and never the same picture twice in a row.
    var before := ["", -INF]
    var after := ["", INF]
    for other: Array in props:
        var apart := 1.7 if id in TREES or other[0] in TREES else maxf(1.7, (PICTURES[id].y+PICTURES[other[0]].y)*0.5+0.15)
        if absf(other[1]-z) < apart:
            return false
        if other[1] < z and other[1] > before[1]:
            before = other
        elif other[1] > z and other[1] < after[1]:
            after = other
    return before[0] != id and after[0] != id

# Greenery and banners hanging over the walkway edge, always whole on one flat run.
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
            for id: String in HANGING:
                if id != last and z+_vine_size(id).x <= run[1]-0.3 and (best == "" or counts.get(id, 0) < counts.get(best, 0)):
                    best = id
            if best == "":
                break
            var width := _vine_size(best).x
            # Nothing hangs in front of a trap: its blades must stay readable.
            var trap := -1.0
            for spike: float in course["spikes"]:
                if z < spike+1.2 and z+width > spike-1.2:
                    trap = spike
            if trap > 0.0:
                z = trap+1.3
                continue
            vines.append([best, z+width*0.5])
            counts[best] = counts.get(best, 0)+1
            last = best
            z += width+rng.randf_range(2.0, 7.0)
    return vines

# The tool saves every picture at 160 pixels per metre.
static func _vine_size(id: String) -> Vector2:
    return Paint.material(id).albedo_texture.get_size()/160.0
