extends Node3D
# The hours of the day in the side view, on the open stages only: the sun goes
# from left to right over the sky, the shadows at the edge of the walkway lean
# away from it, and the painted land takes on a little of its colour. Heroes,
# foes, fire and water keep their colours, so they stay easy to read.
const Self = preload("res://scripts/side_daylight.gd")
const Daylight = preload("res://scripts/side_world_light.gd")
const Pit = preload("res://scripts/side_paint.gd")
const World = preload("res://scripts/side_world_paint.gd")
const SUN := preload("res://assets/materials/side_sun.gdshader")
const SHADOW := preload("res://assets/materials/side_shadow.gdshader")
const SUN_SIZE := 5.2 # Halo included, metres.
const SUN_AT := 45.0 # Between the sky and the skyline of stages 2-15.
const SUN_AT_ONE := 13.9 # Stage 1 has a single panorama.
const TRAVEL := 0.36 # Of the screen's width, to each side.
const LOW := 0.27 # Of the screen's height over its middle, at both ends.
const HIGH := 0.39 # The same at noon.
const LEAN := 1.2 # Metres sideways per metre of height, morning and evening.
const DEPTH := 0.5 # How far a shadow hangs down the front of the walkway.
const BAND_X := Pit.FACE_X-0.055 # Over the wall and its corners, behind blocks.
const TALLEST := 2.4 # Trees and towers count no higher.
const ENDS := 0.12 # The walkway's corners are round at a gap.
const STRETCH := 40.0
const MOVERS := 6
const MORNING := Vector3(1.03, 0.97, 0.9)
const EVENING := Vector3(1.03, 0.89, 0.77)
const SUN_MORNING := Color(1.0, 0.9, 0.62)
const SUN_NOON := Color(1.0, 0.96, 0.82)
const SUN_EVENING := Color(1.0, 0.7, 0.4)

var _game: Node3D
var _terrain: Array
var _sun: MeshInstance3D
var _rays: ShaderMaterial
var _still: ShaderMaterial
var _moving: ShaderMaterial
var _shown := -1.0 # The hour the colours were last set for.
var _known := 0 # Materials that had the light then.

static func build(game: Node3D, course: Dictionary) -> void:
    if not Daylight.sunny(game.stage_number):
        return
    var light := Self.new()
    light.name = "SideDaylight"
    light._game = game
    light._terrain = course["terrain"]
    game.add_child(light)
    light._setup()

func _setup() -> void:
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Follows the camera every frame.
    _rays = ShaderMaterial.new()
    _rays.shader = SUN
    var quad := QuadMesh.new()
    quad.size = Vector2(SUN_SIZE, SUN_SIZE)
    _sun = Pit._add(self, quad, _rays, "SideSun")
    _sun.rotation.y = -PI*0.5
    _still = _shadow(false)
    _moving = _shadow(true)
    var last: float = _terrain[_terrain.size()-1][1]
    var casters := _casters()
    var from: float = _terrain[0][0]
    while from < last:
        _band(from, minf(from+STRETCH, last))
        _throw(casters.filter(func(item: Array) -> bool: return item[0] >= from and item[0] < from+STRETCH))
        from += STRETCH

func _shadow(moving: bool) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = SHADOW
    mat.set_shader_parameter("moving", moving)
    mat.render_priority = 1 # After the walkway, whose pictures are blended too.
    return mat

# Everything painted that stands on the walkway: place, half width, height.
func _casters() -> Array:
    var found: Array = []
    for node: MeshInstance3D in _game.find_children("Painted*", "MeshInstance3D", true, false):
        if node.name == "PaintedSlab":
            var block: Node3D = node.get_parent()
            found.append([block.global_position.z, 0.92, clampf(node.get_aabb().size.y, 0.6, TALLEST)])
            continue
        if node.layers != Pit.LAYER or not String(node.name).begins_with("Painted_"):
            continue
        var at := node.global_position
        var size := node.get_aabb().size
        if at.x < 0.0 or at.x > 4.0 or size.y < 0.5 or absf(at.y-_game.side_ground_height(at.z)) > 0.15:
            continue
        found.append([at.z, clampf(size.z*0.32, 0.12, 0.85), minf(size.y*0.9, TALLEST)])
    return found

# The parts of the walkway between two places: start, end and their heights.
func _ground(from: float, to: float) -> Array:
    var parts: Array = []
    for i in range(_terrain.size()):
        var part: Array = _terrain[i]
        var start: float = part[0]
        var stop: float = part[1]
        var a := maxf(from, start+(0.0 if i > 0 and is_equal_approx(_terrain[i-1][1], start) else ENDS))
        var b := minf(to, stop-(0.0 if i < _terrain.size()-1 and is_equal_approx(_terrain[i+1][0], stop) else ENDS))
        if b > a:
            parts.append([a, b, lerpf(part[2], part[3], (a-start)/(stop-start)), lerpf(part[2], part[3], (b-start)/(stop-start))])
    return parts

