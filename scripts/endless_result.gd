extends Control
# The end of an endless run: metres, section, points and the record. The two
# buttons under it belong to game.gd.

const Score = preload("res://scripts/score.gd")
const SIZE := Vector2(620, 392)
const ROW := 46.0

var result: Dictionary
var panel: Panel

func setup(run: Dictionary) -> void:
    result = run
    name = "EndlessResult"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel = Panel.new()
    panel.name = "Panel"
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_theme_stylebox_override("panel", UiFrame.make(Color("#451a1f"), Color("#151113"), Color("#e1b764"), 22, 3))
    panel.size = SIZE
    add_child(panel)
    _line("Heading", tr("VÉGE A FUTÁSNAK"), 34, UiKit.GOLD, Rect2(20, 20, SIZE.x - 40, 56), UiKit.TITLE)
    _line("Record", tr("ÚJ REKORD!") if run["record"] else "", 24, Color("#a9e08a"), Rect2(20, 84, SIZE.x - 40, 36))
    var rows := [["Distance", tr("TÁV"), tr("%d m") % run["distance"]], ["Segment", tr("SZAKASZ"), str(run["segment"])],
        ["Score", tr("PONTSZÁM"), Score.grouped(run["score"])], ["Best", tr("REKORD"), tr("%d m") % run["best"]]]
    for index in range(rows.size()):
        var box := Rect2(70, 140 + index * ROW, SIZE.x - 140, ROW)
        _line(rows[index][0] + "Caption", rows[index][1], 22, Color("#c9b98f"), box).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        _line(rows[index][0], rows[index][2], 28, UiKit.CREAM, box).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _line(node_name: String, value: String, font_size: int, tint: Color, box: Rect2, font: Font = UiKit.STRONG) -> Label:
    var label := Label.new()
    label.name = node_name
    label.text = value
    UiKit.style_label(label, font_size, tint, font)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.position = box.position
    label.size = box.size
    panel.add_child(label)
    return label

func arrange(area: Rect2) -> void:
    var shrink := minf(1.0, minf(area.size.x / SIZE.x, area.size.y / SIZE.y))
    panel.scale = Vector2.ONE * shrink
    panel.position = area.position + (area.size - SIZE * shrink) * 0.5
