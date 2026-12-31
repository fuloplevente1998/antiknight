extends Panel
# The captain's name and strength, at the top of the screen once he has seen
# the hero. With two of them the bar shows both together.
const UiKit = preload("res://scripts/ui_kit.gd")
const UiFrame = preload("res://scripts/ui_frame.gd")
const TALL := 58.0

var bar: ProgressBar
var label: Label
var marks: Control
var _captains := []
var _shown := 0.0

static func add(game: Node3D) -> Control:
    var found := game.get_tree().get_nodes_in_group("captains")
    if found.is_empty():
        return null
    var root: Control = new()
    root.name = "CaptainBar"
    root._captains = found
    root.visible = false
    root._make()
    game.get_node("UI").add_child(root)
    for captain: Node in found:
        captain.noticed.connect(root._on_noticed)
    return root

func _make() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    label = Label.new()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    UiKit.style_label(label, 22)
    label.text = _captains[0].title()
    add_child(label)
    bar = ProgressBar.new()
    bar.show_percentage = false
    bar.mouse_filter = MOUSE_FILTER_IGNORE
    bar.add_theme_stylebox_override("background", UiFrame.make(Color("#101316"), Color("#262b2f"), Color("#e1b764"), 11, 3))
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color("#a8481a")
    fill.border_color = Color("#f0a24c")
    fill.border_width_top = 7
    fill.border_blend = true
    fill.set_corner_radius_all(8)
    fill.set_expand_margin_all(-4.0)
    bar.add_theme_stylebox_override("fill", fill)
    add_child(bar)
    marks = Control.new()
    marks.mouse_filter = MOUSE_FILTER_IGNORE
    marks.draw.connect(_draw_marks)
    bar.add_child(marks)

# A notch where he will turn angrier.
func _draw_marks() -> void:
    if _captains.size() > 1 or not is_instance_valid(_captains[0]):
        return
    for i in range(1, _captains[0].phases):
        var x: float = bar.size.x*i/_captains[0].phases
        marks.draw_line(Vector2(x,4), Vector2(x,bar.size.y-4), Color("#e1b764"), 3.0)

func _on_noticed() -> void:
    var game := get_parent().get_parent()
    if not visible and not game.ended:
        visible = true
        # The messages come up below him.
        game.status_label.position.y = maxf(game.status_label.position.y, position.y+TALL+4.0)

func lay_out(safe: Rect2) -> void:
    var wide := clampf(safe.size.x*0.34, 300.0, 560.0)
    size = Vector2(wide, TALL)
    position = Vector2(safe.get_center().x-wide*0.5, safe.position.y+(16.0 if not UiKit.is_upright(safe.size) else 236.0))
    label.position = Vector2.ZERO
    label.size = Vector2(wide, 28)
    bar.position = Vector2(0, 32)
    bar.size = Vector2(wide, 22)
    marks.queue_redraw()

func _process(delta: float) -> void:
    if not visible:
        return
    var left := 0.0
    var most := 0.0
    for captain in _captains:
        if is_instance_valid(captain):
            left += maxf(0.0, captain.hp)
            most += captain.max_hp
    if most > 0.0:
        bar.max_value = most
        bar.value = move_toward(bar.value, left, delta*most*1.6) if _shown > 0.0 else left
    _shown += delta
    if left <= 0.0:
        modulate.a -= delta*0.8
        visible = modulate.a > 0.0
