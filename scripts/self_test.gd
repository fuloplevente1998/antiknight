extends CanvasLayer
# The game plays itself, in the test app only (see FrameMeter.wanted): a short
# run on the hardest and the simplest stage in both views, measuring each frame. The summary says how
# smooth it was and where it stalled. It outlives the stages it plays, and the
# player's own save stays untouched (Progress.visit).

const FrameMeter = preload("res://scripts/frame_meter.gd")
const Daily = preload("res://scripts/daily.gd")
const Quality = preload("res://scripts/picture_quality.gd")
const Progress = preload("res://scripts/progress.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const SideWorldStage = preload("res://scripts/side_world_stage.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const TITLE := "res://scenes/title.tscn"
const REPORT := "user://selftest.txt"
# Most and fewest draw calls and triangles on average, shadows included.
const PLAYED := [10, 1]
const SEED := 72 # The same courses every time, so that two runs compare.
const SETTLE := 1.5 # Seconds after a load (or a pause) that do not count.
const STALL := 28.0 # Milliseconds: a frame this long is seen as a jerk.
const DRAWS := Performance.PIPELINE_COMPILATIONS_DRAW

var legs := [] # [stage, seen from the side]
var leg_time := 15.0
var captain_time := 6.0 # And then this long before the captain of the stage.
var _met := false
var results := [] # One dictionary for each finished leg.
var report := ""
var _at := -1
var _stage: Node3D
var _clock := 0.0
var _last := 0
var _skip := SETTLE
var _frames := PackedFloat32Array()
var _stalls := []
var _gpu := 0.0
var _cpu := 0.0
var _draws := 0
var _around := 0 # Times the player had to be helped over something.
var _furthest := -INF
var _stuck := 0.0
var _fight := 0.0
var _button := Button.new()

static func start(tree: SceneTree) -> CanvasLayer:
    var test: CanvasLayer = load("res://scripts/self_test.gd").new()
    for number: int in PLAYED:
        test.legs.append([number, true])
        test.legs.append([number, false])
    tree.root.add_child(test)
    return test

func _ready() -> void:
    name = "SelfTest"
    layer = 95
    process_mode = Node.PROCESS_MODE_ALWAYS
    process_physics_priority = -10 # Its keys are down before the player looks.
    UiKit.style_button(_button, 16, false, 10)
    _button.focus_mode = Control.FOCUS_NONE
    _button.pressed.connect(finish)
    _button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 64)
    _button.grow_horizontal = Control.GROW_DIRECTION_BOTH
    _button.grow_vertical = Control.GROW_DIRECTION_BEGIN
    add_child(_button)
    _next.call_deferred()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
        _skip = SETTLE

func _next() -> void:
    _stage = null
    _at += 1
    if _at >= legs.size():
        finish()
        return
    var number: int = legs[_at][0]
    var side: bool = legs[_at][1]
    _button.text = "ÖNTESZT %d/%d · %d. pálya %s · LEÁLLÍTÁS" % [_at + 1, legs.size(), number, "2D" if side else "3D"]
    Daily.stop()
    Progress.visit = {"difficulty": 1, "side_view": side, "unlocked_stage": Progress.STAGES, "open_level": 2, "reach": [Progress.STAGES, Progress.STAGES, Progress.STAGES]}
    SideStageOne.course_seed = SEED
    SideWorldStage.course_seed = SEED
    SideWorldStage.course = {"stage": number}
    StageGenerator.keep_course(true)
    _clock = 0.0
    _last = 0
    _skip = SETTLE
    _frames.clear()
    _stalls.clear()
    _gpu = 0.0
    _cpu = 0.0
    _around = 0
    _furthest = -INF
    _stuck = 0.0
    _fight = 0.0
    _met = false
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number)

