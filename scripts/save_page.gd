extends Control
# The kept games: the one the game saves by itself, and three kept by hand.
# Everything stays on the phone.

signal back_pressed
signal restored

const Slots = preload("res://scripts/save_slots.gd")
const Sound = preload("res://scripts/sound.gd")
const LEVEL_NAMES := ["KÖNNYŰ", "NORMÁL", "NEHÉZ"]
const ASK_TIME := 2.6 # How long a button waits for the second tap.

var rows: Array[Panel] = []
var _backdrop: TextureRect
var _shade: ColorRect
var _title: UiKit.GoldTitle
var _back: Button
var _hint: Label
var _asking: Button # Tapped once; the second tap does it.
var _ask := 0

func setup() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _backdrop = UiKit.image_rect(preload("res://assets/menu/menu_key_dusk.png"), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    add_child(_backdrop)
    _shade = ColorRect.new()
    _shade.color = Color(0.05, 0.03, 0.06, 0.6)
    _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_shade)
    _title = UiKit.GoldTitle.new(tr("MENTÉSEK"))
    add_child(_title)
    _back = Button.new()
    _back.name = "Back"
    UiKit.style_button(_back)
    UiKit.set_content(_back, preload("res://assets/ui/hud/icon_back.svg"), "", 36, 20)
    add_child(_back)
    _back.pressed.connect(func(): back_pressed.emit())
    for slot in range(Slots.SLOTS + 1):
        _build_row(slot)
    _hint = _label(self, "Hint", 16, Color(UiKit.CREAM, 0.8), UiKit.TEXT)
    _hint.text = tr("A mentések ezen a telefonon maradnak. A játék törlése ezeket is törli.")
    _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _hint.clip_text = true # Else its height before the first layout sticks.
    for slot in range(rows.size()):
        _fill(slot)
    resized.connect(_arrange)
    _arrange()

func _build_row(slot: int) -> void:
    var row := Panel.new()
    row.name = "Slot%d" % slot
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_stylebox_override("panel", UiFrame.make(Color(0.173, 0.165, 0.169, 0.95), Color(0.086, 0.082, 0.086, 0.96), Color("#c9a45a"), 14))
    add_child(row)
    rows.append(row)
    _label(row, "Name", 17, UiKit.CREAM).text = tr("AUTOMATIKUS MENTÉS") if slot == 0 else tr("%d. MENTÉS") % slot
    _label(row, "Time", 26, UiKit.GOLD)
    _label(row, "Facts", 17, UiKit.CREAM)
    for kind in ["Star", "Lily"]:
        var icon := UiKit.image_rect(preload("res://assets/ui/hud/icon_star.png") if kind == "Star" else preload("res://assets/ui/hud/icon_lily.png"))
        icon.name = kind + "Icon"
        row.add_child(icon)
        _label(row, kind + "s", 19, UiKit.GOLD)
    if slot > 0:
        _slot_button(row, "Keep", _keep.bind(slot))
        _slot_button(row, "Restore", _restore.bind(slot))

func _slot_button(row: Panel, node: String, callback: Callable) -> void:
    var button := Button.new()
    button.name = node
    UiKit.style_button(button, 18, false, 12)
    row.add_child(button)
    button.pressed.connect(callback)

func _label(parent: Control, node: String, font_size: int, tint: Color, font := UiKit.STRONG) -> Label:
    var label := Label.new()
    label.name = node
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UiKit.style_label(label, font_size, tint, font)
    parent.add_child(label)
    return label

func _fill(slot: int) -> void:
    var row := rows[slot]
    var held := Slots.info(slot)
    row.get_node("Time").text = tr("ÜRES") if held.is_empty() else held["time"]
    row.get_node("Time").modulate.a = 0.55 if held.is_empty() else 1.0
    row.get_node("Facts").text = "" if held.is_empty() else tr("%d. PÁLYA · %s") % [held["stage"], tr(LEVEL_NAMES[held["level"]])]
    for kind in ["Star", "Lily"]:
        row.get_node(kind + "Icon").visible = not held.is_empty()
        row.get_node(kind + "s").text = "" if held.is_empty() else str(held["stars" if kind == "Star" else "lilies"])
    if slot > 0:
        row.get_node("Keep").text = tr("MENTÉS")
        row.get_node("Keep").disabled = Slots.info(0).is_empty()
        row.get_node("Restore").text = tr("BETÖLTÉS")
        row.get_node("Restore").disabled = held.is_empty()

