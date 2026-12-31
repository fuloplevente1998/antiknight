class_name StageSelect
extends Control

# Full-screen stage picker shared by the title page and the in-game pause.
# The Stage1..Stage10 buttons stay direct children (tests rely on it).

signal stage_chosen(number: int)
signal back_pressed
signal difficulty_pressed
signal home_pressed

const StageGenerator = preload("res://scripts/stage_generator.gd")
const Progress = preload("res://scripts/progress.gd")
const Missions = preload("res://scripts/missions.gd")
const STAR := preload("res://assets/ui/hud/icon_star.png")
const STAR_EMPTY := preload("res://assets/ui/hud/icon_star_empty.png")
const STAR_SIZE := 30.0
const THUMB_SHADER := preload("res://assets/ui/stage_thumb.gdshader")
# The pictures of stage 2 (garden) and 3 (broken bridge) were delivered in
# swapped order; pair them with the stage they actually show.
const THUMBS := [1, 3, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]

var unlocked := 1
var current := 0 # Stage being played; 0 on the title page.
var _backdrop: TextureRect
var _shade: ColorRect
var _title: UiKit.GoldTitle
var _back: Button
var _difficulty: Button
var _home: Button
var _cards: Array[Button] = []

func setup(unlocked_stage: int, playing: int, difficulty_text: String) -> void:
    unlocked = unlocked_stage
    current = playing
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _backdrop = UiKit.image_rect(preload("res://assets/menu/menu_key_dusk.png"), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    add_child(_backdrop)
    _shade = ColorRect.new()
    _shade.color = Color(0.05, 0.03, 0.06, 0.66)
    _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_shade)
    _title = UiKit.GoldTitle.new(tr("PÁLYAVÁLASZTÁS"))
    add_child(_title)
    _back = Button.new()
    _back.name = "Back"
    UiKit.style_button(_back)
    UiKit.set_content(_back, preload("res://assets/ui/hud/icon_back.svg"), "", 36, 20)
    add_child(_back)
    _back.pressed.connect(func(): back_pressed.emit())
    _difficulty = Button.new()
    _difficulty.name = "Difficulty"
    UiKit.style_button(_difficulty, 16)
    add_child(_difficulty)
    _difficulty.pressed.connect(func(): difficulty_pressed.emit())
    set_difficulty_text(difficulty_text)
    if current > 0:
        _home = Button.new()
        _home.name = "Home"
        UiKit.style_button(_home, 19)
        UiKit.set_content(_home, preload("res://assets/ui/hud/hud_fogaskerek.png"), tr("FŐMENÜ"), 26, 19)
        add_child(_home)
        _home.pressed.connect(func(): home_pressed.emit())
    for number in range(1, Progress.STAGES + 1):
        var card := _build_card(number)
        add_child(card)
        _cards.append(card)
    resized.connect(_arrange)
    _arrange()

func set_difficulty_text(value: String) -> void:
    _difficulty.text = value

func _build_card(number: int) -> Button:
    var locked := number > unlocked
    var highlighted := number == current if current > 0 else number == unlocked
    var card := Button.new()
    card.name = "Stage%d" % number
    card.disabled = locked
    card.focus_mode = Control.FOCUS_NONE
    var line := Color("#6d604a") if locked else (Color("#ffd873") if highlighted else Color("#c9a45a"))
    var frame := UiFrame.make(Color("#241f21"), Color("#151113"), line, 16, 4 if highlighted else 2)
    if highlighted:
        frame.shadow_color = Color(1.0, 0.8, 0.35, 0.42)
        frame.shadow_size = 18
    var pressed := UiFrame.make(Color("#4a2a2c"), Color("#2c1618"), Color("#ffe9ad"), 16, 4)
    for state in ["normal", "hover", "disabled"]:
        card.add_theme_stylebox_override(state, frame)
    card.add_theme_stylebox_override("pressed", pressed)
    var picture := UiKit.image_rect(load("res://assets/menu/stage_thumb_%02d.png" % THUMBS[number - 1]), TextureRect.STRETCH_SCALE)
    picture.name = "Picture"
    var material := ShaderMaterial.new()
    material.shader = THUMB_SHADER
    material.set_shader_parameter("locked", 1.0 if locked else 0.0)
    picture.material = material
    card.add_child(picture)
    if locked:
        var lock := UiKit.image_rect(preload("res://assets/ui/hud/icon_lock.svg"))
        lock.name = "Lock"
        card.add_child(lock)
    elif number < unlocked:
        var flag := UiKit.image_rect(preload("res://assets/icons/checkpoint_flag.png"))
        flag.name = "Flag"
        card.add_child(flag)
    if not locked:
        card.add_child(_star_strip(Progress.stars(number)))
        card.add_child(_mission_mark(Progress.missions(number)))
    var badge := Panel.new()
    badge.name = "Badge"
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.add_theme_stylebox_override("panel", UiFrame.make(Color("#3a3432") if locked else Color("#c8232f"), Color("#2a2523") if locked else Color("#7d0f1b"), Color("#8a7a5c") if locked else Color("#f0cb74"), 19))
    card.add_child(badge)
    var digit := Label.new()
    digit.text = str(number)
    UiKit.style_label(digit, 21)
    digit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    digit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    badge.add_child(digit)
    var caption := Label.new()
    caption.name = "Caption"
    caption.text = StageGenerator.title(number)
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    UiKit.style_label(caption, 16 if caption.text.length() > 20 else 20, Color("#a89b84") if locked else UiKit.CREAM)
    card.add_child(caption)
    var state := Label.new()
    state.name = "State"
    state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var state_color := UiKit.GOLD
    if locked:
        state.text = tr("ZÁROLVA")
        state_color = Color("#94866f")
    elif number == current:
        state.text = tr("MOST JÁTSZOD")
        state_color = Color("#ff9d85")
    elif number < unlocked:
        state.text = tr("TELJESÍTVE")
    else:
        state.text = tr("KÖVETKEZŐ")
        state_color = Color("#ff9d85")
    UiKit.style_label(state, 16, state_color, UiKit.TEXT)
    card.add_child(state)
    card.pressed.connect(func(): stage_chosen.emit(number))
    return card

