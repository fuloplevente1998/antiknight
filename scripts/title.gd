extends Control

const SAVE_PATH := "user://reverse_platformer_progress.cfg"

const KNIGHT := 0.27 # Where he stands in the picture, as a share of its width.

var difficulty_index := 1
var unlocked_stage := 1
var stage_panel: StageSelect
var difficulty_button: Button
var _picture: TextureRect
var _shade: TextureRect
var _heading: Label
var _title: UiKit.GoldTitle
var _play: Button
var _stages: Button
var _studio: Label

func _ready() -> void:
    var progress := ConfigFile.new()
    progress.load(SAVE_PATH)
    difficulty_index = clampi(int(progress.get_value("progress", "difficulty", 1)), 0, 2)
    unlocked_stage = clampi(int(progress.get_value("progress", "unlocked_stage", 1)), 1, 10)
    _build_menu()
    resized.connect(_arrange)
    _arrange()

func _build_menu() -> void:
    _picture = UiKit.image_rect(preload("res://assets/menu/menu_key_day.png"), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    _picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_picture)
    # Darker sky and floor: the title and the buttons read on any crop.
    var ramp := Gradient.new()
    ramp.offsets = PackedFloat32Array([0.0, 0.42, 0.66, 1.0])
    ramp.colors = PackedColorArray([Color(0.02, 0.09, 0.19, 0.45), Color(0.02, 0.09, 0.19, 0.0), Color(0.08, 0.04, 0.02, 0.0), Color(0.08, 0.04, 0.02, 0.65)])
    var fill := GradientTexture2D.new()
    fill.gradient = ramp
    fill.width = 4
    fill.height = 256
    fill.fill_to = Vector2(0, 1)
    _shade = UiKit.image_rect(fill, TextureRect.STRETCH_SCALE)
    _shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_shade)
    _heading = Label.new()
    _heading.text = "K O R O N A   Á R N Y É K A"
    _heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    UiKit.style_label(_heading, 21, Color("#fbe7b4"))
    add_child(_heading)
    _title = UiKit.GoldTitle.new("A VÁR KAPUJÁIG")
    add_child(_title)
    _play = _button(_start)
    UiKit.style_button(_play, 32, true, 16)
    _play.text = "FOLYTATÁS: %d. PÁLYA" % unlocked_stage if unlocked_stage > 1 else "JÁTÉK INDÍTÁSA"
    _stages = _button(_open_stages)
    UiKit.style_button(_stages)
    UiKit.set_content(_stages, preload("res://assets/ui/hud/hud_terkep.png"), "PÁLYÁK", 30, 20)
    difficulty_button = _button(_cycle_difficulty)
    UiKit.style_button(difficulty_button, 17)
    difficulty_button.text = _difficulty_text()
    _studio = Label.new()
    _studio.text = "FULTECH STUDIOS"
    UiKit.style_label(_studio, 16, UiKit.CREAM, UiKit.TEXT)
    add_child(_studio)
    stage_panel = StageSelect.new()
    stage_panel.visible = false
    add_child(stage_panel)
    stage_panel.setup(unlocked_stage, 0, _difficulty_text())
    stage_panel.stage_chosen.connect(_open_stage)
    stage_panel.back_pressed.connect(func(): stage_panel.visible = false)
    stage_panel.difficulty_pressed.connect(_cycle_difficulty)

func _button(callback: Callable) -> Button:
    var button := Button.new()
    add_child(button)
    button.pressed.connect(callback)
    return button

func _arrange() -> void:
    UiKit.fit_canvas(get_window())
    var safe := UiKit.safe_rect(get_viewport())
    var upright := UiKit.is_upright(safe.size)
    _place_picture(upright)
    if upright:
        _arrange_upright(safe)
        return
    # The knight fills the left third of the picture; everything else lives
    # on the right, above and below the castle.
    var column := minf(safe.size.x * 0.44, 580.0)
    var right := safe.end.x - maxf(48.0, safe.size.x * 0.1)
    var center := right - column * 0.5
    var title_size := int(clampf(safe.size.x * 0.0515, 60.0, 82.0))
    var title_width := title_size * 9.2
    var title_center := minf(center, safe.end.x - 40.0 - title_width * 0.5)
    _heading.position = Vector2(title_center - 300, safe.position.y + 36)
    _heading.size = Vector2(600, 30)
    _title.arrange(Rect2(title_center - title_width * 0.5, safe.position.y + 60, title_width, title_size * 1.25), title_size)
    var bottom := safe.end.y - 44.0
    _stages.position = Vector2(right - column, bottom - 62)
    _stages.size = Vector2(column * 0.5 - 10, 62)
    difficulty_button.position = Vector2(right - column * 0.5 + 10, bottom - 62)
    difficulty_button.size = Vector2(column * 0.5 - 10, 62)
    _play.position = Vector2(right - column, bottom - 62 - 18 - 80)
    _play.size = Vector2(column, 80)
    _studio.position = Vector2(safe.position.x + 36, safe.end.y - 44)

# Upright the picture is cropped around the knight instead of its middle.
func _place_picture(upright: bool) -> void:
    if not upright:
        _picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        return
    var art := _picture.texture.get_size()
    var wide := size.y*art.x/art.y
    _picture.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    _picture.size = Vector2(wide, size.y)
    _picture.position = Vector2(clampf(size.x*0.5-wide*KNIGHT, size.x-wide, 0.0), 0)

func _arrange_upright(safe: Rect2) -> void:
    var center := safe.get_center().x
    var column := minf(safe.size.x-96.0, 580.0)
    var title_size := int(clampf(safe.size.x*0.096, 48.0, 76.0))
    _heading.position = Vector2(center-300, safe.position.y+84)
    _heading.size = Vector2(600, 30)
    _title.arrange(Rect2(safe.position.x, safe.position.y+116, safe.size.x, title_size*1.25), title_size)
    var bottom := safe.end.y-96.0
    _stages.position = Vector2(center-column*0.5, bottom-70)
    _stages.size = Vector2(column*0.5-10, 70)
    difficulty_button.position = Vector2(center+10, bottom-70)
    difficulty_button.size = Vector2(column*0.5-10, 70)
    _play.position = Vector2(center-column*0.5, bottom-70-20-92)
    _play.size = Vector2(column, 92)
    _studio.position = Vector2(center-_studio.get_minimum_size().x*0.5, safe.end.y-56)

func _difficulty_text() -> String:
    return UiKit.difficulty_text(difficulty_index)

func _cycle_difficulty() -> void:
    difficulty_index = (difficulty_index + 1) % 3
    var progress := ConfigFile.new()
    progress.load(SAVE_PATH)
    progress.set_value("progress", "difficulty", difficulty_index)
    progress.save(SAVE_PATH)
    difficulty_button.text = _difficulty_text()
    stage_panel.set_difficulty_text(_difficulty_text())

func _open_stages() -> void:
    stage_panel.visible = true

func _start() -> void:
    _open_stage(unlocked_stage)

func _open_stage(number: int) -> void:
    if number < 1 or number > unlocked_stage:
        return
    var path := "res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number
    get_tree().call_deferred("change_scene_to_file", path)
