extends Node3D
# Side-view backdrop of stages 2-10. Every stage travels through three or four
# painted places; the pictures of a place stand side by side as islands on two
# moving layers, in front of a common sky and skyline. Side camera only.
const CameraRig = preload("res://scripts/camera_rig.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Backdrop = preload("res://scripts/side_world_backdrop.gd")
const Pit = preload("res://scripts/side_paint.gd")
const Upright = preload("res://scripts/side_upright.gd")
const VIEW := 8.8
const MARGIN := 17.0 # Half of a very wide phone screen, and some.
const CAMERA_START := -40.0
const LOWEST := -1.85 # Lower screen edge over level ground.
# Per layer: share of the camera's travel, distance behind the lane, how much
# of a climb it follows, picture width in metres, overlap of neighbours.
const SKY := {"factor":0.0, "x":46.0, "drop":0.0}
const FAR := {"factor":0.07, "x":34.0, "drop":0.03, "width":22.0}
const MID := {"factor":0.19, "x":24.0, "drop":0.08, "width":16.0, "step":0.66}
const NEAR := {"factor":0.43, "x":15.0, "drop":0.16, "width":14.0, "step":0.78}
# The painted ground at the bottom edge of the screen, well below the walkway.
const FRONT := {"factor":1.12, "x":-14.0, "drop":0.0}
const FRONT_SIZE := Vector2(7.6, 1.48)
const FRONT_TOP := 0.75 # Over the lower screen edge.
const SCENE_EVERY := 4 # So often the middle layer opens on the stage's panorama.
const AIR := {"factor":0.0, "x":12.0, "drop":0.0}
const SKY_WIDTH := 23.0
const SKY_TRIM := 0.03 # The painting's right edge fades to paper.
# Cooler and dimmer than the route in front, so the walkway reads first.
const TINTS := {"far":Color(0.97,0.98,1.0), "mid":Color(0.90,0.93,0.98), "near":Color(0.66,0.72,0.82)}
var _rig: Node3D
var _layers := []
var _earth: MeshInstance3D

static func build(game: Node3D, number: int, seed_value: int, end: float) -> Node3D:
    var backdrop := Backdrop.new()
    backdrop.name = "SideWorldBackdrop"
    game.add_child(backdrop)
    backdrop._setup(number, seed_value, end)
    return backdrop

func _setup(number: int, seed_value: int, end: float) -> void:
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Follows the camera every frame.
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value*13+number
    var travel := end+15.0
    _sky()
    _skyline(travel)
    for layer: Array in [["mid", MID], ["near", NEAR]]:
        _islands(layer[0], layer[1], travel, rng)
    _air()
    _foreground(travel)
    _process(0.0)

func _group(id: String, layer: Dictionary) -> Node3D:
    var group := Node3D.new()
    group.name = "Side"+id.capitalize()
    group.position.x = layer["x"]
    add_child(group)
    _layers.append([group, layer])
    return group

func _panel(group: Node3D, id: String, rect: Rect2, uv: Rect2, x: float, tint: Color) -> void:
    var mat := Paint.material(id)
    mat.albedo_color = Worlds.lift(Paint.stage, id)
    if id == "sky":
        mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for pick in [[0,1],[1,1],[1,0],[0,1],[1,0],[0,0]]:
        tool.set_color(tint)
        tool.set_uv(uv.position+uv.size*Vector2(pick[0], 1-pick[1]))
        tool.add_vertex(Vector3(x, rect.position.y+rect.size.y*pick[1], rect.position.x+rect.size.x*pick[0]))
    Pit._add(group, tool.commit(), mat, "Painted_"+id)

# One sky picture, wider than any phone screen: it never moves, so no seam shows.
func _sky() -> void:
    var group := _group("sky", SKY)
    var size := Paint.texture("sky").get_size()
    var height := VIEW*1.1
    var part := height/(SKY_WIDTH*size.y/size.x)
    _panel(group, "sky", Rect2(-SKY_WIDTH*0.5, LOWEST-0.3, SKY_WIDTH, height), Rect2(SKY_TRIM, 0.08, 1.0-SKY_TRIM*2.0, part), 0.0, Color.WHITE)

# Thin air between the backdrop and the route, in the skyline's own colour:
# it keeps the dark hero readable in front of the dark near layer.
func _air() -> void:
    var group := _group("air", AIR)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    var shade: Array = Paint.world["air"]
    var colour := Color(shade[0], shade[1], shade[2]).lightened(0.12)
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rows := [[LOWEST-1.0, 0.34], [1.6, 0.3], [4.2, 0.08], [6.0, 0.0]]
    for r in range(rows.size()-1):
        for pick in [[-1,r],[1,r],[1,r+1],[-1,r],[1,r+1],[-1,r+1]]:
            tool.set_color(Color(colour, rows[pick[1]][1]))
            tool.add_vertex(Vector3(0, rows[pick[1]][0], pick[0]*SKY_WIDTH*0.5))
    Pit._add(group, tool.commit(), mat, "Painted_air")

func _skyline(travel: float) -> void:
    var group := _group("far", FAR)
    var size := Paint.texture("far").get_size()
    var height: float = FAR["width"]*size.y/size.x
    var z: float = CAMERA_START*FAR["factor"]-MARGIN
    var turned := false
    while z < travel*FAR["factor"]+MARGIN:
        _panel(group, "far", Rect2(z, LOWEST-0.2, FAR["width"], height), Rect2(1, 0, -1, 1) if turned else Rect2(0, 0, 1, 1), 0.0, TINTS["far"])
        z += FAR["width"]
        turned = not turned

func _islands(id: String, layer: Dictionary, travel: float, rng: RandomNumberGenerator) -> void:
    var group := _group(id, layer)
    var places: int = Paint.world["places"]
    var from: float = CAMERA_START*layer["factor"]-MARGIN
    var to: float = travel*layer["factor"]+MARGIN
    var z := from
    var count := 0
    var turned := rng.randf() < 0.5
    while z < to:
        var place := clampi(int((z+layer["width"]*0.5-from)/(to-from)*places), 0, places-1)
        var picture := "%s_%s" % [id, "abcd"[place]]
        if id == "mid" and count % SCENE_EVERY == 2:
            picture = "scene"
        var size := Paint.texture(picture).get_size()
        var width: float = layer["width"]*rng.randf_range(0.94, 1.08)*Worlds.grow(Paint.stage, picture)
        var height := width*size.y/size.x
        var sink: float = Worlds.sink(Paint.stage, picture)*height
        _panel(group, picture, Rect2(z, LOWEST-0.1-sink, width, height), Rect2(1, 0, -1, 1) if turned else Rect2(0, 0, 1, 1), 0.05*(count % 3), TINTS[id])
        z += width*layer["step"]
        count += 1
        turned = not turned

func _foreground(travel: float) -> void:
    var group := _group("front", FRONT)
    var from: float = CAMERA_START*FRONT["factor"]-MARGIN
    var width: float = travel*FRONT["factor"]+MARGIN-from
    Paint.material("border", true)
    _earth = Upright.earth(self, preload("res://assets/backgrounds/side_common/ground_earth.webp"), FRONT["x"]-0.5, Paint.stage)
    _panel(group, "border", Rect2(from, LOWEST+FRONT_TOP-FRONT_SIZE.y, width, FRONT_SIZE.y), Rect2(0, 0.01, width/FRONT_SIZE.x, 0.98), 0.0, Color.WHITE)

func _process(_delta: float) -> void:
    if _rig == null or not is_instance_valid(_rig):
        _rig = get_parent().get_node_or_null("Player/CameraPivot") as Node3D
        if _rig == null:
            return
    var camera := _rig.get_node_or_null("Camera3D") as Camera3D
    var at := camera.global_position if camera != null else _rig.global_position
    var climb := at.y-(LOWEST+VIEW*0.5)
    for entry: Array in _layers:
        var layer: Dictionary = entry[1]
        entry[0].position.z = at.z*(1.0-layer["factor"])
        entry[0].position.y = climb-layer["drop"]*maxf(0.0, climb)
        if layer == SKY:
            var tall := Upright.growth(_rig)
            entry[0].scale = Vector3(1, tall, tall)
            entry[0].position.y += (1.0-tall)*(LOWEST-0.3)
        elif layer == FRONT:
            entry[0].position.y -= _rig.side_sink()
    Upright.follow(_earth, _rig, climb-_rig.side_sink()+LOWEST+FRONT_TOP-FRONT_SIZE.y, at.z)
