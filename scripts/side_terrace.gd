extends RefCounted
# Lays the stage-1 walkway over the simple collision bodies: the modelled
# terrace kit for the 3D view, its painted face for the 2D side view.
# Module origin sits at the bottom, the walkway is HEIGHT above it.
const WorldScenery = preload("res://scripts/world_scenery.gd")
const Paint = preload("res://scripts/side_paint.gd")
const HEIGHT := 3.12
const APRON := 16.0 # Painted walkway past both ends, out to the screen edge.
const MODEL_LAYER := 2 # Third-person camera only.

static func build(game: Node3D, terrain: Array, height_at: Callable) -> void:
    var root := Node3D.new()
    root.name = "SideTerrace"
    game.add_child(root)
    var first: Array = terrain[0]
    var last: Array = terrain[-1]
    Paint.run(root, first[0]-APRON, first[0], first[2], first[2], false, false)
    Paint.run(root, last[1], last[1]+APRON, last[3], last[3], false, false)
    for i in range(terrain.size()):
        var part: Array = terrain[i]
        Paint.run(root, part[0], part[1], part[2], part[3], i > 0 and terrain[i-1][1] < part[0], i+1 < terrain.size() and terrain[i+1][0] > part[1])
        if i > 0 and terrain[i-1][1] < part[0]:
            Paint.pit(root, terrain[i-1][1], part[0], minf(terrain[i-1][3], part[2]))
        if is_equal_approx(part[2], part[3]):
            var before: Array = terrain[i-1] if i > 0 else []
            var after: Array = terrain[i+1] if i+1 < terrain.size() else []
            var open_start: bool = not before.is_empty() and before[1] == part[0] and before[3] >= part[2]-0.01
            var open_end: bool = not after.is_empty() and after[0] == part[1] and after[2] >= part[2]-0.01
            _flat(root, part, open_start, open_end)
        else:
            var rising: bool = part[3] > part[2]
            for k in range(roundi((part[1]-part[0])/4.0)):
                var a: float = part[0]+k*4.0
                var low: float = minf(height_at.call(a), height_at.call(a+4.0))
                _module(root, "ramp", a+2.0, low, PI*0.5 if rising else -PI*0.5)

static func _flat(root: Node3D, part: Array, open_start: bool, open_end: bool) -> void:
    var z: float = part[0]
    var stop: float = part[1]
    var y: float = part[2]
    if not open_start:
        _module(root, "end", z+0.5, y, -PI*0.5)
        z += 1.0
    if not open_end:
        stop -= 1.0
        _module(root, "end", stop+0.5, y, PI*0.5)
    var fills := roundi(stop-z) % 4
    # One-metre fills sit between the long modules so the joints never line up.
    while stop-z > 0.01:
        if stop-z >= 3.99:
            _module(root, "straight", z+2.0, y, PI*0.5)
            z += 4.0
        if fills > 0:
            _module(root, "fill", z+0.5, y, PI*0.5)
            fills -= 1
            z += 1.0

static func _module(root: Node3D, kind: String, z: float, top: float, yaw: float) -> void:
    var id := "stage1_terrace_"+kind
    _place(root, id, Vector3(0, top-HEIGHT, z), yaw)

static func block(parent: Node3D, top: float) -> void:
    Paint.run(parent, -1.0, 1.0, top, top, true, true, Paint.FACE_X-0.1, top)
    # Lower rows disappear into the walkway, so any height uses the same model.
    var y := top-1.2
    while true:
        _place(parent, "stage1_jump_block", Vector3(0, y, 0), PI*0.5)
        if y <= 0.0:
            return
        y -= 1.16

static func _place(parent: Node3D, id: String, at: Vector3, yaw: float) -> void:
    var model := WorldScenery.place(parent, id, at, Vector3.ONE, yaw)
    if model == null:
        return
    WorldScenery.set_render_layer(model, MODEL_LAYER)
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        mesh.visibility_range_end = 70.0