# Three small stars on the foot of the picture, clear of the badge and flag.
func _star_strip(mask: int) -> Panel:
    var strip := Panel.new()
    strip.name = "Stars"
    strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var plate := StyleBoxFlat.new()
    plate.bg_color = Color(0.05, 0.03, 0.05, 0.7)
    plate.set_corner_radius_all(12)
    strip.add_theme_stylebox_override("panel", plate)
    for index in range(3):
        var earned := mask & (1 << index) != 0
        var star := UiKit.image_rect(STAR if earned else STAR_EMPTY)
        star.name = "Star%d" % (index + 1)
        star.set_meta("earned", earned)
        star.position = Vector2(8 + index * (STAR_SIZE + 2), 1)
        star.size = Vector2.ONE * STAR_SIZE
        strip.add_child(star)
    strip.size = Vector2(16 + 3 * STAR_SIZE + 4, STAR_SIZE + 2)
    return strip

# How many of the three missions are done: a ticked box and "2/3".
func _mission_mark(mask: int) -> Control:
    var mark := Control.new()
    mark.name = "Missions"
    mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mark.size = Vector2(50, 22)
    var done := Progress.star_count(mask)
    mark.add_child(Missions.Tick.new(done == 3, 20.0))
    mark.get_child(0).position = Vector2(0, 1)
    var count := Label.new()
    count.name = "Count"
    count.text = "%d/3" % done
    UiKit.style_label(count, 15, Color("#a9e08a") if done == 3 else UiKit.CREAM, UiKit.TEXT)
    count.position = Vector2(23, 0)
    count.size = Vector2(27, 22)
    mark.add_child(count)
    return mark

func _arrange() -> void:
    if _cards.is_empty():
        return
    var safe := UiKit.safe_rect(get_viewport())
    _backdrop.position = Vector2.ZERO
    _backdrop.size = size
    _shade.size = size
    var top := safe.position.y + 28.0
    _back.position = Vector2(safe.position.x + 36, top)
    _back.size = Vector2(64, 64)
    _difficulty.size = Vector2(236, 64)
    _difficulty.position = Vector2(safe.end.x - 36 - 236, top)
    if _home:
        _home.size = Vector2(150, 64)
        _home.position = Vector2(_back.position.x + 80, top)
    var upright := UiKit.is_upright(safe.size)
    var columns := 3 if upright else 5
    var rows := ceili(float(_cards.size()) / columns)
    var head := 64.0 + (92.0 if upright else 0.0) # Upright the title has a line of its own.
    _title.arrange(Rect2(safe.get_center().x - 260, top + (78 if upright else -6), 520, 72), 42)
    var gap := 20.0
    var room := Vector2(safe.size.x - 72.0, safe.end.y - top - head - 28.0 - 28.0)
    var width := minf(minf((room.x - gap * (columns - 1)) / columns, 320.0 if upright else 270.0), ((room.y - gap * (rows - 1)) / rows - 70.0) * 16.0 / 9.0)
    var picture_height := roundf(width * 9.0 / 16.0)
    var card_size := Vector2(width, picture_height + 70.0)
    var origin := Vector2(safe.get_center().x - (width * columns + gap * (columns - 1)) * 0.5, top + head + 28.0 + maxf(0.0, (room.y - card_size.y * rows - gap * (rows - 1)) * 0.4))
    for index in range(_cards.size()):
        var card := _cards[index]
        card.position = origin + Vector2(index % columns, index / columns) * (card_size + Vector2(gap, gap))
        card.size = card_size
        var picture := card.get_node("Picture") as TextureRect
        picture.position = Vector2(4, 4)
        picture.size = Vector2(width - 8, picture_height - 4)
        picture.material.set_shader_parameter("extent", picture.size)
        card.get_node("Badge").position = Vector2(11, 11)
        card.get_node("Badge").size = Vector2(38, 38)
        if card.has_node("Lock"):
            card.get_node("Lock").position = Vector2(width * 0.5 - 27, picture_height * 0.5 - 27)
            card.get_node("Lock").size = Vector2(54, 54)
        if card.has_node("Flag"):
            card.get_node("Flag").position = Vector2(width - 60, 8)
            card.get_node("Flag").size = Vector2(52, 52)
        if card.has_node("Stars"):
            var stars := card.get_node("Stars") as Panel
            stars.position = Vector2((width - stars.size.x) * 0.5, picture_height - stars.size.y - 3)
        card.get_node("Caption").position = Vector2(0, picture_height + 8)
        _fit_caption(card.get_node("Caption"), width - 12.0)
        card.get_node("Caption").size = Vector2(width, 28)
        card.get_node("State").position = Vector2(0, picture_height + 36)
        card.get_node("State").size = Vector2(width, 22)
        if card.has_node("Missions"):
            var mark: Control = card.get_node("Missions")
            mark.position = Vector2(width - mark.size.x - 8, picture_height + 36)

# The largest letters a long name has room for on its card.
func _fit_caption(caption: Label, room: float) -> void:
    var letters := 20
    while letters > 11 and UiKit.STRONG.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
        letters -= 1
    caption.add_theme_font_size_override("font_size", letters)
