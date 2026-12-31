extends RefCounted
# Painted side-view skin of stage one. The 2D course shows no modelled scenery:
# walkway, obstacles, water and greenery are painted pictures
# (tools/build_side_paint.py), unshaded and side view only.
const Terrain = preload("res://scripts/side_terrain.gd")
const ART := "res://assets/backgrounds/side_stage01/%s.webp"
const LAYER := 4 # Render layer 3: side camera only.
const FACE_X := -2.72
const SPAN := 16.0 # Metres covered by one repeat of the cap stones.
const CAP_HEIGHT := 0.85
const CAP_RISE := 0.05 # The rounded cap edge starts a little inside the image.
const WALL_SPAN := 7.0783 # One repeat of the brick wall, along and down.
const WALL_REPEAT := 4.4240
const DEPTH := 7.0
# Cap joints within one repeat; a run always starts and ends on one.
const JOINTS := [0, 2, 4, 6, 8, 9, 10, 12, 13, 14]
const CORNER := Vector2(0.8, 4.57) # Rounded end stones at a jump gap.
const SLAB_HEIGHT := 0.64
const WATER_DEPTH := 3.05
const WORN := 0.4 # Reach of the see-through outer end of the end stones.
const SPIKES := Vector2(0.843, 0.342) # Heights of the blades' and the pad's picture.
static var materials := {}

static func material(id: String, repeat := false) -> StandardMaterial3D:
    if materials.has(id):
        return materials[id]
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = load(ART % id)
    mat.texture_repeat = repeat
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    if id != "wall":
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    materials[id] = mat
    return mat

# The walkway on part `i` of `parts` (side_terrain.gd). At a jump gap it closes
# with rounded corner stones, so wall and caps stop just inside its end.
static func run(parent: Node3D, parts: Array, i: int) -> void:
    var part: Array = parts[i]
    var open_start: bool = Terrain.joint(parts, i)[0] == "gap"
    var open_end: bool = Terrain.joint(parts, i+1)[0] == "gap"
    var a: float = part[0]+(0.2 if open_start else 0.0)
    var b: float = part[1]-(0.2 if open_end else 0.0)
    var cuts := Terrain.cuts(Terrain.rows(parts, i)+[a, b], a, b)
    var top := func(z: float) -> float: return Terrain.path_at(parts, i, z)
    # [distance below the top, brightness]: contact shadow, sunlit face, dusk.
    _wall(parent, cuts, top, FACE_X, [[0.3,0.5],[CAP_HEIGHT-0.04,0.5],[CAP_HEIGHT+0.16,0.84],[CAP_HEIGHT+0.5,0.95],[2.6,0.76],[DEPTH,0.4]])
    var first := _first_joint(roundi(part[1]-part[0]))
    for k in range(cuts.size()-1):
        var caps := SurfaceTool.new()
        caps.begin(Mesh.PRIMITIVE_TRIANGLES)
        var cap := []
        for pick in [[cuts[k],0],[cuts[k+1],0],[cuts[k+1],1],[cuts[k],1]]:
            var at := Vector3(FACE_X-0.02, top.call(pick[0])+CAP_RISE-pick[1]*CAP_HEIGHT, pick[0])
            cap.append([at, Vector2((first+pick[0]-part[0])/SPAN, pick[1]), 1.0])
        _quad(caps, cap)
        _add(parent, caps.commit(), material("caps", true), "PaintedCaps")
    if open_start:
        _corner(parent, part[0], part[2], false)
    if open_end:
        _corner(parent, part[1], part[3], true)

static func _wall(parent: Node3D, cuts: Array, top: Callable, x: float, rows: Array) -> void:
    var wall := SurfaceTool.new()
    wall.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in range(cuts.size()-1):
        for r in range(rows.size()-1):
            var corners := []
            for pick in [[cuts[k],r],[cuts[k+1],r],[cuts[k+1],r+1],[cuts[k],r+1]]:
                var at := Vector3(x, top.call(pick[0])-rows[pick[1]][0], pick[0])
                var world := parent.position+at
                corners.append([at, Vector2(world.z/WALL_SPAN, (0.7-world.y)/WALL_REPEAT), rows[pick[1]][1]])
            _quad(wall, corners)
    _add(parent, wall.commit(), material("wall", true), "PaintedWall")

static func _corner(parent: Node3D, edge: float, top: float, flip: bool) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var inner := edge+(-CORNER.x if flip else CORNER.x)
    var rows := [[0.0,1.0],[1.2,1.0],[2.6,0.78],[CORNER.y,0.55]]
    for r in range(rows.size()-1):
        var corners := []
        for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
            var down: float = rows[pick[1]][0]
            corners.append([Vector3(FACE_X-0.04, top+CAP_RISE-down, inner if pick[0] else edge), Vector2(pick[0], down/CORNER.y), rows[pick[1]][1]])
        _quad(tool, corners)
    _add(parent, tool.commit(), material("corner"), "PaintedCorner")

