extends Node3D

var side_view := false
var target: CharacterBody3D
const LOOK_AHEAD := 3.0
var look_ahead := LOOK_AHEAD
const SIDE_HEIGHT := 12.0
const SIDE_FLOOR_CENTER := 3.0
# Stage one is a level side view with the floor resting at 79%.
const COURSE_FLOOR_CENTER := 2.55
const COURSE_TILT := 0.0
# The 3D camera trails the hero on soft springs instead of being bolted to
# him: it turns into his direction, falls back and widens with speed, and
# lets a jump rise through the picture.
const TRAIL := Vector3(-0.6, 2.45, -5.55)
const TURN := 0.34
var _turned := 0.0
var _pace := Vector3.ZERO
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
    target = get_parent() as CharacterBody3D
    top_level = true
    # Moved every drawn frame, so the engine must not smooth it a second time.
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    global_rotation = Vector3.ZERO
    global_position = target.global_position
    _place_camera()

func toggle_view() -> void:
    set_view(not side_view)

func set_view(enabled: bool) -> void:
    side_view = enabled
    target.get_parent().call("set_side_view", enabled)
    look_ahead = LOOK_AHEAD
    global_position = _focus()
    _turned = 0.0
    _pace = Vector3.ZERO
    _place_camera()

func _process(delta: float) -> void:
    if side_view and absf(target.velocity.z) > 0.2:
        look_ahead = lerpf(look_ahead, signf(target.velocity.z) * LOOK_AHEAD, 1.0 - exp(-1.5 * delta))
    var focus := _focus()
    if not side_view:
        _follow(focus, delta)
        return
    global_position = global_position.lerp(focus, 1.0 - exp(-8.0 * delta))
    global_position.z = focus.z # Locked to the hero: any lag here smears the picture.
    camera.look_at(global_position)

func _follow(hero: Vector3, delta: float) -> void:
    if hero.distance_squared_to(global_position) > 64.0:
        global_position = hero # Back at a checkpoint: cut, do not fly there.
        _pace = Vector3.ZERO
    var going := Vector3(target.velocity.x, 0, target.velocity.z)
    _pace = _pace.lerp(going, 1.0 - exp(-3.2 * delta))
    var grounded := target.is_on_floor()
    var level := 1.0 - exp(-(9.0 if grounded or hero.y < global_position.y else 2.6) * delta)
    var flat := 1.0 - exp(-9.0 * delta)
    global_position = Vector3(lerpf(global_position.x, hero.x, flat), lerpf(global_position.y, hero.y, level), lerpf(global_position.z, hero.z, flat))
    # Sideways runs swing the view into the direction of travel.
    _turned = lerpf(_turned, clampf(_pace.x * 0.12, -TURN, TURN), 1.0 - exp(-4.0 * delta))
    _aim()

func _aim() -> void:
    var rush := clampf(_pace.length() / 4.5, 0.0, 1.3)
    var turn := Basis(Vector3.UP, _turned)
    camera.position = turn * (TRAIL + Vector3(0, 0.12, -0.75) * rush)
    camera.fov = 60.0 + 5.0 * rush
    camera.look_at(global_position + Vector3(0, 0.65, 0) + turn * Vector3(0, 0, 1.1) * rush + Vector3(_pace.x * 0.16, 0, 0))

func _focus() -> Vector3:
    # Where the hero is drawn this frame, not where the last physics step left it.
    var hero := target.get_global_transform_interpolated().origin
    if side_view:
        # Keep ordinary jumps inside a stable frame; follow only tall platforms.
        var ground: float = target.get_parent().side_ground_height(hero.z)
        var floor_center: float = COURSE_FLOOR_CENTER if target.get_parent().on_side_course() else SIDE_FLOOR_CENTER
        return Vector3(0, ground + floor_center + maxf(0.0, hero.y - ground - 4.8), hero.z + look_ahead)
    return hero

func _place_camera() -> void:
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL if side_view else Camera3D.PROJECTION_PERSPECTIVE
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.size = 8.8 if side_view and target.get_parent().on_side_course() else SIDE_HEIGHT
    camera.cull_mask = 5 if side_view else 3
    var rise := 30.0*tan(COURSE_TILT) if target.get_parent().on_side_course() else 0.0
    camera.position = Vector3(-30, rise, 0) if side_view else TRAIL
    camera.fov = 58.0 if side_view else 60.0
    camera.look_at(global_position if side_view else global_position + Vector3(0, 0.65, 0))

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C:
        toggle_view()
