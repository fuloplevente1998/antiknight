extends RefCounted
# Dressing of stages 2-10: painted cut-outs behind the route (+X) and hangings
# on the walkway face (-X). Nothing here collides, and nothing stands where it
# could hide a trap, a gap, a banner or the start of a climb.
const Paint = preload("res://scripts/side_world_paint.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Course = preload("res://scripts/side_world_course.gd")
const TREE_X := 3.4
const PROP_X := 1.9
const TREE_SHARE := 0.34 # How often a tall picture is tried first.
const MIRRORED := ["ciprus","rozsaiv","fenyo_1","fenyo_2","fenyo","almafa","szaraz_fa_1","szaraz_fa_2","szikla","szikla_1","szikla_2","hokupac","buza","napraforgo","pafrany","tusko","farakas","hordo","lada","gomb_bokor","soveny","jegkristaly_1","jegkristaly_2","csontpolc","urnak"]
const LEFT_OUT := ["lapat"] # Windmill sails without a mill to turn on.

static func build(game: Node3D, number: int, course: Dictionary) -> void:
    var root := Node3D.new()
    root.name = "SideWorldDressing"
    game.add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]*7+number
    var props: Dictionary = Paint.world["props"]
    var flames: Dictionary = Worlds.WORLDS[number]["flames"]
    for item: Array in standing(course, props, rng):
        var size: Array = props[item[0]]
        var ground := Course.height_at(course, item[1])
        var x := TREE_X if size[2] == "tall" else PROP_X
        Paint.card(root, item[0], Vector3(x, ground-0.05, item[1]), size[0], item[0] in MIRRORED and rng.randf() < 0.5)
        if flames.has(item[0]):
            Pit.flame(root, Vector3(x-0.02, ground+size[0]-0.22, item[1]), flames[item[0]], rng.randf())
    for item: Array in hanging(course, props, rng):
        var height: float = props[item[0]][0]
        Paint.card(root, item[0], Vector3(Paint.FACE_X-0.06, Course.height_at(course, item[1])+0.06-height, item[1]), height, rng.randf() < 0.5)

# [picture, z] along the whole course.
static func standing(course: Dictionary, props: Dictionary, rng: RandomNumberGenerator) -> Array:
    var tall := props.keys().filter(func(id): return props[id][2] == "tall")
    var low := props.keys().filter(func(id): return props[id][2] == "low" and not id in LEFT_OUT)
    var placed := []
    var used := {}
    var edge := -100.0 # Right edge of the last picture.
    var end: float = course["terrain"][-1][1]
    var z := -22.0
    while z < end+8.0:
        var pool: Array = tall if rng.randf() < TREE_SHARE else low
        # The least seen picture first, chance breaks the ties.
        var ranked := pool.duplicate()
        Course._shuffle(rng, ranked)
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
    return placed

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
        if absf(z-banner) < 1.5+half:
            return false
    var end: float = course["terrain"][-1][1]
    return absf(z-(end-2.6)) > 2.4+half and absf(z-(end-5.0)) > 1.4+half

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
