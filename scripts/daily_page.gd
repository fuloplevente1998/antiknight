extends Control
# The daily challenge: one stage a day, the same course for everyone. Shows the
# stage of today, the badge for finishing it and the row of days kept so far.

signal back_pressed
signal start_pressed

const Progress = preload("res://scripts/progress.gd")
const Daily = preload("res://scripts/daily.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
const Medal := preload("res://scripts/daily_medal.gd")
const Result := preload("res://scripts/stage_result.gd")
const CARD := 760.0 # The widest the card gets lying down.

var start_button: Button
var _backdrop: TextureRect
var _shade: ColorRect
var _title: UiKit.GoldTitle
var _back: Button
var _card: Panel
var _picture: TextureRect
var _medal: Control
var _date: Label
var _name: Label
var _state: Label
var _hint: Label
var _facts: Array[Array] = [] # [caption, value]

func setup(level: int) -> void:
    var day := Daily.today()
    var number := Daily.stage_of(day)
    var kept := Progress.daily(day, level)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _backdrop = UiKit.image_rect(preload("res://assets/menu/menu_key_dusk.png"), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    add_child(_backdrop)
    _shade = ColorRect.new()
    _shade.color = Color(0.05, 0.03, 0.06, 0.6)
    _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_shade)
    _title = UiKit.GoldTitle.new(tr("NAPI KIHÍVÁS"))
    add_child(_title)
    _back = Button.new()
    _back.name = "Back"
    UiKit.style_button(_back)
    UiKit.set_content(_back, preload("res://assets/ui/hud/icon_back.svg"), "", 36, 20)
    add_child(_back)
    _back.pressed.connect(func(): back_pressed.emit())
    _card = Panel.new()
    _card.name = "Card"
    _card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _card.add_theme_stylebox_override("panel", UiFrame.make(Color(0.173, 0.165, 0.169, 0.95), Color(0.086, 0.082, 0.086, 0.96), Color("#c9a45a"), 16))
    add_child(_card)
    _picture = UiKit.image_rect(load("res://assets/menu/stage_thumb_%02d.png" % StageSelect.THUMBS[number - 1]), TextureRect.STRETCH_SCALE)
    var material := ShaderMaterial.new()
    material.shader = StageSelect.THUMB_SHADER
    material.set_shader_parameter("locked", 0.0)
    _picture.material = material
    _card.add_child(_picture)
    _medal = Medal.new()
    _medal.name = "Medal"
    _medal.won = kept["done"]
    _card.add_child(_medal)
    _date = _label("Date", Daily.text(day), 20, UiKit.GOLD)
    _name = _label("Stage", StageGenerator.title(number), 32, UiKit.CREAM, UiKit.TITLE)
    _state = _label("State", tr("A MAI JELVÉNY MÁR A TIÉD") if kept["done"] else tr("ÉRJ CÉLBA A MAI JELVÉNYÉRT"), 18, UiKit.CREAM)
    _hint = _label("Hint", tr("Ma mindenki ugyanezt a pályát kapja."), 16, Color(UiKit.CREAM, 0.75), UiKit.TEXT)
    _fact("Streak", tr("SOROZAT"), tr("%d NAP") % kept["streak"])
    _fact("Badges", tr("NAPI JELVÉNYEK"), str(kept["badges"]))
    _fact("Best", tr("MAI LEGJOBB IDŐ"), _time(kept["best"]))
    _fact("Record", tr("A PÁLYA NAPI REKORDJA"), _time(kept["stage_best"]))
    start_button = Button.new()
    start_button.name = "Start"
    UiKit.style_button(start_button, 28, true, 16)
    start_button.text = tr("ÚJRA") if kept["done"] else tr("INDULÁS")
    add_child(start_button)
    start_button.pressed.connect(func(): start_pressed.emit())
    resized.connect(_arrange)
    _arrange()

static func _time(seconds: float) -> String:
    return Result.clock(seconds) if seconds > 0.0 else "–"

func _label(node: String, text: String, font_size: int, tint: Color, font := UiKit.STRONG) -> Label:
    var label := Label.new()
    label.name = node
    label.text = text
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UiKit.style_label(label, font_size, tint, font)
    _card.add_child(label)
    return label

func _fact(node: String, caption: String, value: String) -> void:
    var row: Array = [_label(node + "Caption", caption, 17, UiKit.CREAM), _label(node, value, 20, UiKit.GOLD)]
    row[1].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _facts.append(row)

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
    var width := minf(safe.size.x - 72.0, 580.0 if upright else CARD + 200.0)
    var edge := 26.0
    var picture := Vector2(width, width * 9.0 / 16.0) if upright else Vector2(480, 270)
    var column := Vector2(edge, picture.y + 20.0) if upright else Vector2(picture.x + edge, 22.0)
    var room := width - column.x - edge
    if not upright:
        picture.y = 372.0
    var texture := _picture.texture as Texture2D
    var rim := 0.0 if upright else 14.0
    _picture.size = picture - Vector2(rim, rim * 2.0)
    _picture.position = Vector2(rim, rim)
    _crop(texture, _picture.size)
    _date.position = column
    _name.position = column + Vector2(0, 26)
    _name.size = Vector2(room, 44)
    _state.position = column + Vector2(0, 76)
    _hint.position = column + Vector2(0, 104)
    var y := column.y + 146.0
    for row in _facts:
        row[0].position = Vector2(column.x, y)
        row[1].position = Vector2(column.x, y - 2)
        row[1].size = Vector2(room, 28)
        y += 42.0
    var medal := 128.0 if upright else 150.0
    _medal.size = Vector2.ONE * medal
    _medal.position = Vector2(picture.x - medal - 14, picture.y - medal * 0.86) if upright else Vector2(28, picture.y - medal - 26)
    _card.size = Vector2(width, y + 14.0 if upright else picture.y)
    var tall := 92.0 if upright else 80.0
    var free := safe.end.y - 28.0 - (top + 80.0) - _card.size.y - 20.0 - tall
    _card.position = Vector2(safe.get_center().x - width * 0.5, top + 80.0 + maxf(free * (0.35 if upright else 0.5), 8.0))
    start_button.size = Vector2(width if upright else 480.0, tall)
    start_button.position = Vector2(safe.get_center().x - start_button.size.x * 0.5, _card.position.y + _card.size.y + 20.0)

# The picture fills its place without being stretched.
func _crop(texture: Texture2D, place: Vector2) -> void:
    var whole := texture.get_size()
    if texture is AtlasTexture:
        whole = (texture as AtlasTexture).atlas.get_size()
    var scale_by := maxf(place.x / whole.x, place.y / whole.y)
    var part := place / scale_by
    var cut := AtlasTexture.new()
    cut.atlas = (texture as AtlasTexture).atlas if texture is AtlasTexture else texture
    cut.region = Rect2((whole - part) * 0.5, part)
    _picture.texture = cut
    (_picture.material as ShaderMaterial).set_shader_parameter("extent", place)
