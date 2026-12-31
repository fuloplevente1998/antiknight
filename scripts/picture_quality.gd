extends Node
# Keeps the picture near 60 frames a second: a phone that cannot follow gets
# fewer lines and effects, one step at a time, in each view on its own.
# The touch UI always keeps the native size.
const PATH := "user://picture.cfg" # Apart from the player's progress.
const LINES := 1080.0 # The most real lines of the 3D picture.
const GOAL := 60.0
const ENOUGH := 0.92 # Share of the goal that counts as smooth.
const WINDOW := 1.5 # Seconds of one measurement.
const SETTLE := 3.0 # A fresh stage or view still loads and compiles.
const HITCH := 0.05 # A single frame this long is loading or compiling,
const HITCHES := 4 # and up to so many in one measurement are left out of it.
const GAIN := 3.0 # Fewer frames gained over the whole way: the picture is not at fault.
# Share of the lines, smoothed edges, glow, soft shadows.
const STEPS := {
    false: [[1.0,true,true,true], [0.88,true,true,true], [0.78,true,true,true], [0.78,true,false,true], [0.68,true,false,true], [0.58,true,false,false]],
    true: [[1.0,false,false,true], [0.86,false,false,true], [0.74,false,false,false], [0.62,false,false,false]],
}
static var steps := {} # View (true: from the side) -> step; outlives the stage.
static var _soft := true # As the project starts: soft_shadow_filter_quality.mobile.
var side := false
var watching := OS.get_name() == "Android"
var _frames := 0
var _time := -SETTLE
var _slow := 0
var _hitches := 0
var _first := 0.0 # Frames a second before the first step down.
var _given_up := {}

func _ready() -> void:
    name = "PictureQuality"
    if watching:
        Engine.max_fps = limit(rate())
    if steps.is_empty():
        steps = {false: 0, true: 0}
        if watching:
            _restore()
    get_viewport().size_changed.connect(apply)
    apply()

static func rate() -> float:
    var hertz := DisplayServer.screen_get_refresh_rate()
    return roundf(hertz) if hertz > 20.0 else GOAL

# A screen of 120 Hz would otherwise spend the phone's strength on frames that
# cannot be held, and heat it up. Only one of 90 Hz and the like runs freely:
# 60 frames do not divide evenly there. A phone may report a lowered rate.
static func limit(hertz: float) -> int:
    return int(GOAL) if hertz <= GOAL or roundi(hertz) % 60 == 0 else 0

func show_side(enabled: bool) -> void:
    side = enabled
    _start_over()
    apply()

func apply() -> void:
    var step: Array = STEPS[side][steps[side]]
    var window := get_window().size
    var sharpest := clampf(LINES / maxf(1.0, minf(window.x, window.y)), 0.5, 1.0)
    var view := get_viewport()
    view.scaling_3d_scale = sharpest * float(step[0])
    view.msaa_3d = Viewport.MSAA_2X if step[1] else Viewport.MSAA_DISABLED
    var stage := get_parent()
    var world: WorldEnvironment = stage.get_node("WorldEnvironment")
    if world.environment:
        world.environment.glow_enabled = step[2]
    # The waving grass is the first of the scenery that a slow phone can miss.
    var meadow: Node3D = stage.find_child("SceneMeadow", true, false)
    if meadow:
        meadow.visible = step[2]
    var sun: DirectionalLight3D = stage.get_node("Sun")
    sun.directional_shadow_blend_splits = false
    # Near and far share the 40 m of shadow; the flat side view needs one part.
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if side else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_split_1 = 0.3
    # Even the same value again makes the engine build every drawing program
    # anew, a stall of its own on a phone: only a real change may ask for it.
    if _soft != step[3]:
        _soft = step[3]
        RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if _soft else RenderingServer.SHADOW_QUALITY_HARD)

func _start_over() -> void:
    _frames = 0
    _time = -SETTLE
    _slow = 0
    _hitches = 0
    _first = 0.0

func _process(delta: float) -> void:
    if not watching:
        return
    # A hitch or a return from the background says nothing about the drawing.
    if delta > 0.4:
        _start_over()
        return
    _time += delta
    if _time < 0.0:
        return
    if delta > HITCH and _hitches < HITCHES:
        _hitches += 1
        _time = maxf(0.0, _time - delta)
        return
    _frames += 1
    if _time >= WINDOW:
        judge(_frames / _time)
        _frames = 0
        _hitches = 0
        _time = 0.0

# Takes one measurement, in frames a second.
func judge(speed: float) -> void:
    # Not the screen's present rate: a phone lowers that to 30 Hz when the
    # game is slow, and 30 frames would then pass for smooth.
    var goal := GOAL
    var last: int = STEPS[side].size() - 1
    if speed >= goal * ENOUGH or _given_up.get(side, false):
        _slow = 0
        return
    _slow += 1
    if _slow < 2:
        return
    _slow = 0
    if _first == 0.0:
        _first = speed
    if steps[side] < last:
        steps[side] = mini(last, steps[side] + (2 if speed < goal * 0.7 else 1))
    elif speed < _first + GAIN:
        # Nothing was won on the way down: give the sharp picture back.
        steps[side] = 0
        _given_up[side] = true
    else:
        return
    apply()
    _store()

func _restore() -> void:
    var file := ConfigFile.new()
    if file.load(PATH) != OK:
        return
    # One step better than last time: the phone may only have been hot.
    for view: bool in steps:
        steps[view] = clampi(int(file.get_value("smooth", "side" if view else "behind", 0)) - 1, 0, STEPS[view].size() - 1)

func _store() -> void:
    var file := ConfigFile.new()
    for view: bool in steps:
        file.set_value("smooth", "side" if view else "behind", steps[view])
    file.save(PATH)