# A jump block: one long slab with its footing on a narrower brick core.
static func block(parent: Node3D, top: float) -> void:
    var x := FACE_X-0.1
    if top > SLAB_HEIGHT:
        var rows := [[SLAB_HEIGHT-0.1,0.55],[SLAB_HEIGHT+0.03,0.55],[minf(SLAB_HEIGHT+0.35, top),0.92],[maxf(top, SLAB_HEIGHT+0.36),0.86]]
        _wall(parent, [-0.92, 0.92], func(_z: float) -> float: return top, x, rows)
    var slab := card(parent, "slab", Vector3(x-0.02, top+0.02-SLAB_HEIGHT, 0), SLAB_HEIGHT)
    slab.name = "PaintedSlab"

# The moat seen through its cut side; `surface` is the resting waterline.
static func water(parent: Node3D, z0: float, z1: float, surface: float) -> void:
    if not materials.has("moat"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_water.gdshader")
        mat.set_shader_parameter("paint", load(ART % "water"))
        materials["moat"] = mat
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var corners := []
    for pick in [[z0-WORN,0.0],[z1+WORN,0.0],[z1+WORN,DEPTH],[z0-WORN,DEPTH]]:
        corners.append([Vector3(FACE_X+0.1, surface-pick[1], pick[0]), Vector2(pick[0]/6.0, pick[1]/WATER_DEPTH), 1.0])
    _quad(tool, corners)
    _add(parent, tool.commit(), materials["moat"], "PaintedWater")

# Burning coals: four painted frames, every fire on its own beat.
static func flame(parent: Node3D, at: Vector3, height: float, beat: float) -> void:
    if not materials.has("fire"):
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://assets/materials/painted_flame.gdshader")
        mat.set_shader_parameter("paint", load(ART % "flame"))
        materials["fire"] = mat
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := height*128.0/179.0*0.5
    var corners := []
    for pick in [[-half,0],[half,0],[half,1],[-half,1]]:
        corners.append([Vector3(0, height*(1-pick[1]), pick[0]), Vector2(0.0 if pick[0] < 0.0 else 1.0, pick[1]), beat])
    _quad(tool, corners)
    _add(parent, tool.commit(), materials["fire"], "PaintedFlame").position = at

# Shade rising out of a jump gap, so it never passes for more walkway.
static func pit(parent: Node3D, z0: float, z1: float, top: float) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := [[-0.3,0.0],[0.35,0.34],[1.0,0.68],[2.0,0.92],[DEPTH,0.96]]
    # It goes on behind the worn end stones, but not above the ground there.
    var columns := [z0-WORN, z0, z1, z1+WORN]
    for r in range(rows.size()-1):
        for c: int in [1, 0, 2]:
            for pick in [[c,r],[c+1,r],[c+1,r+1],[c,r],[c+1,r+1],[c,r+1]]:
                var row: Array = rows[pick[1]]
                var down: float = maxf(row[0], 0.0) if pick[0] in [0, 3] else row[0]
                tool.set_color(Color(0.05, 0.07, 0.13, row[1]))
                tool.add_vertex(Vector3(4.5, top-down, columns[pick[0]]))
    _add(parent, tool.commit(), dusk(), "PaintedPit")

# Plain shade; its colour and strength come from the corners.
static func dusk() -> StandardMaterial3D:
    if not materials.has("dusk"):
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.vertex_color_use_as_albedo = true
        mat.vertex_color_is_srgb = true
        materials["dusk"] = mat
    return materials["dusk"]

static func _first_joint(length: int) -> int:
    for start: int in JOINTS:
        if (start+length) % int(SPAN) in JOINTS:
            return start
    return 0

# Corners: [place, spot of the picture, brightness, how opaque (optional)].
static func _quad(tool: SurfaceTool, corners: Array) -> void:
    for index in [0,1,2,0,2,3]:
        var light: float = corners[index][2]
        tool.set_color(Color(light, light, light, corners[index][3] if corners[index].size() > 3 else 1.0))
        tool.set_uv(corners[index][1])
        tool.add_vertex(corners[index][0])

# A flat painted cut-out; `at` is the middle of its lower edge.
static func card(parent: Node3D, id: String, at: Vector3, height: float, flip := false) -> MeshInstance3D:
    var mat := material(id)
    var size := mat.albedo_texture.get_size()
    var half := height*size.x/size.y*0.5
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var left := 1.0 if flip else 0.0
    _quad(tool, [[Vector3(0,height,-half),Vector2(left,0),1.0], [Vector3(0,height,half),Vector2(1.0-left,0),1.0],
        [Vector3(0,0,half),Vector2(1.0-left,1),1.0], [Vector3(0,0,-half),Vector2(left,1),1.0]])
    var mesh := _add(parent, tool.commit(), mat, "Painted_"+id)
    mesh.position = at
    return mesh

static func _add(parent: Node3D, mesh: Mesh, mat: Material, node_name: String) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.material_override = mat
    node.layers = LAYER
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node, true)
    return node
