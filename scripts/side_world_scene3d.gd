extends Node3D
# The 3D view of the ten stages, dressed in the pictures of the side view.
# Few plain surfaces carry the painted stone; trees, statues, banners and the
# scenery beside the route are standing pictures of two triangles each.
const Paint = preload("res://scripts/side_world_paint.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Course = preload("res://scripts/side_world_course.gd")
const Dressing = preload("res://scripts/side_world_dressing.gd")
const Yard = preload("res://scripts/side_sample_art.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const LAYER := 2 # Only the 3D camera draws it.
const PATH := 2.75 # Half width of the walkway; the unseen walls stand here.
const LIP := 0.42 # Kerb between the walkway and the land beside it.
const LAND := [[PATH,0.0,0.96],[9.0,0.0,0.88],[26.0,1.2,0.75],[90.0,7.0,0.68]] # Distance, rise, light.
const DEPTH := 8.0
# What grows beside the route: ground picture, its colour and brightness.
# Worlds without an entry stay paved with their own stone.
const SOIL := {
    1: ["grass", Color(1.0,0.86,0.62), 0.86],
    2: ["grass", Color(0.98,0.98,0.95), 0.95], 3: ["grass", Color(0.9,0.86,0.95), 0.72],
    4: ["snow", Color(0.86,0.93,1.0), 0.8], 6: ["grass", Color(1.0,0.93,0.75), 1.05],
    8: ["earth", Color(0.6,0.68,1.0), 0.6], 9: ["grass", Color(0.66,0.82,0.95), 0.68],
    10: ["grass", Color(0.95,1.0,0.95), 0.95],
}
const SOIL_SIZE := 6.0
# Rows of low growth: distance from the middle, width, shortest and longest
# step along the route, share of the land beyond the gate that is covered.
const GROWTH := [
    [Vector2(2.95,3.3), Vector2(0.55,1.0), 2.0, 5.0, 0.15],
    [Vector2(4.2,6.0), Vector2(1.2,2.3), 2.0, 4.4, 0.3],
    [Vector2(7.0,12.0), Vector2(1.8,3.4), 2.6, 5.4, 0.5],
]
const BEHIND := 40.0
# Where the route of each stage leads: picture and its height in metres.
const GATES := {1: ["mid_c", 8.0], 2: ["pavilon", 8.0], 3: ["oromtorony", 9.0], 4: ["jegkapu", 8.5], 5: ["scene", 10.0],
    6: ["szelmalom", 10.0], 7: ["vaskapu", 8.0], 8: ["viadukt", 8.0], 9: ["kapuerod", 9.0], 10: ["uvegablak_kapu", 9.0]}
const GATE_BEHIND := 6.0
const BEYOND := 170.0
const CHUNK := 64.0 # Pictures of one kind share a mesh along this length.
const SIGHT := 230.0
const SKY_AT := 420.0
const FAR_AT := 330.0
var _horizon: Node3D
var _bins := {}
var _mats := {}
var _air := Color.WHITE
var _course := {}
var _last := {}
const BORDER := Vector2(5.8, 1.13) # One repeat of the painted foreground.
var _along := 1.0 # Metres of one repeat of the wall picture, along and down.
var _down := 1.0

static func build(game: Node3D, number: int, course: Dictionary) -> Node3D:
    var scene := Scene3D.new()
    scene.name = "SideScene3D"
    game.add_child(scene)
    scene._setup(number, course)
    return scene

func _setup(number: int, course: Dictionary) -> void:
    _course = course
    _along = Paint.world.get("wall_span", Paint.world["span"])
    _down = Paint.world.get("wall_repeat", Paint.WALL_REPEAT)
    var shade: Array = Paint.world["air"]
    _air = Color(shade[0], shade[1], shade[2]).lightened(0.12)
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]*5+number
    _ground(course["terrain"], soil(number), SOIL.has(number))
    for side: float in [-1.0, 1.0]:
        _dressing(number, side, rng)
        _growth(side, rng)
        _wings("near", side, 5.4, 14.0, Vector2(8.0,12.0), Color(0.82,0.87,0.93), rng)
        _wings("mid", side, 17.0, 30.0, Vector2(20.0,30.0), Color(0.92,0.95,1.0), rng)
    _flush()
    _backdrop()

func _paint(id: String, shader: Shader) -> ShaderMaterial:
    if not _mats.has(id):
        var mat := ShaderMaterial.new()
        mat.shader = shader
        mat.set_shader_parameter("paint", Paint.texture(id))
        mat.set_shader_parameter("air", _air)
        mat.set_shader_parameter("mound", id == "scene" or id.begins_with("near") or id.begins_with("mid"))
        _mats[id] = mat
    return _mats[id]

func stone() -> ShaderMaterial:
    var mat := _paint("wall", preload("res://assets/materials/painted_ground.gdshader"))
    if Paint.stage == 1:
        # The sunlit wall is painted too bright for a whole walkway of it.
        mat.set_shader_parameter("wash", Color(0.9,0.93,1.0))
        mat.set_shader_parameter("gain", 0.84)
    return mat

func soil(number: int) -> ShaderMaterial:
    if not SOIL.has(number):
        return stone()
    var item: Array = SOIL[number]
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://assets/materials/painted_ground.gdshader")
    mat.set_shader_parameter("paint", load("res://assets/backgrounds/side_common/ground_%s.webp" % item[0]))
    mat.set_shader_parameter("wash", item[1])
    mat.set_shader_parameter("gain", item[2])
    mat.set_shader_parameter("air", _air)
    return mat

func cutout(id: String) -> ShaderMaterial:
    return _paint(id, preload("res://assets/materials/painted_cutout.gdshader"))

static func _tool() -> SurfaceTool:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    return tool

static func _mesh(parent: Node3D, tool: SurfaceTool, mat: Material, node_name: String) -> MeshInstance3D:
    var mesh := Pit._add(parent, tool.commit(), mat, node_name)
    mesh.layers = LAYER
    return mesh

# --- Ground ---------------------------------------------------------------

func _ground(terrain: Array, land: Material, grown: bool) -> void:
    var first: Array = terrain[0]
    var last: Array = terrain[-1]
    var parts := [[first[0]-BEHIND, first[0], first[2], first[2]]]
    parts.append_array(terrain)
    parts.append([last[1], last[1]+BEYOND, last[3], last[3]])
    for i in range(parts.size()):
        var part: Array = parts[i]
        var floor_tool := _tool()
        var land_tool := _tool()
        var trim := _tool()
        # Worn, lighter middle of the walkway.
        for strip in [[-PATH,-1.3,0.86,1.06],[-1.3,1.3,1.06,1.06],[1.3,PATH,1.06,0.86]]:
            _flat(floor_tool, part, [strip[0],0.0,strip[2]], [strip[1],0.0,strip[3]])
        for side: float in [-1.0, 1.0]:
            for k in range(LAND.size()-1):
                _flat(land_tool, part, [LAND[k][0]*side,LIP+LAND[k][1],LAND[k][2]], [LAND[k+1][0]*side,LIP+LAND[k+1][1],LAND[k+1][2]], grown)
            _kerb(trim, part, side)
        var before: Array = parts[i-1] if i > 0 else []
        if not before.is_empty() and (before[1] < part[0]-0.01 or part[2]-before[3] > 0.05):
            _bank(floor_tool, trim, part[0], part[2])
        var middle := Node3D.new()
        middle.name = "SceneGround%d" % i
        add_child(middle)
        _mesh(middle, floor_tool, stone(), "SceneStone")
        _mesh(middle, land_tool, land, "LandscapeShelf")
        _mesh(middle, trim, cutout("caps"), "SceneKerb")

# A strip along the route between two [x, height over the walkway, light].
func _flat(tool: SurfaceTool, part: Array, a: Array, b: Array, grown := false) -> void:
    var corners := []
    for pick in [[a,0],[a,1],[b,1],[b,0]]:
        var at: Array = pick[0]
        var z: float = part[pick[1]]
        corners.append([Vector3(at[0], part[2+pick[1]]+at[1], z), Vector2(-at[0],-z)/SOIL_SIZE if grown else Vector2(z/_along, at[0]/_down), at[2]])
    _quad(tool, corners, Vector3.UP)

static func _quad(tool: SurfaceTool, corners: Array, normal: Vector3) -> void:
    tool.set_normal(normal)
    Pit._quad(tool, corners)

# The painted cap stones with their tufts stand along both sides of the route.
func _kerb(tool: SurfaceTool, part: Array, side: float) -> void:
    var tall: float = Paint.world["rise"]+Paint.world["cap"]
    var low := tall/(tall+Paint.CAP_TAIL)
    var height: float = LIP*tall/Paint.world["cap"]
    var corners := []
    for pick in [[0,1],[1,1],[1,0],[0,0]]:
        var z: float = part[pick[0]]
        corners.append([Vector3(PATH*side, part[2+pick[0]]+height*pick[1], z), Vector2(z/Paint.world["span"], 0.02 if pick[1] else low), 0.96])
    _quad(tool, corners, Vector3(-side,0,0))

# The face of a far bank or of a step up, across the whole land.
func _bank(tool: SurfaceTool, trim: SurfaceTool, z: float, top: float) -> void:
    var edge: float = Paint.world["cap"]+Paint.CAP_TAIL
    var rise: float = Paint.world["rise"]
    var spans := [[-PATH,PATH,0.0,0.0]]
    for side: float in [-1.0, 1.0]:
        for k in range(LAND.size()-1):
            spans.append([LAND[k][0]*side, LAND[k+1][0]*side, LIP+LAND[k][1], LIP+LAND[k+1][1]])
    var rows := [[0.0,0.95],[1.4,0.88],[3.0,0.6],[DEPTH,0.16]]
    for span: Array in spans:
        for r in range(rows.size()-1):
            var corners := []
            for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
                var down: float = rows[pick[1]][0]
                corners.append([Vector3(span[pick[0]], top+span[2+pick[0]]-down, z), Vector2(span[pick[0]]/_along, down/_down), rows[pick[1]][1]])
            _quad(tool, corners, Vector3.FORWARD)
        # No tufts in front of the landing edge itself.
        var over := 0.0 if span[2] == 0.0 else rise
        var lip := []
        for pick in [[0,over],[1,over],[1,-edge],[0,-edge]]:
            lip.append([Vector3(span[pick[0]], top+span[2+pick[0]]+pick[1], z-0.03), Vector2(span[pick[0]]/Paint.world["span"], clampf((rise-pick[1])/(rise+edge), 0.02, 0.985)), 1.0])
        _quad(trim, lip, Vector3.FORWARD)

# --- Standing pictures ----------------------------------------------------

# Queues a picture facing the 3D camera; `at` is the middle of its lower edge.
# `part` is the share of the picture's width that is shown.
func _stand(id: String, at: Vector3, size: Vector2, flip: bool, tint := Color.WHITE, part := Vector2(0,1)) -> void:
    var key := [id, int(floor(at.z/CHUNK))]
    if not _bins.has(key):
        _bins[key] = _tool()
    var tool: SurfaceTool = _bins[key]
    var half := size.x*0.5*(-1.0 if flip else 1.0)
    for pick in [[1,1,0.0],[-1,1,1.0],[-1,0,1.0],[1,1,0.0],[-1,0,1.0],[1,0,0.0]]:
        tool.set_color(tint)
        tool.set_uv(Vector2(clampf(lerpf(part.x,part.y,pick[2]),0.004,0.996), 0.996 if pick[1] == 0 else 0.004))
        tool.add_vertex(at+Vector3(half*pick[0], size.y*pick[1], 0))

# Queues the soft shade under a picture; all of them share one material.
func _shade(at: Vector3, wide: float, deep: float) -> void:
    var key := ["shade", int(floor(at.z/CHUNK))]
    if not _bins.has(key):
        _bins[key] = _tool()
    for pick in [[-1,1],[1,1],[1,-1],[-1,1],[1,-1],[-1,-1]]:
        _bins[key].set_uv(Vector2(pick[0]+1, pick[1]+1)*0.5)
        _bins[key].add_vertex(at+Vector3(wide*0.5*pick[0], 0.07, deep*0.5*pick[1]))

func _flush() -> void:
    var soft := ShaderMaterial.new()
    soft.shader = preload("res://assets/materials/painted_shade.gdshader")
    for key: Array in _bins:
        var mesh := _mesh(self, _bins[key], soft if key[0] == "shade" else cutout(key[0]), "Scene_%s_%d" % [str(key[0]).trim_prefix("common/"), key[1]])
        mesh.visibility_range_end = SIGHT+CHUNK*0.5
    _bins.clear()

func _dressing(number: int, side: float, rng: RandomNumberGenerator) -> void:
    var props: Dictionary = Yard.sizes() if number == 1 else Dressing.pictures()
    var flames: Dictionary = {"brazier": 0.95, "fire_bowl": 0.85} if number == 1 else Worlds.WORLDS[number]["flames"]
    for item: Array in Yard.standing(_course, rng) if number == 1 else Dressing.standing(_course, props, rng):
        var size: Array = props[item[0]]
        var half: float = size[1]*0.5
        var at := Vector3(side*(PATH+0.35+half+(rng.randf_range(0.5,1.2) if size[2] == "tall" else rng.randf_range(0.0,0.4))),
            Course.height_at(_course, item[1])+LIP-0.05, item[1])
        _stand(item[0], at, Vector2(size[1], size[0]), item[0] in (Yard.MIRRORED if number == 1 else Dressing.MIRRORED) and rng.randf() < 0.5)
        _shade(at, size[1]*1.35, 1.5)
        if flames.has(item[0]):
            Pit.flame(self, at+Vector3(0, size[0]-0.22, -0.03), flames[item[0]], rng.randf())
            face(get_child(-1))

# Clumps of the world's own bushes, flowers or rubble cover the land between
# the kerb and the scenery, dense beside the route and looser further out.
func _growth(side: float, rng: RandomNumberGenerator) -> void:
    var end: float = _course["terrain"][-1][1]
    for row: Array in GROWTH:
        var z := -10.0+rng.randf_range(0.0, row[2])
        while z < end+BEYOND*row[4]:
            var wide: float = rng.randf_range(row[1].x, row[1].y)
            var x: float = rng.randf_range(row[0].x, row[0].y)+wide*0.5
            if not _over_gap(z):
                var kind := rng.randi_range(0, 3)
                var at := Vector3(side*x, Course.height_at(_course, z)+LIP+_rise(x)-0.04*wide, z)
                _stand("undergrowth", at, Vector2(wide, wide*rng.randf_range(0.52,0.66)), rng.randf() < 0.5, Color.WHITE*rng.randf_range(0.86,1.06), Vector2(kind+0.01,kind+0.99)*0.25)
                if wide > 1.0:
                    _shade(at+Vector3(0,0.04*wide,-0.1), wide*1.2, 1.2)
            z += rng.randf_range(row[2], row[3])

# The painted places line the route like the wings of a stage, in the order
# in which the side view travels through them.
func _wings(id: String, side: float, inner: float, wide: float, step: Vector2, tint: Color, rng: RandomNumberGenerator) -> void:
    var places: int = Paint.world["places"]
    var end: float = _course["terrain"][-1][1]
    var z := -14.0+rng.randf_range(0.0, step.x)
    while z < end+BEYOND*0.8:
        var place := clampi(int(z/end*places), 0, places-1)
        if Paint.world.has("mixed"): # One garden all along: its pictures alternate.
            var kinds := 3
            _last[id] = (_last.get(id, 0)+rng.randi_range(1, kinds-1)) % kinds
            place = _last[id]
        var picture := "%s_%s" % [id, "abcd"[place]]
        if id == "mid" and Paint.stage > 1:
            _last[id] = _last.get(id, 0)+1
            if _last[id] % 3 == 2:
                picture = "scene"
        # Through the material: it keeps the picture loaded between two pieces.
        var pixels: Vector2 = cutout(picture).get_shader_parameter("paint").get_size()
        var width: float = wide*rng.randf_range(0.85, 1.1)*Worlds.grow(Paint.stage, picture)
        var height := width*pixels.y/pixels.x
        if not _over_gap(z):
            var x := inner+width*0.5+rng.randf_range(0.0, 2.0)
            var ground := Course.height_at(_course, z)+LIP+_rise(inner+1.0)
            _stand(picture, Vector3(side*x, ground-(Worlds.sink(Paint.stage, picture)+0.02)*height, z), Vector2(width, height), rng.randf() < 0.5, tint)
            if id == "near":
                _shade(Vector3(side*x, ground, z-0.5), width*1.05, 5.0)
                _border(side, x-width*0.5, Vector2(ground, z-0.7), rng)
        z += rng.randf_range(step.x, step.y)

# The painted foreground hides the foot of a painted place; a bush closes its near end.
func _border(side: float, inner: float, at: Vector2, rng: RandomNumberGenerator) -> void:
    for i in range(2):
        _stand("border", Vector3(side*(inner+BORDER.x*(i+0.5)), at.x-0.1, at.y), BORDER, false, Color.WHITE)
    var kind := rng.randi_range(0, 3)
    _stand("undergrowth", Vector3(side*inner, at.x-0.08, at.y-0.1), Vector2(2.6,1.5), rng.randf() < 0.5, Color.WHITE, Vector2(kind+0.01,kind+0.99)*0.25)

# The landmark the route leads to, a little behind the finish banner.
static func gateway(game: Node3D, number: int, end: float) -> Node3D:
    var gate := Node3D.new()
    gate.name = "FortressGateVisual"
    gate.position = Vector3(0, 0, end+GATE_BEHIND)
    game.add_child(gate)
    var card := face(Paint.card(gate, GATES[number][0], Vector3(0, -0.1, 0), GATES[number][1]))
    card.name = "PaintedGate"
    return gate

func _over_gap(z: float) -> bool:
    return _course["gaps"].any(func(gap: Vector2): return z > gap.x-0.6 and z < gap.y+0.6)

static func _rise(x: float) -> float:
    for k in range(LAND.size()-1):
        if x < LAND[k+1][0]:
            return lerpf(LAND[k][1], LAND[k+1][1], (x-LAND[k][0])/(LAND[k+1][0]-LAND[k][0]))
    return LAND[-1][1]

# Turns a side-view card towards the 3D camera and hands it to that view.
static func face(card: Node3D) -> Node3D:
    card.name = "Scene"+String(card.name).validate_node_name().trim_prefix("_").get_slice("_", 0)
    card.rotation.y = -PI*0.5
    (card as MeshInstance3D).layers = LAYER
    return card

# --- Plain bodies ---------------------------------------------------------

# Skin of a jump block: stone faces, the world's slab along its front edge.
func block(parent: Node3D, width: float, height: float, depth: float) -> void:
    var tool := _tool()
    var half := width*0.5
    var span := _along
    var z := -depth*0.5
    var world_z := parent.position.z
    _quad(tool, [[Vector3(-half,height,z),Vector2((world_z+z)/span,-half/_down),1.18],[Vector3(-half,height,-z),Vector2((world_z-z)/span,-half/_down),1.18],
        [Vector3(half,height,-z),Vector2((world_z-z)/span,half/_down),1.18],[Vector3(half,height,z),Vector2((world_z+z)/span,half/_down),1.18]], Vector3.UP)
    _quad(tool, [[Vector3(-half,height,z),Vector2(-half/span,0),0.8],[Vector3(half,height,z),Vector2(half/span,0),0.8],
        [Vector3(half,0,z),Vector2(half/span,height/_down),0.7],[Vector3(-half,0,z),Vector2(-half/span,height/_down),0.7]], Vector3.FORWARD)
    _mesh(parent, tool, stone(), "SceneBlock")
    var slab: float = Paint.world["slab"]
    _strip(parent, "slab", Vector3(0, height+0.03-slab, z-0.03), width+0.1, slab, 3)

# A ferry: the painted bridge on its front edge, planks of the same wood on top.
func ferry(parent: Node3D, size: Vector3) -> void:
    var height: float = Paint.world["bridge"]
    var top := size.y*0.5+0.06
    _strip(parent, "bridge", Vector3(0, top-height, -size.z*0.5-0.02), size.x, height, 2)
    var tool := _tool()
    var rows := 5
    for i in range(rows):
        var z0 := -size.z*0.5+size.z*i/rows
        var corners := []
        for pick in [[-1,1],[1,1],[1,0],[-1,0]]:
            corners.append([Vector3(size.x*0.5*pick[0], top-0.03, z0+size.z/rows*pick[1]), Vector2(pick[0]+1.0, 0.22 if pick[1] else 0.62), 0.92+0.12*(i % 2)])
        _quad(tool, corners, Vector3.UP)
    _mesh(parent, tool, cutout("bridge"), "SceneDeck")

# `count` copies of a picture side by side across the route.
func _strip(parent: Node3D, id: String, at: Vector3, width: float, height: float, count: int) -> void:
    var tool := _tool()
    for i in range(count):
        var a := -width*0.5+width*i/count
        var b := a+width/count
        _quad(tool, [[at+Vector3(a,height,0),Vector2(0.996,0.004),1.0],[at+Vector3(b,height,0),Vector2(0.004,0.004),1.0],
            [at+Vector3(b,0,0),Vector2(0.004,0.996),1.0],[at+Vector3(a,0,0),Vector2(0.996,0.996),1.0]], Vector3.FORWARD)
    _mesh(parent, tool, cutout(id), "SceneStrip_"+id)

# The moat crosses the whole land as a river of the same painted liquid.
func liquid(parent: Node3D, span: float, surface: float) -> void:
    var tool := _tool()
    for strip in [[-90.0,-PATH],[-PATH,PATH],[PATH,90.0]]:
        var corners := []
        for pick in [[0,0],[1,0],[1,1],[0,1]]:
            corners.append([Vector3(strip[pick[0]], surface, (pick[1]-0.5)*span), Vector2(strip[pick[0]]/6.0, 0.9-0.86*pick[1]), 1.0])
        _quad(tool, corners, Vector3.UP)
    _mesh(parent, tool, (Pit if Paint.stage == 1 else Paint).materials["moat"], "SceneLiquid")

# --- Horizon --------------------------------------------------------------

func _backdrop() -> void:
    _horizon = Node3D.new()
    _horizon.name = "SceneHorizon"
    _horizon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(_horizon)
    _panorama("sky", SKY_AT, 1100.0, -150.0, 1, 0.03)
    _panorama("far", FAR_AT, 420.0, -26.0, 3, 0.0)

func _panorama(id: String, away: float, width: float, low: float, count: int, trim: float) -> void:
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.disable_fog = true
    mat.albedo_texture = Paint.texture(id)
    mat.render_priority = -10 if id == "sky" else -9
    if id != "sky":
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var pixels := mat.albedo_texture.get_size()
    var height := width*pixels.y/pixels.x
    var tool := _tool()
    for i in range(count):
        var left := (i-count*0.5)*width
        for pick in [[0,1],[1,1],[1,0],[0,1],[1,0],[0,0]]:
            tool.set_uv(Vector2(lerpf(trim, 1.0-trim, pick[0] if i % 2 else 1-pick[0]), 0.998-0.996*pick[1]))
            tool.add_vertex(Vector3(left+width*pick[0], low+height*pick[1], away))
    var mesh := _mesh(_horizon, tool, mat, "Scene_"+id)
    mesh.extra_cull_margin = 200.0

func _process(_delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    if camera != null:
        _horizon.global_position = Vector3(camera.global_position.x*0.9, camera.global_position.y*0.8, camera.global_position.z)
