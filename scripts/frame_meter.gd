extends CanvasLayer
# Speed of the picture, in the test app only (feature "tester" of its export
# preset): send these numbers along with "it stutters here".
const Quality = preload("res://scripts/picture_quality.gd")
var quality: Quality
var _label := Label.new()
var _frames := 0
var _time := 0.0
var _worst := 0.0

static func wanted() -> bool:
    return OS.has_feature("tester")

func _ready() -> void:
    name = "FrameMeter"
    layer = 90
    _label.add_theme_font_size_override("font_size", 17)
    _label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.7))
    _label.add_theme_color_override("font_outline_color", Color.BLACK)
    _label.add_theme_constant_override("outline_size", 6)
    _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 6)
    _label.grow_horizontal = Control.GROW_DIRECTION_BOTH
    _label.grow_vertical = Control.GROW_DIRECTION_BEGIN
    add_child(_label)
    RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(delta: float) -> void:
    _frames += 1
    _time += delta
    _worst = maxf(_worst, delta)
    if _time < 0.5:
        return
    var view := get_viewport()
    var rid := view.get_viewport_rid()
    var window := get_window().size
    _label.text = "%d FPS · leglassabb %d ms · %s · %d Hz\nGPU %.1f · CPU %.1f ms · kép %d sor · fokozat %d/%d" % [
        roundi(_frames / _time), roundi(_worst * 1000.0), "2D" if quality.side else "3D", roundi(Quality.rate()),
        RenderingServer.viewport_get_measured_render_time_gpu(rid),
        RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
        roundi(minf(window.x, window.y) * view.scaling_3d_scale), Quality.steps[quality.side], Quality.STEPS[quality.side].size() - 1]
    _frames = 0
    _time = 0.0
    _worst = 0.0
