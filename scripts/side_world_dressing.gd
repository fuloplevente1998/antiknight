extends RefCounted
# Dressing of stages 2-10: painted cut-outs behind the route (+X) and hangings
# on the walkway face (-X). Nothing here collides, and nothing stands where it
# could hide a trap, a gap, a banner or the start of a climb.
const Upper = preload("res://scripts/upper_course.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Course = preload("res://scripts/side_world_course.gd")
const TREE_X := 3.4
const BIG_X := 2.8 # Wide landmarks: gates, mills, siege engines.
const PROP_X := 1.9
const TREE_SHARE := 0.22 # How often a tall picture is tried first.
const BIG_SHARE := 0.32
const MIRRORED := ["ciprus","rozsaiv","fenyo_1","fenyo_2","fenyo","almafa","szaraz_fa_1","szaraz_fa_2","szikla","szikla_1","szikla_2","hokupac","buza","napraforgo","pafrany","tusko","farakas","hordo","lada","gomb_bokor","soveny","jegkristaly_1","jegkristaly_2","csontpolc","urnak","pavilon","pergola","kristalycsoport","ullo_zaszlo","buzatabla","napraforgok","koponyas_zaszlo","torott_oszlop","tepett_zaszlo","sziklatu","szarvas_zaszlo","paliszadfal","oregfenyo","koronas_zaszlo"]
const LEFT_OUT := ["lapat"] # Windmill sails without a mill to turn on.

static func build(game: Node3D, number: int, course: Dictionary) -> void:
    var root := Node3D.new()
    root.name = "SideWorldDressing"
    game.add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]*7+number
    var props := pictures()
    var flames: Dictionary = Worlds.WORLDS[number]["flames"]
    for item: Array in standing(course, props, rng):
        var size: Array = props[item[0]]
        var ground := Course.height_at(course, item[1])
        var x: float = {"tall": TREE_X, "big": BIG_X}.get(size[2], PROP_X)
        Paint.card(root, item[0], Vector3(x, ground-0.05, item[1]), size[0], item[0] in MIRRORED and rng.randf() < 0.5)
        if flames.has(item[0]):
            Pit.flame(root, Vector3(x-0.02, ground+size[0]-0.22, item[1]), flames[item[0]], rng.randf())
    for item: Array in hanging(course, props, rng):
        var height: float = props[item[0]][0]
        Paint.card(root, item[0], Vector3(Paint.FACE_X-0.06, Course.height_at(course, item[1])+0.06-height, item[1]), height, rng.randf() < 0.5)

# The world's first pictures and the landmarks that joined them.
static func pictures() -> Dictionary:
    var props: Dictionary = Paint.world["props"].duplicate()
    props.merge(Paint.world["muse"])
    return props

# [picture, z] along the whole course. Every picture stands somewhere.
static func standing(course: Dictionary, props: Dictionary, rng: RandomNumberGenerator) -> Array:
    var big := props.keys().filter(func(id): return props[id][2] == "big")
    var tall := props.keys().filter(func(id): return props[id][2] == "tall")
    var low := props.keys().filter(func(id): return props[id][2] == "low" and not id in LEFT_OUT)
    var placed := []
    var used := {}
    var edge := -100.0 # Right edge of the last picture.
    var end: float = course["terrain"][-1][1]
    var z := -22.0
    while z < end+8.0:
        var share := rng.randf()
        var pool: Array = tall if share < TREE_SHARE else (big if share < TREE_SHARE+BIG_SHARE else low)
        # The least seen picture first, chance breaks the ties.
        var ranked := pool.duplicate()
        Upper.shuffle(rng, ranked)
        ranked.sort_custom(func(a, b): return used.get(a, 0) < used.get(b, 0))
        var chosen := ""
        for id: String in ranked:
            var half: float = props[id][1]*0.5
            var recent := placed.slice(-2).any(func(item): return item[0] == id)
            if not recent and z-half*0.8 > edge and _fits(course, z, half, props[id][2] == "tall"):
                chosen = id
                break
        if chosen == "":
            z += 0.7
            continue
        placed.append([chosen, z])
        used[chosen] = used.get(chosen, 0)+1
        edge = z+props[chosen][1]*0.5
        z = edge+rng.randf_range(0.7, 3.6)
    # The widest first: they find the fewest places.
    var missing := (big+tall+low).filter(func(id): return not used.has(id))
    missing.sort_custom(func(a, b): return props[a][1] > props[b][1])
    for id: String in missing:
        _ensure(id, course, props, rng, placed)
    return placed

# Finds a place for a picture the row left out: an open one, or one taken by
# pictures that stand elsewhere too.
static func _ensure(id: String, course: Dictionary, props: Dictionary, rng: RandomNumberGenerator, placed: Array) -> void:
    var half: float = props[id][1]*0.5
    var spots := range(-18, int(course["terrain"][-1][1]*2.0))
    Upper.shuffle(rng, spots)
    var fewest := 100
    var best := 0.0
    for spot: int in spots:
        var z := spot*0.5
        if not _fits(course, z, half, props[id][2] == "tall"):
            continue
        var lost := {}
        for item: Array in _beside(z, half, props, placed):
            lost[item[0]] = lost.get(item[0], 0)+1
        var spare := lost.keys().all(func(other): return placed.filter(func(item): return item[0] == other).size() > lost[other])
        if spare and lost.size() < fewest:
            fewest = lost.size()
            best = z
            if fewest == 0:
                break
    if fewest == 100:
        return
    for item: Array in _beside(best, half, props, placed):
        placed.erase(item)
    placed.append([id, best])

static func _beside(z: float, half: float, props: Dictionary, placed: Array) -> Array:
    return placed.filter(func(item): return absf(item[1]-z) < half+props[item[0]][1]*0.5)

static func _fits(course: Dictionary, z: float, half: float, tall: bool) -> bool:
    var reach := 0.6 if tall else maxf(1.0, half+0.1)
    var ground := Course.height_at(course, z)
    if absf(Course.height_at(course, z-reach)-ground) > 0.01 or absf(Course.height_at(course, z+reach)-ground) > 0.01:
        return false
    # Nothing leans over the edge of a gap or into a higher terrace.
    for gap: Vector2 in course["gaps"]:
        if z+reach > gap.x-0.5 and z-reach < gap.y+0.5:
            return false
    for block: Array in course["blocks"]:
        if absf(z-block[0]) < 1.3+minf(half, 1.2):
            return false
    for trap: Array in course["traps"]:
        if absf(z-trap[1]) < 2.4+minf(half, 1.2):
            return false
    for banner: float in course["checkpoints"]:
        if absf(z-banner) < 1.5+minf(half, 1.8):
            return false
    var end: float = course["terrain"][-1][1]
    return absf(z-(end-2.6)) > 2.4+minf(half, 1.8)

static func hanging(course: Dictionary, props: Dictionary, rng: RandomNumberGenerator) -> Array:
    var ids := props.keys().filter(func(id): return props[id][2] == "hang")
    var hung := []
    var turn := rng.randi() % maxi(ids.size(), 1)
    for part: Array in course["terrain"]:
        if part[2] != part[3] or ids.is_empty():
            continue
        var z: float = part[0]+rng.randf_range(1.6, 4.0)
        while true:
            var id: String = ids[turn % ids.size()]
            var half: float = props[id][1]*0.5
            if z+half > part[1]-0.5:
                break
            if z-half > part[0]+0.4:
                hung.append([id, z])
                turn += 1
            z += half*2.0+rng.randf_range(2.5, 7.5)
    return hung
