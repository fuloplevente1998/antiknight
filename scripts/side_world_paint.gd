extends RefCounted
# Painted side-view skin of stages 2-10. One set of pictures per world, cut to
# a fixed scale by tools/build_side_worlds.py; the sizes are in SideWorldData.
const Paint = preload("res://scripts/side_paint.gd")
const Data = preload("res://scripts/side_world_data.gd")
const WORLD_ART := "res://assets/backgrounds/side_stage%02d/%s.webp"
const COMMON_ART := "res://assets/backgrounds/side_common/%s.webp"
const FACE_X := Paint.FACE_X
const DEPTH := 8.0
const WALL_REPEAT := 3.2
const CAP_TAIL := 0.8 # Wall painted into the lower part of the cap picture.
const CORNER_WIDTH := 2.0
const CORNER_TAIL := 4.0
const SLAB_WIDTH := 2.06
const BRIDGE_WIDTH := 2.5
const FIRE_CELL := 116.0/256.0 # Width to height of one painted flame.
# Stage 1 keeps its own side view (side_paint.gd); its 3D view shares this skin.
const STAGE_ONE := {"span": 16.0, "cap": 0.8, "rise": 0.05, "slab": 0.64, "wall_span": 7.0783, "wall_repeat": 4.424, "water": "viz", "places": 3, "mixed": true, "air": [0.80,0.78,0.66],
    "files": {"caps": "side_stage01/kerb", "sky": "parallax/stage01/01_sky", "far": "parallax/stage01/02_far"}}
static var stage := 2
static var world := {}
static var materials := {}

static func use(number: int) -> void:
    if stage != number or world.is_empty():
        materials.clear() # Only one world's pictures stay in memory.
    stage = number
    world = STAGE_ONE if number == 1 else Data.WORLDS[str(number)]

static func texture(id: String) -> Texture2D:
    var files: Dictionary = world.get("files", {})
    if files.has(id):
        return load("res://assets/backgrounds/%s.webp" % files[id]) as Texture2D
    return load(COMMON_ART % id.trim_prefix("common/") if id.begins_with("common/") else WORLD_ART % [stage, id]) as Texture2D

static func material(id: String, repeat := false) -> StandardMaterial3D:
    if materials.has(id):
        return materials[id]
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = texture(id)
    mat.texture_repeat = repeat
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    if id != "wall":
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    materials[id] = mat
    return mat

# One run of walkway from z0 to z1. An open end (jump gap or a drop to a lower
# terrace) closes with corner stones.
static func run(parent: Node3D, z0: float, z1: float, y0: float, y1: float, open_start: bool, open_end: bool) -> void:
    var a := z0+(0.4 if open_start else 0.0)
    var b := z1-(0.4 if open_end else 0.0)
    var top := func(z: float) -> float: return lerpf(y0, y1, (z-z0)/(z1-z0))
    var edge: float = world["cap"]+CAP_TAIL
    _wall(parent, a, b, top, FACE_X, [[0.3,1.0],[edge,1.0],[edge+0.9,0.9],[edge+2.4,0.66],[DEPTH,0.36]])
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var corners := []
    for pick in [[a,0],[b,0],[b,1],[a,1]]:
        var y: float = top.call(pick[0])+(world["rise"] if pick[1] == 0 else -edge)
        # Inset: the repeating picture must not wrap over its own upper edge.
        corners.append([Vector3(FACE_X-0.02, y, pick[0]), Vector2(pick[0]/world["span"], 0.985 if pick[1] == 1 else 0.02), 1.0])
    Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), material("caps", true), "PaintedCaps")
    var width := minf(CORNER_WIDTH, (z1-z0)*(0.5 if open_start and open_end else 1.0))
    if open_start:
        _corner(parent, z0, z0+width, y0)
    if open_end:
        _corner(parent, z1, z1-width, y1)

