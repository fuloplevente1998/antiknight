extends RefCounted

const Enemy = preload("res://scripts/enemy.gd")
const Hazard = preload("res://scripts/stage_hazard.gd")
const Daily = preload("res://scripts/daily.gd")
const Endless = preload("res://scripts/endless.gd")
const Terrace = preload("res://scripts/side_terrace.gd")
const World = preload("res://scripts/side_world_paint.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const SampleArt = preload("res://scripts/side_sample_art.gd")
const Paint = preload("res://scripts/side_paint.gd")
const Course = preload("res://scripts/side_course.gd")
const Pickup = preload("res://scripts/pickup.gd")
const CaptainGate = preload("res://scripts/captain_gate.gd")
const UpperWay = preload("res://scripts/upper_way.gd")
const Secrets = preload("res://scripts/secrets.gd")
const AbilityWay = preload("res://scripts/ability_way.gd")
const Keepsakes = preload("res://scripts/keepsakes.gd")
const HALF_WIDTH := 2.6
# The course now standing, drawn from course_seed. Every new start shuffles it;
# keep_course holds the seed for one build (retry after a defeat, tests).
static var course_seed := 0
static var keep_course := false
static var course := {}

static func height_at(z: float) -> float:
    var terrain: Array = course.get("terrain", [])
    for segment in terrain:
        if z >= segment[0] and z <= segment[1]:
            return lerpf(segment[2], segment[3], (z-segment[0])/(segment[1]-segment[0]))
    # Camera follows the bank height over gaps, never the bottom of a pit.
    for i in range(terrain.size()-1):
        if z > terrain[i][1] and z < terrain[i+1][0]:
            return lerpf(terrain[i][3], terrain[i+1][2], (z-terrain[i][1])/(terrain[i+1][0]-terrain[i][1]))
    return 0.0

static func build(game: Node3D) -> void:
    if Daily.active:
        course_seed = Daily.seed_of(Daily.day)
    elif not keep_course:
        course_seed = randi()
    keep_course = false
    course = Course.compose(course_seed,game.difficulty_index)
    game.player.floor_snap_length = 0.35
    game.player.floor_constant_speed = true
    World.use(1)
    var scene := Scene3D.build(game,1,course)
    for i in range(course["terrain"].size()):
        _terrain(game,course["terrain"][i],i)
    Terrace.build(game,course["terrain"])
    for item in course["blocks"]:
        _block(game,item[0],item[1],item[2],scene)
    for i in range(course["checkpoints"].size()):
        _checkpoint(game,course["checkpoints"][i],i == 0)
    for ditch in course["water"]:
        _water(game,ditch,scene)
    for z in course["spikes"]:
        _spikes(game,z)
    for item in course["foes"]:
        _enemy(game,item[0],item[1])
    var end: float = course["end"]
    CaptainGate.build(game,1,end,height_at(end-6.0))
    # The stage is won at the banner, not on the way to it.
    game.get_node("Goal").position = Vector3(0,1.5,end-1.05)
    game.set_meta("side_course_length",end+15.0)
    game.set_meta("side_course_gaps",course["gaps"])
    game.set_meta("side_course",course)
    _background(game)
    _finish_flag(game,scene)
    SampleArt.build(game,course)
    Pickup.scatter(game,course,height_at,end)
    UpperWay.build(game,course)
    if not Endless.active: # Nothing to collect for good on the endless run.
        Keepsakes.scatter(game,course,height_at,end)
        Secrets.build(game,course,height_at,end)
        AbilityWay.lay(game,course,height_at,end)

static func _terrain(game: Node3D, segment: Array, index: int) -> void:
    var z0: float = segment[0]
    var z1: float = segment[1]
    var y0: float = segment[2]
    var y1: float = segment[3]
    var vertices := PackedVector3Array([
        Vector3(-HALF_WIDTH,-8,z0), Vector3(HALF_WIDTH,-8,z0),
        Vector3(-HALF_WIDTH,y0,z0), Vector3(HALF_WIDTH,y0,z0),
        Vector3(-HALF_WIDTH,-8,z1), Vector3(HALF_WIDTH,-8,z1),
        Vector3(-HALF_WIDTH,y1,z1), Vector3(HALF_WIDTH,y1,z1)
    ])
    var body := StaticBody3D.new()
    body.name = "SideTerrain%d" % index
    body.add_to_group("side_terrain")
    var shape := ConvexPolygonShape3D.new()
    shape.points = vertices
    var collision := CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)
    game.add_child(body)

