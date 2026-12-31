extends RefCounted
# Painted side-view skin of stages 2-10. One set of pictures per world, cut to
# a fixed scale by tools/build_side_worlds.py; the sizes are in SideWorldData.
const Paint = preload("res://scripts/side_paint.gd")
const Terrain = preload("res://scripts/side_terrain.gd")
const Data = preload("res://scripts/side_world_data.gd")
const WORLD_ART := "res://assets/backgrounds/side_stage%02d/%s.webp"
const COMMON_ART := "res://assets/backgrounds/side_common/%s.webp"
const FACE_X := Paint.FACE_X
const DEPTH := 8.0
const WALL_REPEAT := 3.2
const CAP_TAIL := 0.8 # Wall painted into the lower part of the cap picture.
const CORNER_WIDTH := 2.0
const CORNER_TAIL := 4.0
# Where the first joint of the corner stones is painted; five equal ones follow.
const JOINT := [0.27,0.165,0.17,0.228,0.215,0.19,0.22,0.2,0.17,0.215,0.208,0.235,0.225,0.243,0.168]
const BLEND := 2.5 # Beside a step the wall takes on the shade of the lower side.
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

# The walkway on part `i` of `parts` (side_terrain.gd). A jump gap and the
# higher side of a step close with corner stones.
static func run(parent: Node3D, parts: Array, i: int) -> void:
    var part: Array = parts[i]
    var enter := Terrain.joint(parts, i)
    var leave := Terrain.joint(parts, i+1)
    # Height of the step this part ends in on either side, 0 without one.
    var steps := Vector2(maxf(0.0, enter[1]) if enter[0] == "step" else 0.0, maxf(0.0, -leave[1]) if leave[0] == "step" else 0.0)
    var open_start: bool = enter[0] == "gap" or steps.x > 0.0
    var open_end: bool = leave[0] == "gap" or steps.y > 0.0
    var a: float = part[0]+(0.4 if open_start else 0.0)
    var b: float = part[1]-(0.4 if open_end else 0.0)
    var rows := Terrain.rows(parts, i)+[a, b]
    var top := func(z: float) -> float: return Terrain.path_at(parts, i, z)
    var edge: float = world["cap"]+CAP_TAIL
    var shades := [[0.3,1.0],[edge,1.0],[edge+0.9,0.9],[edge+2.4,0.66],[DEPTH,0.36]]
    var sunk := func(z: float) -> float:
        return steps.x*(1.0-smoothstep(0.0, BLEND, z-part[0]))+steps.y*(1.0-smoothstep(0.0, BLEND, part[1]-z))
    _wall(parent, Terrain.cuts(rows+([part[0]+BLEND*0.5, part[0]+BLEND] if steps.x > 0.0 else [])+([part[1]-BLEND*0.5, part[1]-BLEND] if steps.y > 0.0 else []), a, b),
        top, FACE_X, shades, sunk)
    # Behind the corner stones of a step the wall of the lower side goes on.
    shades[0] = [0.12,1.0]
    if steps.x > 0.0:
        _wall(parent, [part[0], a], func(_z: float) -> float: return part[2]-steps.x, FACE_X, shades)
    if steps.y > 0.0:
        _wall(parent, [b, part[1]], func(_z: float) -> float: return part[3]-steps.y, FACE_X, shades)
    # The wall under the cap stones is painted for a level run: on a slope and
    # beside a step it fades into the wall behind it.
    var sloped := absf(part[3]-part[2]) > 0.05
    var fades := [enter[0] in ["step","bend"], leave[0] in ["step","bend"]]
    var tail := func(z: float) -> float:
        if sloped:
            return 0.0
        return minf(clampf((z-a)/BLEND, 0.0, 1.0) if fades[0] else 1.0, clampf((b-z)/BLEND, 0.0, 1.0) if fades[1] else 1.0)
    var cuts := Terrain.cuts(rows+([a+minf(BLEND, (b-a)*0.5)] if fades[0] and not sloped else [])+([b-minf(BLEND, (b-a)*0.5)] if fades[1] and not sloped else []), a, b)
    for k in range(cuts.size()-1):
        _caps(parent, cuts[k], cuts[k+1], top, tail)
    var width := minf(CORNER_WIDTH, (part[1]-part[0])*(0.5 if open_start and open_end else 1.0))
    if open_start:
        _corner(parent, part[0], part[0]+width, part[2], steps.x)
    if open_end:
        _corner(parent, part[1], part[1]-width, part[3], steps.y)
    if enter[0] == "step" and enter[1] < 0.0:
        _nook(parent, part[0], 1.0, part[2], i)
    if leave[0] == "step" and leave[1] > 0.0:
        _nook(parent, part[1], -1.0, part[3], i)

static func _caps(parent: Node3D, z0: float, z1: float, top: Callable, tail: Callable) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var edge: float = world["cap"]+CAP_TAIL
    var rows := [-world["rise"], world["cap"]+0.05, world["cap"]+0.35, edge]
    for r in range(rows.size()-1):
        var corners := []
        for pick in [[z0,r],[z1,r],[z1,r+1],[z0,r+1]]:
            # Inset: the repeating picture must not wrap over its own upper edge.
            var down: float = (rows[pick[1]]+world["rise"])/(edge+world["rise"])
            corners.append([Vector3(FACE_X-0.02, top.call(pick[0])-rows[pick[1]], pick[0]), Vector2(pick[0]/world["span"], lerpf(0.02, 0.985, down)),
                1.0, tail.call(pick[0]) if pick[1] > 1 else 1.0])
        Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), material("caps", true), "PaintedCaps")

