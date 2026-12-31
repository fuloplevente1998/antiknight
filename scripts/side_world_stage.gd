extends RefCounted
# Builds stages 2-10 as side-view courses: collision, painted walkway, liquid,
# traps, ferries, banners and encounters. Everything the player can touch is
# plain geometry here; the pictures come from side_world_paint.gd.
const Enemy = preload("res://scripts/enemy.gd")
const Hazard = preload("res://scripts/stage_hazard.gd")
const Daily = preload("res://scripts/daily.gd")
const Endless = preload("res://scripts/endless.gd")
const Ferry = preload("res://scripts/moving_platform.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const CaptainGate = preload("res://scripts/captain_gate.gd")
const UpperWay = preload("res://scripts/upper_way.gd")
const Keepsakes = preload("res://scripts/keepsakes.gd")
const Course = preload("res://scripts/side_world_course.gd")
const Dressing = preload("res://scripts/side_world_dressing.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Secrets = preload("res://scripts/secrets.gd")
const AbilityWay = preload("res://scripts/ability_way.gd")
const Gimmicks = preload("res://scripts/gimmicks.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const WIDTH := 5.2
const HALF_WIDTH := WIDTH*0.5
const APRON := 16.0 # Painted ground past both ends of the course.
const LIQUID_LOW := 1.2 # Resting surface below the bank.
const FERRY := Vector3(WIDTH, 0.4, 2.5)
static var course := {}
static var course_seed := 0
static var keep_course := false # Set when the player retries the same course.
static var bare := false # Tests of the plain road leave the moving parts out.

static func height_at(number: int, z: float) -> float:
    return Course.height_at(course, z) if course.get("stage", 0) == number else 0.0

static func is_lava(number: int) -> bool:
    return Paint.Data.WORLDS.get(str(number), {}).get("water", "") == "lava"

static func build(game: Node3D, number: int) -> void:
    if Daily.active:
        course_seed = Daily.seed_of(Daily.day)
    elif not keep_course or course.get("stage", 0) != number:
        course_seed = randi() & 0xffffff
    keep_course = false
    course = Course.compose(number, course_seed, game.difficulty_index)
    if Endless.active:
        Endless.harden(course, Endless.segment)
    Paint.use(number)
    var scene := Scene3D.build(game, number, course)
    game.player.floor_snap_length = 0.35
    game.player.floor_constant_speed = true
    var terrain: Array = course["terrain"]
    for i in range(terrain.size()):
        _terrain(game, terrain[i], i)
    _walkway(game, terrain)
    for ditch: Vector3 in course["water"]:
        _liquid(game, ditch, scene)
    for item: Array in course["blocks"]:
        _block(game, item[0], item[1], scene)
    for item: Array in course["traps"]:
        _trap(game, item[0], item[1])
    var parts: Array = [] if bare else course["gimmicks"]
    for i in range(course["ferries"].size()):
        var over: float = course["ferries"][i][0]
        if parts.any(func(item: Dictionary) -> bool: return item["kind"] == "wheel" and item["z0"] < over and item["z1"] > over):
            continue # The mill wheel carries the hero across instead.
        _ferry(game, course["ferries"][i], i, scene)
    for i in range(course["checkpoints"].size()):
        _checkpoint(game, course["checkpoints"][i], i == 0)
    for item: Array in course["foes"]:
        _enemy(game, item[0], item[1])
    var end: float = course["end"]
    CaptainGate.build(game, number, end, height_at(number, end-6.0))
    # The stage is won at the banner, not on the way to it.
    game.get_node("Goal").position = Vector3(0, 1.5, end-1.05)
    game.set_meta("side_course_length", end+15.0)
    game.set_meta("side_course_gaps", course["gaps"])
    game.set_meta("side_course", course)
    Paint.card(game, "finish", Vector3(1.9, -0.04, end-2.6), 4.4).name = "SideFinishFlag"
    for side: float in [-1.0, 1.0]:
        Scene3D.face(Paint.card(scene, "finish", Vector3(side*3.4, scene.land_at(end-2.6)-0.04, end-2.6), 4.4, side < 0.0))
    Dressing.build(game, number, course)
    if not bare:
        Gimmicks.build(game, course)
    var land := func(z: float) -> float: return Course.height_at(course, z)
    Pickup.scatter(game, course, land, end)
    UpperWay.build(game, course)
    if Endless.active: # Nothing to collect for good on the endless run.
        return
    Keepsakes.scatter(game, course, land, end)
    if not bare:
        Secrets.build(game, course, land, end)
        AbilityWay.lay(game, course, land, end)

static func _terrain(game: Node3D, segment: Array, index: int) -> void:
    var points := PackedVector3Array()
    for k in range(2):
        for y: float in [-8.0, segment[2+k]]:
            for x: float in [-HALF_WIDTH, HALF_WIDTH]:
                points.append(Vector3(x, y, segment[k]))
    var body := StaticBody3D.new()
    body.name = "SideTerrain%d" % index
    body.add_to_group("side_terrain")
    var shape := ConvexPolygonShape3D.new()
    shape.points = points
    var collision := CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)
    game.add_child(body)

static func _walkway(game: Node3D, terrain: Array) -> void:
    var root := Node3D.new()
    root.name = "SideWalkway"
    game.add_child(root)
    var first: Array = terrain[0]
    var last: Array = terrain[-1]
    var parts := [[first[0]-APRON, first[0], first[2], first[2]]]+terrain+[[last[1], last[1]+APRON, last[3], last[3]]]
    for i in range(parts.size()):
        Paint.run(root, parts, i)
        if i > 0 and parts[i-1][1] < parts[i][0]:
            Pit.pit(root, parts[i-1][1], parts[i][0], minf(parts[i-1][3], parts[i][2]))

static func _block(game: Node3D, z: float, height: float, scene: Scene3D) -> void:
    var body := StaticBody3D.new()
    body.name = "JumpBlock%d" % int(z)
    body.position = Vector3(0, height_at(course["stage"], z), z)
    _box(body, Vector3(WIDTH, height, 2.0), Vector3(0, height*0.5, 0))
    game.add_child(body)
    Paint.block(body, height)
    scene.block(body, WIDTH, height, 2.0)

static func _box(body: Node3D, size: Vector3, at := Vector3.ZERO) -> void:
    var shape := BoxShape3D.new()
    shape.size = size
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position = at
    body.add_child(collision)

static func _trap(game: Node3D, kind: String, z: float) -> void:
    var trap := Hazard.new()
    trap.name = "Side%s%d" % [kind.capitalize(), int(z)]
    trap.kind = kind
    var ground := height_at(course["stage"], z)
    var hard: int = game.difficulty_index
    match kind:
        "saw":
            # Half sunk in its rail, so a normal jump clears the blade.
            trap.dimensions = Vector3(4.0, 1.0, 1.1)
            trap.along = true
            trap.travel = 1.45
            trap.period = [4.2,3.5,2.9][hard]
            trap.damage = game._hazard_damage(22)
        "fire":
            trap.dimensions = Vector3(4.0, 2.2, 1.2)
            trap.period = [4.4,3.8,3.2][hard]
            trap.damage = game._hazard_damage(24)
        _:
            trap.dimensions = Vector3(4.0, 0.7, 1.5)
            trap.period = [4.5,3.6,2.8][hard]
            trap.damage = game._hazard_damage(20)
    trap.position = Vector3(0, ground+trap.dimensions.y*0.5, z)
    trap.phase = fposmod(z*0.37, trap.period) # Neighbours never snap together.
    game.add_child(trap)
    trap.paint_side_view()

static func _ferry(game: Node3D, item: Array, index: int, scene: Scene3D) -> void:
    var body := Ferry.new()
    body.name = "Ferry%d" % int(item[0])
    body.along = true
    body.travel = item[1]
    body.period = [6.0,5.2,4.6][game.difficulty_index]
    # Two ferries over one gap swing towards each other.
    body.phase = PI*(index % 2)
    body.position = Vector3(0, item[2]-FERRY.y*0.5, item[0])
    _box(body, FERRY)
    var height: float = Paint.world["bridge"]
    Paint.card(body, "bridge", Vector3(Paint.FACE_X, FERRY.y*0.5+0.06-height, 0), height)
    scene.ferry(body, FERRY)
    game.add_child(body)

static func _liquid(game: Node3D, ditch: Vector3, scene: Scene3D) -> void:
    var area := Area3D.new()
    area.name = "WaterDitch"
    area.add_to_group("side_liquid")
    var span := ditch.y-ditch.x
    area.position = Vector3(0, ditch.z-LIQUID_LOW-1.6, (ditch.x+ditch.y)*0.5)
    area.collision_layer = 0
    area.collision_mask = 1
    _box(area, Vector3(WIDTH, 1.6, span))
    Paint.water(area, -span*0.5, span*0.5, 1.6)
    scene.liquid(area, span, 1.6)
    game.add_child(area)
    area.body_entered.connect(func(body: Node3D):
        if body == game.player and not game.ended:
            game.call_deferred("_recover_water")
    )

static func _enemy(game: Node3D, kind: String, z: float) -> void:
    var enemy := Enemy.new()
    enemy.archetype = kind
    enemy.name = "%s_%d" % [kind.capitalize(), int(z)]
    enemy.position = Vector3(0, height_at(course["stage"], z)+1.1, z)
    var shape := CapsuleShape3D.new()
    shape.height = 1.8
    shape.radius = 0.55
    var collision := CollisionShape3D.new()
    collision.shape = shape
    enemy.add_child(collision)
    game.add_child(enemy)

static func _checkpoint(game: Node3D, z: float, first: bool) -> void:
    var area := Area3D.new()
    area.name = "Checkpoint" if first else "Checkpoint%d" % int(z)
    area.add_to_group("course_checkpoints")
    var spawn := Vector3(0, height_at(course["stage"], z)+1.1, z)
    area.position = spawn
    _box(area, Vector3(WIDTH, 5, 2))
    # The painted banner is furled until the player reaches it.
    var furled := [Paint.card(area, "checkpoint_off", Vector3(1.75,-1.14,0), 3.0)]
    var open := [Paint.card(area, "checkpoint_on", Vector3(1.75,-1.14,0), 3.0)]
    var land: float = game.get_node("SideScene3D").land_at(z)-spawn.y+1.1
    for side: float in [-1.0, 1.0]: # A pair of banners frames the route in 3D.
        furled.append(Scene3D.face(Paint.card(area, "checkpoint_off", Vector3(side*3.3,land-1.14,0), 3.0, side < 0.0)))
        open.append(Scene3D.face(Paint.card(area, "checkpoint_on", Vector3(side*3.3,land-1.14,0), 3.0, side < 0.0)))
    for card: Node3D in open:
        card.visible = false
    game.add_child(area)
    area.body_entered.connect(Callable(game, "_on_checkpoint_entered").bind(spawn))
    area.body_entered.connect(func(body: Node3D):
        if body == game.player and not game.ended:
            for card: Node3D in furled:
                card.visible = false
            for card: Node3D in open:
                card.visible = true
    )
