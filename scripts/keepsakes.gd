extends RefCounted
# What is worth coming back for: golden lilies (each one counts once, towards the
# hero's next cape) and the ten pages of his journal, one on every stage. Most of
# them lie on the second route.

const Progress = preload("res://scripts/progress.gd")
const Pickup = preload("res://scripts/pickup.gd")

const APART := 3.0 # From the helpers and the archers already up there.

# After the helpers and the second route: they get the better spots.
static func scatter(game: Node3D, course: Dictionary, height_at: Callable, end: float) -> void:
    var number: int = game.stage_number
    var state := Progress.read()
    var level: int = state["difficulty"]
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course.get("seed", 0), end, "keepsakes"])
    # Easy, normal and hard have 3, 4 and 5: one on the ground, the others above.
    var count := Progress.lily_count(level)
    var spots := upper_spots(game.upper_way)
    var have: int = state["lilies"][number-1]
    var page := rng.randi_range(0, count-1) # The page takes the place of the ground one.
    var slot := 0
    for index in range(count):
        # One from each stretch of the route; what finds no place up there lies below.
        var from := spots.size()*index/count
        var to := spots.size()*(index+1)/count
        var spot := Vector2(0, INF)
        if to > from:
            spot = spots[rng.randi_range(from, to-1)]
        else:
            spot.x = ground_spot(game, course, end*(0.2+0.6*index/count))
        var ground := float(height_at.call(spot.x))
        if index == page:
            if number not in state["pages"]:
                _lay(game, "page", 0, false, spot.x, spot.y, ground)
        else:
            _lay(game, "lily", slot, have & (1 << slot) != 0, spot.x, spot.y, ground)
            slot += 1
    var z := ground_spot(game, course, rng.randf_range(end*0.35, end*0.75))
    _lay(game, "lily", count-1, have & (1 << (count-1)) != 0, z, INF, float(height_at.call(z)))

static func _lay(game: Node3D, kind: String, slot: int, had: bool, z: float, top: float, ground := 0.0) -> void:
    var item: Area3D = Pickup.new()
    item.kind = kind
    item.slot = slot
    item.had = had
    item.upper = top < INF
    item.name = "%s%d" % [kind.capitalize(), slot]
    item.position = Vector3(0, (top if item.upper else ground)+Pickup.FLOAT, z)
    if item.upper:
        game.upper_way.add_item(item)
    else:
        game.add_child(item)

# [z, top] places on the platforms, from the start to the goal.
static func upper_spots(way: Node3D) -> Array:
    var spots := []
    for part: Array in way.parts:
        if part[3] == "step":
            continue
        var length: float = part[1]-part[0]
        for share in ([0.22, 0.78] if length > 7.0 else [0.5]):
            var z: float = part[0]+length*share
            var near: bool = way.loot.any(func(item): return absf(item.position.z-z) < APART)
            near = near or way.perches.any(func(perch): return absf(perch[1].position.z-z) < APART)
            if not near:
                spots.append(Vector2(z, part[2]))
    spots.sort_custom(func(a, b): return a.x < b.x)
    return spots

static func ground_spot(game: Node3D, course: Dictionary, from: float) -> float:
    var z: float = Pickup._clear_spot(course, from)
    while game.get_children().any(func(item): return item is Pickup and absf(item.position.z-z) < APART):
        z = Pickup._clear_spot(course, z+1.0)
    return z
