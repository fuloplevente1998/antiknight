extends Node3D
# The moving parts of one stage, and what concerns the whole of it: the dark
# of stage seven, the mist of stage nine, and a short hint at the first of
# each kind.
const Gimmick = preload("res://scripts/gimmick.gd")
const Art = preload("res://scripts/gimmick_art.gd")
const Figure = preload("res://scripts/figure.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
const VEIL = preload("res://assets/materials/gimmick_veil.gdshader")
const MOST := 8
const DARK := 7
const MIST := 9
const SIGHT := 0.6 # How far guards see in the mist ...
const HIDDEN := 0.15 # ... and when the hero is in a bush.
const REVEAL := 1.5 # A blow gives the hero away.
const TORCH_TIME := 12.0
const HINT_AT := 9.0

var game: Node3D
var number := 0
var torch := 0.0
var _seen := {}
var _lights: Array[Vector3] = []
var _veil: ShaderMaterial
var _sheet: ColorRect
var _bushes := false # Only then can he hide from the guards.
var _exposed := 0.0
var _reach := 3.4
var _time := 0.0

# There is no wall beside the road: a beam for the torch to hang on.
static func _post(foot: Vector3) -> MeshInstance3D:
    var post := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.07
    mesh.bottom_radius = 0.1
    mesh.height = 2.3
    mesh.radial_segments = 8
    mesh.rings = 0
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.2, 0.13, 0.09)
    wood.roughness = 0.9
    mesh.material = wood
    post.mesh = mesh
    post.layers = 2 # The view from behind.
    post.position = foot+Vector3(0, mesh.height*0.5, 0)
    return post

static func build(host: Node3D, course: Dictionary) -> Node3D:
    var root: Node3D = new()
    root.name = "Gimmicks"
    root.game = host
    root.number = course["stage"]
    Art.use(root.number)
    host.add_child(root)
    for item: Dictionary in course.get("gimmicks", []):
        var part := Gimmick.new()
        part.setup(host, item, not course["water"].is_empty())
        root.add_child(part)
        root._bushes = root._bushes or part.kind == "bush"
    if root.number in [DARK, MIST]:
        root._dress(course)
        root._make_veil()
    host.player.attack_performed.connect(root._on_attack)
    return root

func _ready() -> void:
    process_physics_priority = -5

# Torches on the wall, or lamps in the mist, all along the road.
func _dress(course: Dictionary) -> void:
    var scene3d: Node = game.get_node("SideScene3D")
    var z := 8.0
    var step := 15.0 if number == DARK else 19.0
    while z < course["end"]:
        if not course["gaps"].any(func(gap: Vector2) -> bool: return z > gap.x-1.0 and z < gap.y+1.0):
            var y: float = game.side_ground_height(z)
            var land: float = scene3d.land_at(z)
            if number == DARK:
                Art.side(self, "torch_wall", Vector3(2.0,y+1.7,z), 1.2)
                Paint.fire(self, Vector3(1.95,y+2.75,z+0.08), 0.9, fposmod(z,1.0))
                for x: float in [-3.1, 3.1]:
                    var torch := Figure.make("thing_torch_wall")
                    torch.position = Vector3(x,land+0.7,z)
                    torch.rotation.y = -signf(x)*PI*0.5 # Out of the wall, over the road.
                    torch.scale = Vector3.ONE*1.6
                    add_child(torch)
                    add_child(_post(Vector3(x+signf(x)*0.07,land,z)))
                    Scene3D.face(Paint.fire(self, Vector3(x-signf(x)*0.37,land+1.5,z-0.05), 0.9, fposmod(z+x,1.0)))
                _lights.append(Vector3(0,y+2.7,z))
            else:
                Art.side(self, "lamp", Vector3(2.0,y-0.05,z), 3.0)
                Art.scene(self, "lamp", Vector3(3.4,land-0.05,z), 3.0, 0.0, true)
                _lights.append(Vector3(0,y+2.0,z))
        z += step