func _process(delta: float) -> void:
    if report != "" or _at < 0:
        return
    var now := Time.get_ticks_usec()
    var frame := (now - _last) / 1000.0
    var first := _last == 0
    _last = now
    if _stage == null:
        var scene := get_tree().current_scene
        if scene is Node3D and scene.is_node_ready() and scene.get("player") != null:
            _stage = scene
        return
    if get_tree().paused: # The app was in the background.
        _stage._close_stage_panel()
        get_tree().paused = false
        _skip = SETTLE
    if _skip > 0.0 or first:
        _skip -= minf(delta, 0.1)
        _draws = int(Performance.get_monitor(DRAWS))
        return
    _clock += delta
    var view := get_viewport()
    var rid := view.get_viewport_rid()
    _frames.append(frame)
    _gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
    _cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
    if frame > STALL:
        _stalls.append(Vector2(_stage.player.position.z, frame))
    if not _met and _clock >= leg_time and captain_time > 0.0:
        _met = true
        _meet()
    elif _clock >= leg_time+captain_time or _stage.ended:
        _close_leg()
        _next()

func _close_leg() -> void:
    if _frames.is_empty():
        return
    var sorted := _frames.duplicate()
    sorted.sort()
    var total := 0.0
    for frame in _frames:
        total += frame
    var side: bool = legs[_at][1]
    results.append({"stage": legs[_at][0], "side": side, "fps": 1000.0 * _frames.size() / total,
        "p95": sorted[int((sorted.size() - 1) * 0.95)], "worst": sorted[-1], "stalls": _stalls.duplicate(),
        "draws": int(Performance.get_monitor(DRAWS)) - _draws, "gpu": _gpu / _frames.size(), "cpu": _cpu / _frames.size(),
        "step": Quality.steps.get(side, 0), "around": _around, "reached": _furthest, "beaten": _stage.enemies_defeated})

# Ends the round, also half way: what is measured by then is still told.
func finish() -> void:
    if report != "":
        return
    if _stage != null and _at < legs.size():
        _close_leg()
    _stage = null
    Progress.visit = {}
    SideWorldStage.course = {}
    StageGenerator.keep_course(false)
    report = _write()
    var file := FileAccess.open(REPORT, FileAccess.WRITE)
    if file:
        file.store_string(report)
    get_tree().paused = false
    get_tree().change_scene_to_file(TITLE)
    _show()

func _write() -> String:
    var window := get_window().size
    var lines := ["AntiKnight %s önteszt · %s · %s · %d×%d · %d Hz" % [ProjectSettings.get_setting("application/config/version"),
        OS.get_model_name(), RenderingServer.get_video_adapter_name(), window.x, window.y, roundi(Quality.rate())]]
    var frames := 0.0
    var stalls := 0
    var worst := {}
    for leg: Dictionary in results:
        frames += leg["fps"]
        stalls += leg["stalls"].size()
        if worst.is_empty() or leg["worst"] > worst["worst"]:
            worst = leg
    if results.is_empty():
        lines.append("Nem készült mérés.")
        return "\n".join(lines)
    lines.append("Átlag %.0f FPS · %d akadás · leglassabb kocka %d ms (%d. pálya %s)" % [frames / results.size(), stalls,
        roundi(worst["worst"]), worst["stage"], "2D" if worst["side"] else "3D"])
    lines.append("")
    for leg: Dictionary in results:
        var line := "%d. %s: %.0f FPS · 95%% %.0f ms · max %.0f · GPU %.1f CPU %.1f · fok. %d · %.0f m" % [leg["stage"], "2D" if leg["side"] else "3D",
            leg["fps"], leg["p95"], leg["worst"], leg["gpu"], leg["cpu"], leg["step"], leg["reached"]]
        if leg["draws"] > 0:
            line += " · új rajz %d" % leg["draws"]
        if leg["around"] > 0:
            line += " · segítve %d" % leg["around"]
        if not leg["stalls"].is_empty():
            var places := []
            for stall: Vector2 in leg["stalls"].slice(0, 6):
                places.append("%.0f m: %.0f ms" % [stall.x, stall.y])
            line += "\n    AKADÁS %d× (%s%s)" % [leg["stalls"].size(), ", ".join(places), ", …" if leg["stalls"].size() > 6 else ""]
        lines.append(line)
    return "\n".join(lines)

