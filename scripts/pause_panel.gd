class_name PausePanel
extends Control

# The in-game pause: go on, begin again, pick another stage or leave. It lies
# over the picture of the stage, which stands still behind it.

signal resume_pressed
signal restart_pressed
signal stages_pressed
signal home_pressed

const BUTTON := Vector2(330, 62)
const GAP := 14.0
const Progress = preload("res://scripts/progress.gd")
const Missions = preload("res://scripts/missions.gd")
const TASKS := Vector2(420, 300)
const TASK := 70.0

var _shade: ColorRect
var _plate: Panel
var _title: Label
var _buttons: Array[Button] = []
var _tasks: Panel # The stage's missions, beside the buttons or under them.

func setup() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _shade = ColorRect.new()
    _shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _shade.color = Color(0.03, 0.02, 0.04, 0.6)
    _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_shade)
    _plate = Panel.new()
    _plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _plate.add_theme_stylebox_override("panel", UiFrame.make(Color(0.17, 0.14, 0.16, 0.96), Color(0.08, 0.07, 0.09, 0.97), Color("#c9a45a"), 20))
    add_child(_plate)
    _title = Label.new()
    _title.text = tr("SZÜNET")
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    UiKit.style_label(_title, 34, UiKit.GOLD, UiKit.TITLE)
    add_child(_title)
    _add("Resume", tr("FOLYTATÁS"), true, resume_pressed)
    _add("Again", tr("ÚJRAINDÍTÁS"), false, restart_pressed)
    _add("Stages", tr("PÁLYÁK"), false, stages_pressed)
    _add("Home", tr("FŐMENÜ"), false, home_pressed)
    resized.connect(_arrange)
    _arrange()

# Called once by the game; the daily course has no missions.
func show_missions(number: int) -> void:
    var done := Progress.missions(number)
    _tasks = Panel.new()
    _tasks.name = "Missions"
    _tasks.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _tasks.add_theme_stylebox_override("panel", _plate.get_theme_stylebox("panel"))
    _tasks.size = TASKS
    add_child(_tasks)
    var head := Label.new()
    head.text = tr("KÜLDETÉSEK")
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    UiKit.style_label(head, 24, UiKit.GOLD, UiKit.TITLE)
    head.position = Vector2(0, 20)
    head.size = Vector2(TASKS.x, 36)
    _tasks.add_child(head)
    for index in range(3):
        var met := done & (1 << index) != 0
        var tick := Missions.Tick.new(met, 30.0)
        tick.name = "Tick%d" % index
        tick.position = Vector2(24, 68 + index * TASK + (TASK - 30.0) * 0.5)
        _tasks.add_child(tick)
        var task := Label.new()
        task.name = "Task%d" % index
        task.text = Missions.text(number, index)
        UiKit.style_label(task, 19, Color("#a9e08a") if met else UiKit.CREAM, UiKit.TEXT)
        task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        task.clip_text = true
        task.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        task.position = Vector2(68, 68 + index * TASK)
        task.size = Vector2(TASKS.x - 88, TASK)
        _tasks.add_child(task)
    _arrange()

func _add(node_name: String, caption: String, primary: bool, pressed: Signal) -> void:
    var button := Button.new()
    button.name = node_name
    button.text = caption
    UiKit.style_button(button, 24, primary)
    button.pressed.connect(func(): pressed.emit())
    add_child(button)
    _buttons.append(button)

func _arrange() -> void:
    var middle := UiKit.safe_rect(get_viewport()).get_center()
    var tall := 86.0 + _buttons.size() * (BUTTON.y + GAP) + 18.0
    _plate.size = Vector2(BUTTON.x + 72.0, tall)
    _plate.position = middle - _plate.size * 0.5
    if _tasks:
        if UiKit.is_upright(UiKit.safe_rect(get_viewport()).size):
            _plate.position.y -= (TASKS.y + GAP) * 0.5
            _tasks.position = Vector2(middle.x - TASKS.x * 0.5, _plate.position.y + tall + GAP)
        else:
            _plate.position.x -= (TASKS.x + GAP) * 0.5
            _tasks.position = Vector2(_plate.position.x + _plate.size.x + GAP, middle.y - TASKS.y * 0.5)
        middle.x = _plate.position.x + _plate.size.x * 0.5
    _title.position = _plate.position + Vector2(0, 22)
    _title.size = Vector2(_plate.size.x, 48)
    for i in range(_buttons.size()):
        _buttons[i].size = BUTTON
        _buttons[i].position = Vector2(middle.x - BUTTON.x * 0.5, _plate.position.y + 86.0 + i * (BUTTON.y + GAP))
