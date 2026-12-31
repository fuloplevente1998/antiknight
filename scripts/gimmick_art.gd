extends RefCounted
# Cards and decks for the moving parts and the secrets: a flat picture for the
# side view (render layer 3) and another for the 3D view (render layer 2).
const Daylight = preload("res://scripts/side_world_light.gd")
const SOFT = preload("res://assets/materials/gimmick_card.gdshader")
const SOLID = preload("res://assets/materials/gimmick_solid.gdshader")
const ART := "res://assets/gimmicks/%s.webp"
const STONY := ["crumble", "crumble_broken", "rubble"]
const Paint = preload("res://scripts/side_world_paint.gd")
const Scenery = preload("res://scripts/side_world_scene3d.gd")
const SIDE := 4
const SCENE := 2
static var materials := {}
static var _stage := 0

static func use(number: int) -> void:
    if _stage != number:
        materials.clear()
    _stage = number

static func texture(id: String) -> Texture2D:
    return load(ART % id)

static func material(id: String, scenic: bool, soft: bool) -> ShaderMaterial:
    var key := "%s_%s_%s" % [id, scenic, soft]
    if not materials.has(key):
        var mat := ShaderMaterial.new()
        mat.shader = SOFT if soft else SOLID
        mat.set_shader_parameter("paint", texture(id))
        mat.set_shader_parameter("scenic", scenic)
        if id in STONY:
            var wall := Paint.texture("wall")
            mat.set_shader_parameter("stone", wall)
            mat.set_shader_parameter("stones", wall_span(wall))
        if scenic:
            Daylight.apply(mat, _stage, Color(0,0,0,0))
        materials[key] = mat
    return materials[key]

# Metres the wall picture covers: four rows of stones.
static func wall_span(wall: Texture2D) -> Vector2:
    return Vector2(2.2*wall.get_width()/wall.get_height(), 2.2)

# `at` is the middle of the lower edge; a width of 0 keeps the picture's shape.
static func side(parent: Node3D, id: String, at: Vector3, height: float, width := 0.0, flip := false) -> MeshInstance3D:
    var card := _card(parent, id, at, height, width, flip, material(id, false, true), SIDE)
    card.rotation.y = -PI*0.5
    return card

static func scene(parent: Node3D, id: String, at: Vector3, height: float, width := 0.0, flip := false, soft := false) -> MeshInstance3D:
    var card := _card(parent, id, at, height, width, flip, material(id, true, soft), SCENE)
    card.rotation.y = PI
    return card

# A picture lying on the ground, seen in the 3D view.
static func flat(parent: Node3D, id: String, at: Vector3, size: Vector2, region := Vector4(0,0,1,1), soft := true) -> MeshInstance3D:
    var mesh := QuadMesh.new()
    mesh.orientation = PlaneMesh.FACE_Y
    mesh.size = size
    var card := _node(parent, id, mesh, material(id, true, soft), SCENE)
    card.position = at
    card.set_instance_shader_parameter("region", region)
    return card

# Broken flagstones from kerb to kerb: the walkway's own paving goes on over
# them, cracked as a picture shows it. `depth` 0..1 is how far it has split.
static func paved(parent: Node3D, long: float, middle: float, depth: float, cracks: String, region: Vector4) -> MeshInstance3D:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for band: Array in Scenery.ACROSS:
        for pick: Array in [[0,-0.5],[1,-0.5],[1,0.5],[0,-0.5],[1,0.5],[0,0.5]]:
            var x: float = band[pick[0]]
            var z: float = long*pick[1]
            var tone: float = band[2+pick[0]]*0.94
            tool.set_color(Color(tone, tone, tone, 1.0-depth))
            tool.set_normal(Vector3.UP)
            tool.set_uv(Scenery.tread(middle+z, x))
            tool.set_uv2(Vector2(region.x+region.z*(x/Scenery.PATH+1.0)*0.5, region.y+region.w*(pick[1]+0.5)))
            tool.add_vertex(Vector3(x, 0, z))
    if not materials.has("paved"):
        var mat: ShaderMaterial = Scenery.flagstones()
        mat.set_shader_parameter("cracks", texture(cracks))
        materials["paved"] = mat
    return _node(parent, cracks, tool.commit(), materials["paved"], SCENE)

# The top and the near edge of a walkable deck in the 3D view.
static func deck(parent: Node3D, id: String, size: Vector3, top: float, region: Vector4, edge: float) -> void:
    flat(parent, id, Vector3(0, top, 0), Vector2(size.x, size.z), region, false)
    scene(parent, id, Vector3(0, top-edge, -size.z*0.5-0.02), edge, size.x)

static func _card(parent: Node3D, id: String, at: Vector3, height: float, width: float, flip: bool, mat: Material, layer: int) -> MeshInstance3D:
    var shape := texture(id).get_size()
    var mesh := QuadMesh.new()
    mesh.size = Vector2(width if width > 0.0 else height*shape.x/shape.y, height)
    mesh.center_offset = Vector3(0, height*0.5, 0)
    var card := _node(parent, id, mesh, mat, layer)
    card.position = at
    if flip:
        card.set_instance_shader_parameter("region", Vector4(1,0,-1,1))
    return card

static func _node(parent: Node3D, id: String, mesh: Mesh, mat: Material, layer: int) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = "Card_"+id
    node.mesh = mesh
    node.material_override = mat
    node.layers = layer
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node, true)
    return node

static func box(body: Node3D, size: Vector3, at := Vector3.ZERO) -> CollisionShape3D:
    var shape := BoxShape3D.new()
    shape.size = size
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position = at
    body.add_child(collision)
    return collision
