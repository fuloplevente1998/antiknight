extends RefCounted
# Painted side-view skin of stage one. The 2D course shows no modelled scenery:
# walkway, obstacles and greenery are cut from the same painting as the
# parallax backdrop (tools/build_side_paint.py), unshaded and side view only.
const ART := "res://assets/backgrounds/side_stage01/%s.webp"
const LAYER := 4 # Render layer 3: side camera only.
const FACE_X := -2.72
const SPAN := 16.0 # Metres covered by one repeat of the stone textures.
const CAP_HEIGHT := 0.72
const CAP_RISE := 0.05 # The rounded cap edge starts a little inside the image.
const WALL_REPEAT := 4.6875
const DEPTH := 7.0
# Cap joints within one repeat; a run always starts and ends on one.
const JOINTS := [0, 2, 4, 6, 8, 9, 10, 12, 13, 14]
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

# One straight or sloped run of walkway from z0 to z1 (parent space).
static func run(parent: Node3D, z0: float, z1: float, y0: float, y1: float, open_start: bool, open_end: bool, x := FACE_X, depth := DEPTH) -> void:
    var columns: Array[float] = [z0, z1]
    if open_start:
        columns.append(z0+0.35)
    if open_end:
        columns.append(z1-0.35)
    columns.sort()
    var wall := SurfaceTool.new()
    wall.begin(Mesh.PRIMITIVE_TRIANGLES)
    var caps := SurfaceTool.new()
    caps.begin(Mesh.PRIMITIVE_TRIANGLES)
    var first := _first_joint(roundi(z1-z0))
    # [distance below the top, brightness]: contact shadow, sunlit face, dusk.
    var rows := [[0.3,0.5],[CAP_HEIGHT-0.04,0.5],[CAP_HEIGHT+0.16,0.84],[CAP_HEIGHT+0.5,0.93],[2.6,0.72],[DEPTH,0.4]]
    for i in range(columns.size()-1):
        var ends := [columns[i], columns[i+1]]
        var tops: Array[float] = []
        var shades: Array[float] = []
        for z: float in ends:
            tops.append(lerpf(y0, y1, (z-z0)/(z1-z0)))
            shades.append(0.62 if (open_start and z == z0) or (open_end and z == z1) else 1.0)
        for r in range(rows.size()-1):
            if rows[r][0] >= depth:
                break
            var corners := []
            for pick in [[0,r],[1,r],[1,r+1],[0,r+1]]:
                var y: float = tops[pick[0]]-minf(rows[pick[1]][0], depth)
                var z: float = ends[pick[0]]
                var world := parent.position+Vector3(0, y, z)
                corners.append([Vector3(x, y, z), Vector2(world.z/SPAN, (0.7-world.y)/WALL_REPEAT), rows[pick[1]][1]*shades[pick[0]]])
            _quad(wall, corners)
        var cap := []
        for pick in [[0,0],[1,0],[1,1],[0,1]]:
            var z: float = ends[pick[0]]
            var at := Vector3(x-0.02, tops[pick[0]]+CAP_RISE-pick[1]*CAP_HEIGHT, z)
            cap.append([at, Vector2((first+z-z0)/SPAN, pick[1]), lerpf(shades[pick[0]], 1.0, 0.5)])
        _quad(caps, cap)
    _add(parent, wall.commit(), material("wall", true), "PaintedWall")
    _add(parent, caps.commit(), material("caps", true), "PaintedCaps")

# Shade rising out of a jump gap, so it never passes for more walkway.
static func pit(parent: Node3D, z0: float, z1: float, top: float) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := [[0.2,0.0],[1.2,0.55],[2.6,0.9],[DEPTH,0.95]]
    for r in range(rows.size()-1):
        for pick in [[z0,r],[z1,r],[z1,r+1],[z0,r],[z1,r+1],[z0,r+1]]:
            var row: Array = rows[pick[1]]
            tool.set_color(Color(0.05, 0.07, 0.13, row[1]))
            tool.add_vertex(Vector3(4.5, top-row[0], pick[0]))
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    _add(parent, tool.commit(), mat, "PaintedPit")

static func _first_joint(length: int) -> int:
    for start: int in JOINTS:
        if (start+length) % int(SPAN) in JOINTS:
            return start
    return 0

static func _quad(tool: SurfaceTool, corners: Array) -> void:
    for index in [0,1,2,0,2,3]:
        tool.set_color(Color(corners[index][2], corners[index][2], corners[index][2]))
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