func _show() -> void:
    _button.queue_free()
    var back := ColorRect.new()
    back.name = "Report"
    back.color = Color(0.03, 0.06, 0.12, 0.96)
    back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(back)
    var safe := UiKit.safe_rect(get_viewport())
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side: Array in [["left", safe.position.x], ["top", safe.position.y], ["right", get_viewport().get_visible_rect().size.x - safe.end.x], ["bottom", get_viewport().get_visible_rect().size.y - safe.end.y]]:
        margin.add_theme_constant_override("margin_" + side[0], int(side[1]) + 20)
    back.add_child(margin)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 14)
    margin.add_child(column)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    var words := Label.new()
    words.text = report
    words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.mouse_filter = Control.MOUSE_FILTER_PASS
    UiKit.style_label(words, 18, UiKit.CREAM, UiKit.TEXT)
    scroll.add_child(words)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 20)
    column.add_child(row)
    var copy := Button.new()
    copy.name = "Copy"
    copy.text = "MÁSOLÁS"
    copy.pressed.connect(func() -> void:
        DisplayServer.clipboard_set(report)
        copy.text = "KIMÁSOLVA")
    var close := Button.new()
    close.name = "Close"
    close.text = "BEZÁRÁS"
    close.pressed.connect(queue_free)
    for button: Button in [copy, close]:
        UiKit.style_button(button, 20)
        button.custom_minimum_size = Vector2(220, 60)
        row.add_child(button)

# The bot: onward along the middle, over holes and steps, a halt for each foe.
func _physics_process(delta: float) -> void:
    if _stage == null or _stage.ended or get_tree().paused:
        return
    var player: CharacterBody3D = _stage.player
    player.hp = player.max_hp
    var place := player.position
    var aim := 0.0
    var foe := _foe_ahead(place)
    var halt := foe != null and _fight < 6.0
    if foe == null:
        _fight = 0.0
    elif halt:
        _fight += delta
        aim = foe.global_position.x
        player.touch_attack = true
    var gap := Vector2.INF
    for hole: Vector2 in _stage.get_meta("side_course_gaps", []):
        if place.z > hole.x - 0.6 and place.z < hole.y + 0.3:
            gap = hole
    if player.is_on_floor() and (gap != Vector2.INF or player.is_on_wall()):
        player.touch_jump = true
        halt = false
    if _met:
        _stuck = 0.0
    elif place.z > _furthest + 0.05:
        _furthest = place.z
        _stuck = 0.0
    elif not halt:
        _stuck += delta
    if gap != Vector2.INF and place.y - 0.9 < _stage.side_ground_height(gap.x - 0.5) - 1.5:
        _carry(gap.y + 1.0)
    elif _stuck > (6.0 if _gate_ahead(place) else 2.5): # A gate opens in time.
        _carry(place.z + 3.0)
    var onward := 0.0 if halt else 1.0
    if _stage.side_view:
        player.set_touch_axis(Vector2(onward, 0.0))
    else:
        player.set_touch_axis(Vector2(clampf((place.x - aim) * 0.5, -1.0, 1.0), onward))

func _foe_ahead(place: Vector3) -> Node3D:
    for foe: Node3D in get_tree().get_nodes_in_group("enemies"):
        var way := foe.global_position - place
        if way.z > -0.8 and way.z < 2.4 and absf(way.y) < 1.5:
            return foe
    return null

func _gate_ahead(place: Vector3) -> bool:
    for part: Node3D in get_tree().get_nodes_in_group("gimmicks"):
        if part.kind == "gate" and absf(part.global_position.z - place.z) < 2.5:
            return true
    return false

func _meet() -> void:
    for captain: Node3D in get_tree().get_nodes_in_group("captains"):
        _carry(captain.global_position.z - 6.0)
        _around -= 1
        _fight = 0.0
        return

func _carry(z: float) -> void:
    var player: CharacterBody3D = _stage.player
    for hole: Vector2 in _stage.get_meta("side_course_gaps", []):
        if z > hole.x - 0.5 and z < hole.y + 0.5:
            z = hole.y + 1.0
    player.position = Vector3(0.0, _stage.side_ground_height(z) + 1.4, z)
    player.velocity = Vector3.ZERO
    player.reset_physics_interpolation()
    _around += 1
    _stuck = 0.0
