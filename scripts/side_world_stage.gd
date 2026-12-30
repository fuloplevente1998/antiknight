extends RefCounted
# Builds stages 2-10 as side-view courses: collision, painted walkway, liquid,
# traps, ferries, banners and encounters. Everything the player can touch is
# plain geometry here; the pictures come from side_world_paint.gd.
const Art = preload("res://scripts/art.gd")
const WorldScenery = preload("res://scripts/world_scenery.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Hazard = preload("res://scripts/stage_hazard.gd")
const Ferry = preload("res://scripts/moving_platform.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Course = preload("res://scripts/side_world_course.gd")
const Dressing = preload("res://scripts/side_world_dressing.gd")
const WIDTH := 5.2
const HALF_WIDTH := WIDTH*0.5
const APRON := 16.0 # Painted ground past both ends of the course.
const LIQUID_LOW := 1.2 # Resting surface below the bank.
const FERRY := Vector3(WIDTH, 0.4, 2.5)
static var course := {}
static var course_seed := 0
static var keep_course := false # Set when the player retries the same course.

static func height_at(number: int, z: float) -> float:
    return Course.height_at(course, z) if course.get("stage", 0) == number else 0.0

static func is_lava(number: int) -> bool:
    return Paint.Data.WORLDS.get(str(number), {}).get("water", "") == "lava"

static func build(game: Node3D, number: int, stone: Material) -> void:
    if not keep_course or course.get("stage", 0) != number:
        course_seed = randi() & 0xffffff
    keep_course = false
    course = Course.compose(number, course_seed)
    Paint.use(number)
    game.player.floor_snap_length = 0.35
    game.player.floor_constant_speed = true
    var terrain: Array = course["terrain"]
    for i in range(terrain.size()):
        _terrain(game, terrain[i], i, stone)
    _walkway(game, terrain)
    for ditch: Vector3 in course["water"]:
        _liquid(game, ditch)
    for item: Array in course["blocks"]:
        _block(game, item[0], item[1], stone)
    for item: Array in course["traps"]:
        _trap(game, item[0], item[1])
    for i in range(course["ferries"].size()):
        _ferry(game, course["ferries"][i], i)
    for i in range(course["checkpoints"].size()):
        _checkpoint(game, course["checkpoints"][i], i == 0)
    for item: Array in course["foes"]+course["extra"].slice(0, game.difficulty_index):
        _enemy(game, item[0], item[1])
    var end := Worlds.end_z(number)
    game.get_node("Goal").position = Vector3(0, 1.5, end-5.0)
    game.set_meta("side_course_length", end+15.0)
    game.set_meta("side_course_gaps", course["gaps"])
    game.set_meta("side_course", course)
    Paint.card(game, "finish", Vector3(1.9, -0.04, end-2.6), 4.4).name = "SideFinishFlag"
    Dressing.build(game, number, course)

static func _terrain(game: Node3D, segment: Array, index: int, stone: Material) -> void:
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
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    tool.set_smooth_group(-1)
    # Godot uses clockwise fronts; keep generated normals outward, slopes too.
    for face in [[0,4,6,2],[1,3,7,5],[2,6,7,3],[0,1,5,4],[0,2,3,1],[4,5,7,6]]:
        for k in [0,2,1,0,3,2]:
            tool.add_vertex(points[face[k]])
    tool.generate_normals()
    var visual := MeshInstance3D.new()
    visual.mesh = tool.commit()
    visual.material_override = stone
    visual.layers = 2 # The side view draws its own painted face.
    body.add_child(visual)
    game.add_child(body)

static func _walkway(game: Node3D, terrain: Array) -> void:
    var root := Node3D.new()
    root.name = "SideWalkway"
    game.add_child(root)
    var first: float = terrain[0][0]
    var last: float = terrain[-1][1]
    Paint.run(root, first-APRON, first, terrain[0][2], terrain[0][2], false, false)
    Paint.run(root, last, last+APRON, terrain[-1][3], terrain[-1][3], false, false)
    for i in range(terrain.size()):
        var part: Array = terrain[i]
        var before: Array = terrain[i-1] if i > 0 else [first, first, part[2], part[2]]
        var after: Array = terrain[i+1] if i < terrain.size()-1 else [last, last, part[3], part[3]]
        # The higher side of a step shows its corner stones as well.
        Paint.run(root, part[0], part[1], part[2], part[3],
            before[1] < part[0] or part[2]-before[3] > 0.1, after[0] > part[1] or part[3]-after[2] > 0.1)
        if before[1] < part[0]:
            Pit.pit(root, before[1], part[0], minf(before[3], part[2]))

static func _block(game: Node3D, z: float, height: float, stone: Material) -> void:
    var body := StaticBody3D.new()
    body.name = "JumpBlock%d" % int(z)
    body.position = Vector3(0, height_at(course["stage"], z), z)
    _box(body, Vector3(WIDTH, height, 2.0), Vector3(0, height*0.5, 0))
    WorldScenery.set_render_layer(Art.box(body, Vector3(WIDTH, height, 2.0), Vector3(0, height*0.5, 0), stone), 2)
    game.add_child(body)
    Paint.block(body, height)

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

static func _ferry(game: Node3D, item: Array, index: int) -> void:
    var body := Ferry.new()
    body.name = "Ferry%d" % int(item[0])
    body.along = true
    body.travel = item[1]
    body.period = [6.0,5.2,4.6][game.difficulty_index]
    # Two ferries over one gap swing towards each other.
    body.phase = PI*(index % 2)
    body.position = Vector3(0, item[2]-FERRY.y*0.5, item[0])
    _box(body, FERRY)
    WorldScenery.set_render_layer(Art.box(body, FERRY, Vector3.ZERO, Art.material(Color("#8a6238"))), 2)
    var height: float = Paint.world["bridge"]
    Paint.card(body, "bridge", Vector3(Paint.FACE_X, FERRY.y*0.5+0.06-height, 0), height)
    game.add_child(body)

static func _liquid(game: Node3D, ditch: Vector3) -> void:
    var area := Area3D.new()
    area.name = "WaterDitch"
    area.add_to_group("side_liquid")
    var span := ditch.y-ditch.x
    area.position = Vector3(0, ditch.z-LIQUID_LOW-1.6, (ditch.x+ditch.y)*0.5)
    area.collision_layer = 0
    area.collision_mask = 1
    _box(area, Vector3(WIDTH, 1.6, span))
    var material: Material
    if Paint.world["water"] == "viz":
        material = ShaderMaterial.new()
        material.shader = preload("res://assets/materials/ditch_water.gdshader")
    else:
        material = Art.material(Color("#ff7a1f"))
        material.emission_enabled = true
        material.emission = Color("#ff5a10")
    WorldScenery.set_render_layer(Art.box(area, Vector3(WIDTH, 3.0, span), Vector3(0, 0.1, 0), material), 2)
    Paint.water(area, -span*0.5, span*0.5, 1.6)
    game.add_child(area)
    area.body_entered.connect(func(body: Node3D):
        if body == game.player and not game.ended:
            game.call_deferred("_recover_water")
    )

static func _enemy(game: Node3D, kind: String, z: float) -> void:
    var enemy := Enemy.new()
    enemy.archetype = kind
    enemy.name = "Captain" if kind == "captain" else "%s_%d" % [kind.capitalize(), int(z)]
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
    var flag := WorldScenery.place(area, "checkpoint_flag", Vector3(1.75,-1.1,0), Vector3.ONE, PI*0.5)
    WorldScenery.restore_colors(flag)
    WorldScenery.set_render_layer(flag, 2)
    # The painted banner is furled until the player reaches it.
    var furled := Paint.card(area, "checkpoint_off", Vector3(1.75,-1.14,0), 3.0)
    var open := Paint.card(area, "checkpoint_on", Vector3(1.75,-1.14,0), 3.0)
    open.visible = false
    game.add_child(area)
    area.body_entered.connect(Callable(game, "_on_checkpoint_entered").bind(spawn))
    area.body_entered.connect(func(body: Node3D):
        if body == game.player and not game.ended:
            furled.visible = false
            open.visible = true
    )
