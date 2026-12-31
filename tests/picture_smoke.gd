extends SceneTree
# The picture gives way on a slow phone, step by step, and only there.
const Quality = preload("res://scripts/picture_quality.gd")
const FrameMeter = preload("res://scripts/frame_meter.gd")
var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _check(right: bool, text: String) -> void:
    if not right:
        failed = true
        push_error(text)

func _measure(quality: Quality, speed: float, times: int) -> void:
    for i in range(times):
        quality.judge(speed)

func _run() -> void:
    DirAccess.remove_absolute(Quality.PATH)
    var stage: Node3D = load("res://scenes/stage2.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    var quality: Quality = stage.picture
    var env: Environment = stage.get_node("WorldEnvironment").environment
    _check(stage.get_node_or_null("FrameMeter") == null and not FrameMeter.wanted(), "The meter belongs to the test app only")
    _check(not quality.watching and Quality.steps == {false: 0, true: 0}, "Only phones step down")
    stage.set_side_view(false)
    _check(root.scaling_3d_scale == 1.0 and root.msaa_3d == Viewport.MSAA_2X and env.glow_enabled, "The 3D view starts sharp")
    var meadow: Node3D = stage.find_child("SceneMeadow", true, false)
    _check(meadow != null and meadow.visible, "The meadow belongs to the sharp picture")
    _measure(quality, 60.0, 5)
    quality.judge(40.0)
    _measure(quality, 59.0, 3)
    quality.judge(40.0)
    _check(Quality.steps[false] == 0, "A single slow moment must not cost quality")
    quality.judge(50.0)
    _check(Quality.steps[false] == 1 and root.scaling_3d_scale < 1.0, "50 frames a second must take one step")
    _measure(quality, 38.0, 2)
    _check(Quality.steps[false] == 3 and not env.glow_enabled, "38 frames a second must take two steps")
    _check(not meadow.visible, "The meadow must go on a slow phone")
    _measure(quality, 60.0, 20)
    _check(Quality.steps[false] == 3, "The reached step stays while it is smooth")
    stage.set_side_view(true)
    _check(Quality.steps[true] == 0 and root.scaling_3d_scale == 1.0 and root.msaa_3d == Viewport.MSAA_DISABLED, "The views step on their own")
    _measure(quality, 30.0, 4)
    _check(Quality.steps[true] == 3, "The side view steps down too")
    _measure(quality, 30.0, 2)
    _check(Quality.steps[true] == 0 and root.scaling_3d_scale == 1.0, "Where fewer lines win nothing, the picture must be sharp again")
    _measure(quality, 30.0, 6)
    _check(Quality.steps[true] == 0, "Giving up must last")
    _check(Quality.limit(30.0) == 60 and Quality.limit(60.0) == 60 and Quality.limit(120.0) == 60 and Quality.limit(90.0) == 0, "A lowered screen must not lower the frames")
    # In its automatic modes the pacer locks a phone that misses 60 to 30.
    _check(ProjectSettings.get_setting("display/window/frame_pacing/android/swappy_mode") == 0, "The frame pacer must not halve the frames")
    Quality.steps = {false: 0, true: 0}
    quality._restore()
    _check(Quality.steps == {false: 2, true: 0}, "A new start tries one step better: %s" % Quality.steps)
    # A few long stalls among smooth frames say nothing about the drawing.
    Quality.steps = {false: 0, true: 0}
    quality._start_over()
    quality.watching = true
    for i in range(Quality.HITCHES * 60):
        quality._process(0.2 if i % 60 == 30 else 1.0 / 60.0)
    _check(Quality.steps[true] == 0, "Stalls must not cost quality")
    quality._start_over()
    quality._given_up.clear()
    for i in range(600):
        quality._process(0.06)
        if Quality.steps[true] > 0: break
    _check(Quality.steps[true] > 0, "A phone that is slow all the time must still step down")
    quality.watching = false
    var meter := FrameMeter.new()
    meter.quality = quality
    stage.add_child(meter)
    meter._process(0.6)
    _check(meter._label.text.contains("FPS") and meter._label.text.contains("GPU"), "Meter text is missing")
    DirAccess.remove_absolute(Quality.PATH)
    stage.queue_free()
    await process_frame
    print("PICTURE_SMOKE_%s" % ("FAILED" if failed else "OK"))
    quit(1 if failed else 0)