# True on the second tap: nothing kept is ever lost to a single one.
func _sure(button: Button, question: String) -> bool:
    _ask += 1
    if _asking == button:
        _asking = null
        return true
    _calm()
    _asking = button
    button.text = question
    var turn := _ask
    get_tree().create_timer(ASK_TIME).timeout.connect(func():
        if is_instance_valid(self) and turn == _ask:
            _calm())
    return false

func _calm() -> void:
    if _asking != null:
        _asking = null
        for slot in range(1, rows.size()):
            _fill(slot)

func _keep(slot: int) -> void:
    var button: Button = rows[slot].get_node("Keep")
    if not Slots.info(slot).is_empty() and not _sure(button, tr("FELÜLÍRJA?")):
        return
    _calm()
    var done := Slots.keep(slot)
    if done:
        Sound.play("checkpoint")
        _fill(slot)
    button.text = tr("MENTVE") if done else tr("NEM SIKERÜLT")

func _restore(slot: int) -> void:
    var button: Button = rows[slot].get_node("Restore")
    if not _sure(button, tr("BIZTOS?")):
        return
    if Slots.restore(slot):
        Sound.play("checkpoint")
        restored.emit()
    else:
        button.text = tr("NEM SIKERÜLT")

func _arrange() -> void:
    var safe := UiKit.safe_rect(get_viewport())
    var upright := UiKit.is_upright(safe.size)
    _backdrop.position = Vector2.ZERO
    _backdrop.size = size
    _shade.size = size
    var left := safe.position.x + 36.0
    var top := safe.position.y + 28.0
    _back.position = Vector2(left, top)
    _back.size = Vector2(64, 64)
    _title.arrange(Rect2(left + 76, top - 6, safe.size.x - 72.0 - 152.0, 72), 42)
    var width := minf(safe.size.x - 72.0, 620.0 if upright else 980.0)
    var gap := 16.0 if upright else 12.0
    var tall := 188.0 if upright else 118.0
    var x := safe.get_center().x - width * 0.5
    var y := top + (100.0 if upright else 82.0)
    for slot in range(rows.size()):
        var row := rows[slot]
        row.position = Vector2(x, y)
        row.size = Vector2(width, 114.0 if slot == 0 and upright else tall)
        _arrange_row(row, upright)
        y += row.size.y + gap
    _hint.position = Vector2(x, y + 2.0)
    _hint.size = Vector2(width, 44)

func _arrange_row(row: Panel, upright: bool) -> void:
    var edge := 24.0
    row.get_node("Name").position = Vector2(edge, 12)
    row.get_node("Time").position = Vector2(edge, 36)
    row.get_node("Facts").position = Vector2(edge, 76)
    var end := row.size.x - edge if upright else edge + 470.0
    for kind in ["Lily", "Star"]:
        row.get_node(kind + "s").position = Vector2(end - 40, 72)
        row.get_node(kind + "Icon").size = Vector2(30, 30)
        row.get_node(kind + "Icon").position = Vector2(end - 76, 70)
        end -= 96.0
    if not row.has_node("Keep"):
        return
    var button := Vector2((row.size.x - edge * 2.0 - 16.0) * 0.5, 58) if upright else Vector2(204, 66)
    var at := Vector2(edge, 112) if upright else Vector2(row.size.x - edge - button.x * 2.0 - 16.0, (row.size.y - button.y) * 0.5)
    for node in ["Keep", "Restore"]:
        row.get_node(node).position = at
        row.get_node(node).size = button
        at.x += button.x + 16.0