static func _block(game: Node3D, node_name: String, height: float, z: float, scene: Scene3D) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = Vector3(0,height_at(z),z)
    var shape := BoxShape3D.new()
    shape.size = Vector3(5.2,height,2.0)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position.y = height*0.5
    body.add_child(collision)
    game.add_child(body)
    Paint.block(body,height)
    scene.block(body,5.2,height,2.0)

static func _enemy(game: Node3D, kind: String, z: float) -> void:
    var enemy := Enemy.new()
    enemy.archetype = kind
    enemy.name = "%s_%d" % [kind.capitalize(),int(z)]
    enemy.position = Vector3(0,height_at(z)+1.1,z)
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
    var spawn := Vector3(0,height_at(z)+1.1,z)
    area.position = spawn
    var shape := BoxShape3D.new()
    shape.size = Vector3(5.2,5,2)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    area.add_child(collision)
    # The painted banner is furled until the player reaches it.
    var furled := [Paint.card(area,"checkpoint_off",Vector3(1.75,-1.14,0),2.9)]
    var open := [Paint.card(area,"checkpoint_on",Vector3(1.75,-1.14,0),2.9)]
    var land: float = game.get_node("SideScene3D").land_at(z)-spawn.y+1.1
    for side: float in [-1.0,1.0]: # A pair of banners frames the route in 3D.
        furled.append(Scene3D.face(Paint.card(area,"checkpoint_off",Vector3(side*3.3,land-1.14,0),2.9,side < 0.0)))
        open.append(Scene3D.face(Paint.card(area,"checkpoint_on",Vector3(side*3.3,land-1.14,0),2.9,side < 0.0)))
    for card: Node3D in open:
        card.visible = false
    game.add_child(area)
    area.body_entered.connect(Callable(game,"_on_checkpoint_entered").bind(spawn))
    area.body_entered.connect(func(body: Node3D):
        if body == game.player and not game.ended:
            for card: Node3D in furled:
                card.visible = false
            for card: Node3D in open:
                card.visible = true
    )

static func _spikes(game: Node3D, z: float) -> void:
    var trap := Hazard.new()
    trap.name = "SideSpikes%d" % int(z)
    trap.kind = "spikes"
    trap.position = Vector3(0,height_at(z)+0.34,z)
    trap.dimensions = Vector3(4.0,0.7,1.5)
    trap.period = [4.5,3.6,2.8][game.difficulty_index]
    trap.phase = fposmod(z*0.37,trap.period) # Neighbours never snap together.
    trap.damage = game._hazard_damage(20)
    game.add_child(trap)
    trap.paint_side_view()

static func _water(game: Node3D, ditch: Vector3, scene: Scene3D) -> void:
    var area := Area3D.new()
    area.name = "WaterDitch"
    # ditch: start, end and bank height.
    var span := ditch.y-ditch.x
    area.position = Vector3(0,ditch.z-2.8,(ditch.x+ditch.y)*0.5)
    area.collision_layer = 0
    area.collision_mask = 1
    var shape := BoxShape3D.new()
    shape.size = Vector3(5.2,1.6,span)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    area.add_child(collision)
    Paint.water(area,-span*0.5,span*0.5,1.6)
    scene.liquid(area,span,1.6)
    game.add_child(area)
    area.body_entered.connect(func(body: Node3D):
        if body == game.player and not game.ended:
            game.call_deferred("_recover_water")
    )

static func _background(game: Node3D) -> void:
    var root := Node3D.new()
    root.name = "SideBackdrop"
    game.add_child(root)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = load("res://assets/backgrounds/courtyard_side_panorama.jpg")
    # Keep the far painted layer subordinate to lit 3D gameplay geometry.
    mat.albedo_color = Color(0.86, 0.87, 0.84, 1)
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    for z in range(-48,int(course["end"])+63,96):
        var mesh := QuadMesh.new()
        mesh.size = Vector2(96,32)
        var panel := MeshInstance3D.new()
        panel.name = "BackdropPanel"
        panel.mesh = mesh
        panel.material_override = mat
        panel.position = Vector3(14,9,z)
        panel.rotation.y = -PI*0.5
        if (z+48)/96 % 2 == 1:
            panel.scale.x = -1.0
        panel.layers = 4
        panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(panel)

static func _finish_flag(game: Node3D, scene: Scene3D) -> void:
    var z: float = course["end"]-2.6
    var flag := Paint.card(game,"finish",Vector3(1.9,height_at(z)-0.04,z),4.4)
    flag.name = "SideFinishFlag"
    for side: float in [-1.0,1.0]:
        Scene3D.face(Paint.card(scene,"finish",Vector3(side*3.4,scene.land_at(z)-0.04,z),4.4,side < 0.0))
