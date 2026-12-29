extends RefCounted

const Art = preload("res://scripts/art.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Hazard = preload("res://scripts/stage_hazard.gd")
const WorldScenery = preload("res://scripts/world_scenery.gd")
const Terrace = preload("res://scripts/side_terrace.gd")
const SampleArt = preload("res://scripts/side_sample_art.gd")
const END_Z := 225.0
const HALF_WIDTH := 2.6
# [start, end, start height, end height]; omitted intervals are real holes.
# Every length and slope matches the terrace kit: 4 m ramps climb 0.7333 m.
const TERRAIN := [
    [-15.0,9.0,0.0,0.0], [9.0,13.0,1.1,1.1], [13.0,29.0,2.2,2.2],
    [29.0,41.0,2.2,0.0], [41.0,49.0,0.0,0.0],
    [53.0,61.0,0.0,0.0], [61.0,69.0,0.0,-1.4667], [69.0,77.0,-1.4667,-1.4667],
    [77.0,85.0,-1.4667,0.0], [85.0,94.0,0.0,0.0],
    [100.0,112.0,0.0,0.0], [112.0,124.0,0.0,2.2], [124.0,137.0,2.2,2.2],
    [140.0,148.0,2.2,2.2], [148.0,164.0,2.2,-0.7333], [164.0,174.0,-0.7333,-0.7333],
    [179.0,181.0,-0.7333,-0.7333], [181.0,185.0,-0.7333,0.0], [185.0,225.0,0.0,0.0]
]
const GAPS := [Vector2(49,53), Vector2(94,100), Vector2(137,140), Vector2(174,179)]

static func height_at(z: float) -> float:
    for segment in TERRAIN:
        if z >= segment[0] and z <= segment[1]:
            return lerpf(segment[2], segment[3], (z-segment[0])/(segment[1]-segment[0]))
    # Camera follows the bank height over gaps, never the bottom of a pit.
    for i in range(TERRAIN.size()-1):
        if z > TERRAIN[i][1] and z < TERRAIN[i+1][0]:
            return lerpf(TERRAIN[i][3], TERRAIN[i+1][2], (z-TERRAIN[i][1])/(TERRAIN[i+1][0]-TERRAIN[i][1]))
    return 0.0

static func build(game: Node3D) -> void:
    game.player.floor_snap_length = 0.35
    game.player.floor_constant_speed = true
    var stone := Art.material(Color("#e4d2ae"))
    stone.albedo_texture = load("res://assets/models/courtyard_environment_pavestone_0.png")
    stone.uv1_triplanar = true
    stone.uv1_scale = Vector3.ONE * 0.5
    stone.roughness = 1.0
    for i in range(TERRAIN.size()):
        _terrain(game, TERRAIN[i], i, stone)
    Terrace.build(game, TERRAIN, height_at)
    _block(game,"CourtyardHurdle0",0.7,-3.0)
    for item in [[73.0,0.7],[108.0,1.2]]:
        _block(game,"JumpBlock%d" % int(item[0]),item[1],item[0])
    for i in range(5):
        _block(game,"FinalStair%d" % i,[0.6,1.2,1.8,1.2,0.6][i],196.0+i*2.0)
    for z in [44.0,104.0,168.0]:
        _checkpoint(game,z)
    _water(game)
    _spikes(game,25.0)
    if game.difficulty_index == 2:
        _spikes(game,187.5)
    var encounters := [["guard",7.0],["scout",19.0],["guard",70.5],["archer",110.5],["brute",132.0],["scout",166.0],["guard",191.0],["guard",215.0]]
    for item in encounters:
        _enemy(game,item[0],item[1])
    if game.difficulty_index >= 1:
        _enemy(game,"scout",82.0)
    if game.difficulty_index == 2:
        _enemy(game,"archer",145.0)
    game.get_node("Goal").position = Vector3(0,1.5,END_Z-5.0)
    game.set_meta("side_course_length",END_Z+15.0)
    game.set_meta("side_course_gaps",GAPS)
    _background(game)
    _finish_flag(game)
    SampleArt.build(game)

static func _terrain(game: Node3D, segment: Array, index: int, stone: Material) -> void:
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
    # Only a plain foundation core: the terrace modules are the visible skin.
    var core := PackedVector3Array()
    for i in range(8):
        var top := 1.0 if i in [2,3,6,7] else 0.0
        core.append(vertices[i]-Vector3(signf(vertices[i].x)*0.25,top*0.25,-0.02 if i < 4 else 0.02))
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    mesh.set_smooth_group(-1)
    # Godot uses clockwise fronts; keep generated normals outward, including slopes.
    for face in [[0,4,6,2],[1,3,7,5],[2,6,7,3],[0,1,5,4],[0,2,3,1],[4,5,7,6]]:
        for k in [0,2,1,0,3,2]:
            mesh.add_vertex(core[face[k]])
    mesh.generate_normals()
    var visual := MeshInstance3D.new()
    visual.mesh = mesh.commit()
    visual.material_override = stone
    visual.layers = 2 # The side view draws its own painted face.
    body.add_child(visual)
    game.add_child(body)

static func _block(game: Node3D, node_name: String, height: float, z: float) -> void:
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
    Terrace.block(body,height)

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

static func _checkpoint(game: Node3D, z: float) -> void:
    var area := Area3D.new()
    area.name = "Checkpoint" if z == 44.0 else "Checkpoint%d" % int(z)
    area.add_to_group("course_checkpoints")
    var spawn := Vector3(0,height_at(z)+1.1,z)
    area.position = spawn
    var shape := BoxShape3D.new()
    shape.size = Vector3(5.2,5,2)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    area.add_child(collision)
    # Stands behind the player, never in front of the route.
    var flag := WorldScenery.place(area,"checkpoint_flag",Vector3(1.75,-1.1,0),Vector3.ONE,PI*0.5)
    WorldScenery.restore_colors(flag)
    game.add_child(area)
    area.body_entered.connect(Callable(game,"_on_checkpoint_entered").bind(spawn))

static func _spikes(game: Node3D, z: float) -> void:
    var trap := Hazard.new()
    trap.name = "SideSpikes%d" % int(z)
    trap.kind = "spikes"
    trap.position = Vector3(0,height_at(z)+0.34,z)
    trap.dimensions = Vector3(4.0,0.7,1.5)
    trap.period = [4.5,3.6,2.8][game.difficulty_index]
    trap.damage = game._hazard_damage(20)
    game.add_child(trap)

static func _water(game: Node3D) -> void:
    var area := Area3D.new()
    area.name = "WaterDitch"
    area.position = Vector3(0,-2.8,97)
    area.collision_layer = 0
    area.collision_mask = 1
    var shape := BoxShape3D.new()
    shape.size = Vector3(5.2,1.6,6)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    area.add_child(collision)
    var water := ShaderMaterial.new()
    water.shader = preload("res://assets/materials/ditch_water.gdshader")
    # Stops short of the rim so the surface stays visible from the side.
    Art.box(area,Vector3(5.2,3.0,6),Vector3(0,0.1,0),water)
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
    for z in [-48.0,48.0,144.0,240.0]:
        var mesh := QuadMesh.new()
        mesh.size = Vector2(96,32)
        var panel := MeshInstance3D.new()
        panel.name = "BackdropPanel"
        panel.mesh = mesh
        panel.material_override = mat
        panel.position = Vector3(14,9,z)
        panel.rotation.y = -PI*0.5
        if int((z+48.0)/96.0) % 2 == 1:
            panel.scale.x = -1.0
        panel.layers = 4
        panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(panel)

static func _finish_flag(game: Node3D) -> void:
    var flag := WorldScenery.place(game,"checkpoint_flag",Vector3(1.9,0,END_Z-2.6),Vector3.ONE*1.45,PI*0.5)
    flag.name = "SideFinishFlag"
    WorldScenery.set_render_layer(flag,4)
    WorldScenery.restore_colors(flag)
