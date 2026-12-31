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
# Measured from the approved picture: it stands low behind his right shoulder
# and looks across the way, which keeps him left of the middle and lets the
# route run off to the right.
const TRAIL := Vector3(-1.72, 1.3, -4.35)
const LEAD := Vector3(-0.7, 0.72, -0.1)
const VIEW := 48.0
const PEEK := 1.1 # How much higher it looks from in front of a gap,
const PEEK_FROM := 13.0 # rising from this far away
const PEEK_FULL := 7.0 # to here.
const BESIDE := 2.7 # Never further out than this: there the scenery begins.
const CLEAR := 1.3 # Height over the ground it stands on, behind a way down.
# A phone held upright sees far less of the way: stand closer behind him, look
# wider and keep the hero above the buttons.
const TALL_TRAIL := Vector3(-1.35, 2.15, -5.1)
const TALL_LEAD := Vector3(0.1, -0.35, 1.6)
const TALL_VIEW := 70.0
const TALL_WIDTH := 9.4 # Metres of the side view between the screen edges.
const TALL_FLOOR := 0.18 # Its floor under the middle, as a share of the height.
const TURN := 0.34
var _turned := 0.0
var _pace := Vector3.ZERO
var _lift := 0.0
# Side view: the picture slides to the level the hero is on, but never so far
# that the main way leaves it. A small rest tells he is off the way.
const OFF_SHARE := 0.2
const OFF_MOST := 0.7
const KEEP := 0.7 # Metres of the main way, or over it, that stay in the picture.
var _shift := 0.0 # Side view: how far the picture has moved to another level.
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
    target = get_parent() as CharacterBody3D
    top_level = true
    # Moved every drawn frame, so the engine must not smooth it a second time.
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    global_rotation = Vector3.ZERO
    global_position = target.global_position
    _place_camera()
    get_viewport().size_changed.connect(_place_camera)

# How much of the upright framing applies: 0 lying down, 1 on a tall phone.
func upright() -> float:
    var area := get_viewport().get_visible_rect().size
    return clampf((1.25 - area.x / maxf(1.0, area.y)) / 0.65, 0.0, 1.0)

func side_size() -> float:
    var area := get_viewport().get_visible_rect().size
    var course: bool = target.get_parent().on_side_course()
    return maxf(8.8 if course else SIDE_HEIGHT, TALL_WIDTH * area.y / maxf(1.0, area.x))

func _floor_center() -> float:
    var lying: float = COURSE_FLOOR_CENTER if target.get_parent().on_side_course() else SIDE_FLOOR_CENTER
    return lerpf(lying, side_size() * TALL_FLOOR, upright())

# How much lower under the middle an upright phone shows the walkway: what
# stands in front of it must sink as much, or it hides the wall.
func side_sink() -> float:
    return maxf(0.0, _floor_center() - COURSE_FLOOR_CENTER)

func toggle_view() -> void:
    if target.get_parent().get("room_floor") > -INF:
        return # The secret chamber exists in the side view only.
    set_view(not side_view)
    preload("res://scripts/progress.gd").set_side_view(side_view)

func set_view(enabled: bool) -> void:
    side_view = enabled
    target.get_parent().call("set_side_view", enabled)
    look_ahead = LOOK_AHEAD
    _shift = _shift_need()
    global_position = _focus()
    _turned = 0.0
    _pace = Vector3.ZERO
    _lift = _need() + _peek()
    _place_camera()

func _process(delta: float) -> void:
    if side_view and absf(target.velocity.z) > 0.2:
        look_ahead = lerpf(look_ahead, signf(target.velocity.z) * LOOK_AHEAD * (1.0 - 0.55 * upright()), 1.0 - exp(-1.5 * delta))
    _shift = lerpf(_shift, _shift_need(), 1.0 - exp(-4.0 * delta))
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
    _lift = lerpf(_lift, _need() + _peek(), 1.0 - exp(-(6.0 if _need() > _lift else 2.5) * delta))
    _aim()

# How far the ground behind the hero would swallow the camera.
func _need() -> float:
    var back := lerpf(TRAIL.z, TALL_TRAIL.z, upright())
    var ground := -INF
    for step: float in [0.55, 1.0, 1.2]:
        ground = maxf(ground, target.get_parent().side_ground_height(global_position.z + back * step))
    return clampf(ground + CLEAR - global_position.y - lerpf(TRAIL.y, TALL_TRAIL.y, upright()), 0.0, 6.0)

# In front of a gap the camera rises, so that the hole shows and not only its rim.
func _peek() -> float:
    if target.get_parent().room_floor > -INF: # Under a ceiling there are no gaps.
        return 0.0
    var most := 0.0
    var z := global_position.z
    for gap: Vector2 in target.get_parent().get_meta("side_course_gaps", []):
        if gap.y > z and gap.x - z < PEEK_FROM:
            most = maxf(most, smoothstep(PEEK_FROM, PEEK_FULL, gap.x - z))
    return most * PEEK

func _aim() -> void:
    var rush := clampf(_pace.length() / 4.5, 0.0, 1.3)
    var turn := Basis(Vector3.UP, _turned)
    var tall := upright()
    camera.position = turn * (TRAIL.lerp(TALL_TRAIL, tall) + Vector3(-0.1, 0.12, -0.9) * rush)
    # Along the kerb it swings behind the hero instead of into the bushes.
    var out := maxf(0.0, -global_position.x - camera.position.x - BESIDE)
    camera.position += Vector3(out, _lift, -out * 0.35)
    camera.fov = lerpf(VIEW, TALL_VIEW, tall) + 6.0 * rush
    camera.look_at(global_position + LEAD.lerp(TALL_LEAD, tall) + Vector3(_pace.x * 0.3, _lift * 0.45, 0))

func _focus() -> Vector3:
    # Where the hero is drawn this frame, not where the last physics step left it.
    var hero := target.get_global_transform_interpolated().origin
    if side_view:
        # Keep ordinary jumps inside a stable frame; follow only tall platforms.
        var ground: float = target.get_parent().side_ground_height(hero.z)
        return Vector3(0, ground + _floor_center() + maxf(_shift, hero.y - ground - 4.8), hero.z + look_ahead)
    return hero

# From the main way to the level he last stood on, above or below it.
func _shift_need() -> float:
    var way: Node3D = target.get_parent().get("upper_way")
    if way == null or way.standing_top == -INF:
        return 0.0
    var ground: float = target.get_parent().side_ground_height(target.global_position.z)
    var level: float = way.standing_top - ground
    var half := side_size() * 0.5
    return clampf(level - clampf(level * OFF_SHARE, -OFF_MOST, OFF_MOST), -(half + _floor_center() - KEEP), half - _floor_center() - KEEP)

func _place_camera() -> void:
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL if side_view else Camera3D.PROJECTION_PERSPECTIVE
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.size = side_size()
    camera.cull_mask = 5 if side_view else 3
    var rise := 30.0*tan(COURSE_TILT) if target.get_parent().on_side_course() else 0.0
    if not side_view:
        _aim()
        return
    camera.position = Vector3(-30, rise, 0)
    camera.look_at(global_position)

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C:
        toggle_view()