func _make_veil() -> void:
    var layer := CanvasLayer.new()
    layer.name = "Veil"
    layer.layer = 0 # Below the panels and buttons.
    add_child(layer)
    _veil = ShaderMaterial.new()
    _veil.shader = VEIL
    if number == MIST:
        _veil.set_shader_parameter("veil", Color(0.62,0.68,0.72,0.5))
        _veil.set_shader_parameter("warmth", Color(1.0,0.8,0.5,0.1))
    _sheet = ColorRect.new()
    _sheet.material = _veil
    _sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
    layer.add_child(_sheet)

func carry_torch() -> void:
    torch = TORCH_TIME

func _on_attack() -> void:
    _exposed = REVEAL

func _physics_process(delta: float) -> void:
    torch = maxf(0.0, torch-delta)
    _exposed = maxf(0.0, _exposed-delta)
    var at: Vector3 = game.player.global_position
    var hidden := false
    for part in get_children():
        if not part is Gimmick:
            continue
        if not _seen.has(part.kind) and absf(part.global_position.z-at.z) < HINT_AT+(part.item["z1"]-part.item["z0"])*0.5:
            _seen[part.kind] = true
            game._pulse_status(tr(Gimmick.HINTS[part.kind]), 1.8)
        hidden = hidden or (part.kind == "bush" and part.inside)
    if _bushes or number == MIST:
        for foe in get_tree().get_nodes_in_group("enemies"):
            if "sight" in foe and foe.archetype != "captain":
                foe.sight = HIDDEN if hidden and _exposed <= 0.0 else (SIGHT if number == MIST else 1.0)

func _process(delta: float) -> void:
    if _veil == null:
        return
    _time += delta
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return
    var wide := 6.4 if torch > 0.0 else (3.6 if number == DARK else 5.0)
    if torch > 0.0 and torch < 3.0:
        wide = 6.4 if fposmod(torch,0.5) > 0.2 else 5.0 # It is about to go out.
    if game.room_floor > -INF:
        wide = 30.0 # Torches light the whole secret chamber.
    _reach = lerpf(_reach, wide, 1.0-exp(-delta*5.0))
    var spots := PackedVector4Array()
    var hero: Vector3 = game.player.global_position
    var ratio := get_viewport().get_visible_rect().size
    var pixels := Vector2(get_viewport().size)/ratio if ratio.x > 0.0 else Vector2.ONE
    _light(spots, camera, hero+Vector3(0,0.3,0), _reach, 1.0, pixels)
    var near := _lights.filter(func(at: Vector3) -> bool: return absf(at.z-hero.z) < 34.0)
    near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return absf(a.z-hero.z) < absf(b.z-hero.z))
    for at: Vector3 in near:
        _light(spots, camera, at, (3.0 if number == DARK else 2.6)*(1.0+0.03*sin(_time*9.0+at.z)), 0.85, pixels)
    for part in get_children():
        if part is Gimmick and part.kind == "torch" and not part.taken and absf(part.position.z-hero.z) < 30.0:
            _light(spots, camera, part.position+Vector3(0,1.1,0), 1.9, 0.9, pixels)
    # From behind the hero the lights stand in a line in the middle of the picture:
    # a full veil would only black out the sides of the way.
    var flat := camera.projection == Camera3D.PROJECTION_ORTHOGONAL
    _veil.set_shader_parameter("strength", 1.0 if flat else (0.66 if number == DARK else 0.4))
    _veil.set_shader_parameter("count", spots.size())
    while spots.size() < MOST:
        spots.append(Vector4.ZERO)
    _veil.set_shader_parameter("lights", spots)

func _light(spots: PackedVector4Array, camera: Camera3D, at: Vector3, reach: float, power: float, pixels: Vector2) -> void:
    if spots.size() >= MOST or camera.is_position_behind(at):
        return
    if camera.projection == Camera3D.PROJECTION_PERSPECTIVE: # None that the camera is just passing.
        power *= smoothstep(3.0, 7.0, camera.global_position.distance_to(at))
    var centre := camera.unproject_position(at)
    var edge := camera.unproject_position(at+camera.global_basis.y*reach)
    spots.append(Vector4(centre.x*pixels.x, centre.y*pixels.y, centre.distance_to(edge)*pixels.y, power))
