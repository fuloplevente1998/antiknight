extends RefCounted
# Lays the modelled stage-1 terrace kit over the simple collision bodies.
# Module origin sits at the bottom, the walkway is HEIGHT above it.
const WorldScenery = preload("res://scripts/world_scenery.gd")
const HEIGHT := 3.12
const VIEW_REACH := 13.0
const VIEW_DEPTH := 2.3

static func build(game: Node3D, terrain: Array, height_at: Callable) -> void:
    var root := Node3D.new()
    root.name = "SideTerrace"
    game.add_child(root)
    for i in range(terrain.size()):
        var part: Array = terrain[i]
        if is_equal_approx(part[2], part[3]):
            var before: Array = terrain[i-1] if i > 0 else []
            var after: Array = terrain[i+1] if i+1 < terrain.size() else []
            var open_start: bool = not before.is_empty() and before[1] == part[0] and before[3] >= part[2]-0.01
            var open_end: bool = not after.is_empty() and after[0] == part[1] and after[2] >= part[2]-0.01
            _flat(root, part, open_start, open_end, height_at)
        else:
            var rising: bool = part[3] > part[2]
            for k in range(roundi((part[1]-part[0])/4.0)):
                var a: float = part[0]+k*4.0
                var low: float = minf(height_at.call(a), height_at.call(a+4.0))
                _module(root, "ramp", a+2.0, low, PI*0.5 if rising else -PI*0.5, height_at)

static func _flat(root: Node3D, part: Array, open_start: bool, open_end: bool, height_at: Callable) -> void:
    var z: float = part[0]
    var stop: float = part[1]
    var y: float = part[2]
    if not open_start:
        _module(root, "end", z+0.5, y, -PI*0.5, height_at)
        z += 1.0
    if not open_end:
        stop -= 1.0
        _module(root, "end", stop+0.5, y, PI*0.5, height_at)
    var fills := roundi(stop-z) % 4
    # One-metre fills sit between the long modules so the joints never line up.
    while stop-z > 0.01:
        if stop-z >= 3.99:
            _module(root, "straight", z+2.0, y, PI*0.5, height_at)
            z += 4.0
        if fills > 0:
            _module(root, "fill", z+0.5, y, PI*0.5, height_at)
            fills -= 1
            z += 1.0

static func _module(root: Node3D, kind: String, z: float, top: float, yaw: float, height_at: Callable) -> void:
    var id := "stage1_terrace_"+kind
    _place(root, id, Vector3(0, top-HEIGHT, z), yaw, 1)
    var lowest := top
    for step in range(-6, 7):
        lowest = minf(lowest, height_at.call(z+step*VIEW_REACH/6.0))
    # High ground gets a second course where a lower camera would see under it.
    if top-HEIGHT > lowest-VIEW_DEPTH:
        _place(root, "stage1_terrace_straight" if kind == "ramp" else id, Vector3(0, top-HEIGHT*2.0+0.04, z), yaw, 4)

static func block(parent: Node3D, top: float) -> void:
    # Lower rows disappear into the walkway, so any height uses the same model.
    var y := top-1.2
    while true:
        _place(parent, "stage1_jump_block", Vector3(0, y, 0), PI*0.5, 1)
        if y <= 0.0:
            return
        y -= 1.16

static func _place(parent: Node3D, id: String, at: Vector3, yaw: float, layer: int) -> void:
    var model := WorldScenery.place(parent, id, at, Vector3.ONE, yaw)
    if model == null:
        return
    WorldScenery.set_render_layer(model, layer)
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        mesh.visibility_range_end = 70.0