func _strip(tool: SurfaceTool, from: float, to: float, zero: float, who: Vector2) -> bool:
    var parts := _ground(from, to)
    for part: Array in parts:
        for pick: Array in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
            var z: float = part[pick[0]]
            var top: float = part[2+pick[0]]
            tool.set_uv(Vector2(z-zero, pick[1]))
            tool.set_uv2(who)
            tool.add_vertex(Vector3(BAND_X, top+0.02-DEPTH*pick[1], z))
    return not parts.is_empty()

# One mesh for all that stands still on this stretch.
func _throw(casters: Array) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var any := false
    for item: Array in casters:
        var z: float = item[0]
        var reach: float = item[1]+0.25+LEAN*item[2]
        any = _strip(tool, z-reach, z+reach, z, Vector2(item[1], item[2])) or any
    if any:
        Pit._add(self, tool.commit(), _still, "SideShadows")

# Carries the shadows of the hero and the foes.
func _band(from: float, to: float) -> void:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    if _strip(tool, from, to, 0.0, Vector2.ZERO):
        Pit._add(self, tool.commit(), _moving, "SideShadowBand")

func _process(_delta: float) -> void:
    visible = _game.side_view
    if not visible:
        if _shown >= 0.0:
            _shown = -1.0
            _dye(Vector3.ONE) # Some pictures also hang in the 3D view.
        return
    var hour := Daylight.hour
    var pictures := Pit.materials.size()+World.materials.size()
    if absf(hour-_shown) > 0.004 or pictures != _known:
        _shown = hour
        _known = pictures
        _dye(tint(hour))
        _rays.set_shader_parameter("colour", SUN_NOON.lerp(SUN_MORNING if hour < 0.5 else SUN_EVENING, absf(hour*2.0-1.0)))
        for mat: ShaderMaterial in [_still, _moving]:
            mat.set_shader_parameter("lean", lerpf(LEAN, -LEAN, hour))
    var rig: Node3D = _game.player.get_node_or_null("CameraPivot")
    if rig == null:
        return
    var eye: Vector3 = rig.get_node("Camera3D").global_position
    _place_sun(rig, eye, hour)
    _follow(eye.z)

func _place_sun(rig: Node3D, eye: Vector3, hour: float) -> void:
    var area := get_viewport().get_visible_rect().size
    var tall: float = rig.side_size()
    var wide := tall*area.x/maxf(1.0, area.y)
    _sun.global_position = Vector3(SUN_AT_ONE if _game.stage_number == 1 else SUN_AT,
        eye.y+tall*lerpf(LOW, HIGH, sin(PI*hour)), eye.z+wide*TRAVEL*(hour*2.0-1.0))

func _follow(middle: float) -> void:
    var list: Array[Vector4] = [_mover(_game.player)]
    for foe: Node3D in get_tree().get_nodes_in_group("enemies"):
        if list.size() < MOVERS and absf(foe.global_position.z-middle) < 13.0 and not foe.get("dead"):
            list.append(_mover(foe))
    while list.size() < MOVERS:
        list.append(Vector4.ZERO)
    _moving.set_shader_parameter("movers", list)

# Fades while its owner is in the air or on an upper way.
func _mover(who: Node3D) -> Vector4:
    var at := who.global_position
    var over: float = at.y-_game.side_ground_height(at.z)-1.15
    return Vector4(at.z, 0.34, 1.7, 1.0-clampf(over/1.6, 0.0, 1.0))

static func tint(hour: float) -> Vector3:
    return Vector3.ONE.lerp(MORNING if hour < 0.5 else EVENING, smoothstep(0.1, 1.0, absf(hour*2.0-1.0)))

# Colours the painted land. Every material remembers the colour it was made with.
func _dye(by: Vector3) -> void:
    var all: Array = Pit.materials.values()+World.materials.values()
    var panel := _game.get_node_or_null("SideBackdrop/BackdropPanel") as MeshInstance3D
    if panel != null:
        all.append(panel.material_override)
    var air := _game.get_node_or_null("SideWorldBackdrop/SideAir/Painted_air") as MeshInstance3D
    if air != null:
        all.append(air.material_override)
    var earth := _game.find_child("UprightEarth", true, false) as MeshInstance3D
    if earth != null:
        all.append(earth.material_override)
    for mat: Material in all:
        if mat is ShaderMaterial:
            mat.set_shader_parameter("daylight", by) # Fire and water have none.
            continue
        if not mat.has_meta("base"):
            mat.set_meta("base", mat.albedo_color)
        var base: Color = mat.get_meta("base")
        mat.albedo_color = Color(base.r*by.x, base.g*by.y, base.b*by.z, base.a)

func _exit_tree() -> void:
    _dye(Vector3.ONE) # The common pictures live on into the next stage.