# `sunk` lowers the shading of the wall, all but its upper edge, at a place.
static func _wall(parent: Node3D, cuts: Array, top: Callable, x: float, rows: Array, sunk := Callable()) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in range(cuts.size()-1):
        for r in range(rows.size()-1):
            var corners := []
            for pick in [[cuts[k],r],[cuts[k+1],r],[cuts[k+1],r+1],[cuts[k],r+1]]:
                var at := Vector3(x, top.call(pick[0])-rows[pick[1]][0], pick[0])
                if pick[1] > 0 and sunk.is_valid():
                    at.y -= sunk.call(pick[0])
                var spot := parent.position+at
                corners.append([at, Vector2(spot.z/world["span"], (-world["cap"]-CAP_TAIL-spot.y)/WALL_REPEAT), rows[pick[1]][1]])
            Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), material("wall", true), "PaintedWall")

# Corner stones at the end of a run. Over a step of the height `step` they
# reach down to the lower side only and fade into its wall.
static func _corner(parent: Node3D, edge: float, inner: float, top: float, step := 0.0) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var height: float = world["rise"]+world["cap"]+CORNER_TAIL
    var reach := absf(inner-edge)/CORNER_WIDTH
    var knee: float = world["rise"]+world["cap"]+CAP_TAIL
    var rows := [[0.0,1.0],[knee,1.0],[knee+0.9,0.9],[knee+2.4,0.66],[height,0.56]]
    if step > 0.0:
        var foot: float = world["rise"]+step
        rows = [[0.0,1.0],[foot+0.05,1.0],[foot+0.75,1.0,0.0]]
    for r in range(rows.size()-1):
        var corners := []
        for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
            var row: Array = rows[pick[1]]
            corners.append([Vector3(FACE_X-0.04, top+world["rise"]-row[0], inner if pick[0] else edge), Vector2(pick[0]*reach, row[0]/height), row[1], row[2] if row.size() > 2 else 1.0])
        Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), _worn(), "PaintedCorner")

# The end of the wall, its outer side worn round stone by stone.
static func _worn() -> ShaderMaterial:
    if not materials.has("worn"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_corner.gdshader")
        mat.set_shader_parameter("paint", texture("corner"))
        mat.set_shader_parameter("size", Vector2(CORNER_WIDTH, world["rise"]+world["cap"]+CORNER_TAIL))
        mat.set_shader_parameter("crown", world["rise"])
        mat.set_shader_parameter("joint", JOINT[stage-1])
        materials["worn"] = mat
    return materials["worn"]

# The corner at the foot of a step: soft shade on the cap stones and a clump of
# the world's own growth. `away` points from the step to the lower side.
static func _nook(parent: Node3D, z: float, away: float, top: float, seed: int) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := [[0.0,0.5],[world["cap"],0.42],[world["cap"]+CAP_TAIL,0.0]]
    for r in range(rows.size()-1):
        for pick in [[0,r],[1,r],[1,r+1],[0,r],[1,r+1],[0,r+1]]:
            tool.set_color(Color(0.05, 0.05, 0.09, 0.0 if pick[0] else rows[pick[1]][1]))
            tool.add_vertex(Vector3(FACE_X-0.05, top-rows[pick[1]][0], z+away*0.9*pick[0]))
    Paint._add(parent, tool.commit(), Paint.dusk(), "PaintedNook")
    var kind := posmod(seed*7, 4)
    tool = SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var corners := []
    for pick in [[0,1],[1,1],[1,0],[0,0]]:
        corners.append([Vector3(FACE_X-0.06, top-0.1+0.62*pick[1], z+away*(-0.12+1.15*pick[0])), Vector2((kind+0.01+0.98*pick[0])*0.25, 0.99-0.98*pick[1]), 0.95])
    Paint._quad(tool, corners)
    Paint._add(parent, tool.commit(), material("undergrowth"), "PaintedClump")

# A jump block: the world's cut stone slab on a narrower core of its wall.
static func block(parent: Node3D, top: float) -> void:
    var x := FACE_X-0.1
    var slab: float = world["slab"]
    if top > slab:
        _wall(parent, [-0.92, 0.92], func(_z: float) -> float: return top, x,
            [[slab-0.12,0.5],[slab+0.03,0.55],[minf(slab+0.35, top-0.01),0.95],[top,0.84]])
    card(parent, "slab", Vector3(x-0.02, top+0.03-slab, 0), slab).name = "PaintedSlab"

static func water(parent: Node3D, z0: float, z1: float, surface: float) -> void:
    if not materials.has("moat"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_lava.gdshader") if world["water"] == "lava" else preload("res://assets/materials/painted_water.gdshader")
        mat.set_shader_parameter("paint", texture("water"))
        materials["moat"] = mat
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var corners := []
    for pick in [[z0-Paint.WORN,0.0],[z1+Paint.WORN,0.0],[z1+Paint.WORN,DEPTH],[z0-Paint.WORN,DEPTH]]:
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