static func _wall(parent: Node3D, z0: float, z1: float, top: Callable, x: float, rows: Array) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for r in range(rows.size()-1):
        var corners := []
        for pick in [[z0,r],[z1,r],[z1,r+1],[z0,r+1]]:
            var at := Vector3(x, top.call(pick[0])-rows[pick[1]][0], pick[0])
            var spot := parent.position+at
            corners.append([at, Vector2(spot.z/world["span"], (-world["cap"]-CAP_TAIL-spot.y)/WALL_REPEAT), rows[pick[1]][1]])
        Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), material("wall", true), "PaintedWall")

static func _corner(parent: Node3D, edge: float, inner: float, top: float) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var height: float = world["rise"]+world["cap"]+CORNER_TAIL
    var reach := absf(inner-edge)/CORNER_WIDTH
    var knee: float = world["rise"]+world["cap"]+CAP_TAIL
    var rows := [[0.0,1.0],[knee,1.0],[knee+0.9,0.9],[knee+2.4,0.66],[height,0.56]]
    for r in range(rows.size()-1):
        var corners := []
        for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
            var down: float = rows[pick[1]][0]
            corners.append([Vector3(FACE_X-0.04, top+world["rise"]-down, inner if pick[0] else edge), Vector2(pick[0]*reach, down/height), rows[pick[1]][1]])
        Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), material("corner"), "PaintedCorner")

# A jump block: the world's cut stone slab on a narrower core of its wall.
static func block(parent: Node3D, top: float) -> void:
    var x := FACE_X-0.1
    var slab: float = world["slab"]
    if top > slab:
        _wall(parent, -0.92, 0.92, func(_z: float) -> float: return top, x,
            [[slab-0.12,0.5],[slab+0.03,0.55],[minf(slab+0.35, top-0.01),0.95],[top,0.84]])
    card(parent, "slab", Vector3(x-0.02, top+0.03-slab, 0), slab).name = "PaintedSlab"

static func water(parent: Node3D, z0: float, z1: float, surface: float) -> void:
    if not materials.has("moat"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_water.gdshader") if world["water"] == "viz" else preload("res://assets/materials/painted_lava.gdshader")
        mat.set_shader_parameter("paint", texture("water"))
        materials["moat"] = mat
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var corners := []
    for pick in [[z0,0.0],[z1,0.0],[z1,DEPTH],[z0,DEPTH]]:
        corners.append([Vector3(FACE_X+0.1, surface-pick[1], pick[0]), Vector2(pick[0]/6.0, pick[1]/Paint.WATER_DEPTH), 1.0])
    Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), materials["moat"], "PaintedWater")

# The tall flame of a fire grate; the trap scales it with its phase.
static func fire(parent: Node3D, at: Vector3, height: float, beat: float) -> MeshInstance3D:
    if not materials.has("fire"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_flame.gdshader")
        mat.set_shader_parameter("paint", texture("common/fire"))
        materials["fire"] = mat
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := height*FIRE_CELL*0.5
    Paint._quad(tool, [[Vector3(0,height,-half),Vector2(0,0),beat], [Vector3(0,height,half),Vector2(1,0),beat],
        [Vector3(0,0,half),Vector2(1,1),beat], [Vector3(0,0,-half),Vector2(0,1),beat]])
    var mesh := Paint._add(parent, tool.commit(), materials["fire"], "PaintedFire")
    mesh.position = at
    return mesh

# A flat cut-out; `at` is the middle of its lower edge.
static func card(parent: Node3D, id: String, at: Vector3, height: float, flip := false) -> MeshInstance3D:
    var mat := material(id)
    var size := mat.albedo_texture.get_size()
    var half := height*size.x/size.y*0.5
    var left := 1.0 if flip else 0.0
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    Paint._quad(tool, [[Vector3(0,height,-half),Vector2(left,0),1.0], [Vector3(0,height,half),Vector2(1.0-left,0),1.0],
        [Vector3(0,0,half),Vector2(1.0-left,1),1.0], [Vector3(0,0,-half),Vector2(left,1),1.0]])
    var mesh := Paint._add(parent, tool.commit(), mat, "Painted_"+id.trim_prefix("common/"))
    mesh.position = at
    return mesh
