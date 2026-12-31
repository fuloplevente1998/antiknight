extends Control

const Progress = preload("res://scripts/progress.gd")
const Journal = preload("res://scripts/journal.gd")
const Upgrades = preload("res://scripts/upgrades.gd")
const Endless = preload("res://scripts/endless.gd")
const Daily = preload("res://scripts/daily.gd")
const DailyPage = preload("res://scripts/daily_page.gd")
const Sound = preload("res://scripts/sound.gd")
const SavePage = preload("res://scripts/save_page.gd")
const FrameMeter = preload("res://scripts/frame_meter.gd")
const StageDoor = preload("res://scripts/stage_door.gd")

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
var journal_button: Button
var journal: Journal # Only while it is open.
var endless_button: Button
var smithy_button: Button
var smithy: Upgrades # Only while it is open.
var daily_button: Button
var daily_page: DailyPage # Only while it is open.
var save_button: Button
var save_page: SavePage # Only while it is open.
var _studio: Label
var _star_total: PanelContainer
var _peek := false # The locked difficulty is being shown on its button.
var language_button: Button
var sound_button: Button
var _self_test: Button # Only in the test app.

var _ahead: StageDoor.Fetch
var _shown := 0.0

const CORNER := Vector2(176, 52)
const AHEAD := 0.8 # Seconds the menu has for itself first.

func _ready() -> void:
    Daily.stop()
    Endless.stop()
    var saved := Progress.language()
    if saved != "":
        TranslationServer.set_locale(saved)
    difficulty_index = Progress.difficulty()
    unlocked_stage = Progress.unlocked_stage()
    _build_menu()
    Sound.music("menu")
    Sound.air("")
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
    _heading.text = tr("A   V Á R   K A P U J Á I G")
    _heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    UiKit.style_label(_heading, 21, Color("#fbe7b4"))
    add_child(_heading)
    _title = UiKit.GoldTitle.new("AntiKnight")
    add_child(_title)
    _play = _button(_start)
    UiKit.style_button(_play, 32, true, 16)
    _show_reach()
    _stages = _button(_open_stages)
    UiKit.style_button(_stages)
    UiKit.set_content(_stages, preload("res://assets/ui/hud/hud_terkep.png"), tr("PÁLYÁK"), 30, 20)
    journal_button = _button(_open_journal)
    journal_button.name = "Journal"
    UiKit.style_button(journal_button)
    UiKit.set_content(journal_button, preload("res://assets/ui/hud/icon_page.png"), tr("NAPLÓ"), 34, 20)
    smithy_button = _button(_open_smithy)
    smithy_button.name = "Smithy"
    UiKit.style_button(smithy_button)
    UiKit.set_content(smithy_button, preload("res://assets/ui/hud/icon_sword.svg"), tr("KOVÁCSMŰHELY"), 30, 20)
    endless_button = _button(_start_endless)
    endless_button.name = "Endless"
    UiKit.style_button(endless_button)
    UiKit.set_content(endless_button, preload("res://assets/ui/hud/icon_dash.svg"), tr("VÉGTELEN"), 30, 20)
    daily_button = _button(_open_daily)
    daily_button.name = "Daily"
    UiKit.style_button(daily_button)
    UiKit.set_content(daily_button, preload("res://assets/ui/hud/icon_star.png"), tr("NAPI KIHÍVÁS"), 30, 20)
    difficulty_button = _button(_cycle_difficulty)
    UiKit.style_button(difficulty_button, 17)
    difficulty_button.text = _difficulty_text()
    if FrameMeter.wanted():
        _self_test = _button(_run_self_test)
        _self_test.name = "SelfTest"
        UiKit.style_button(_self_test, 16, false, 12)
        _self_test.text = "ÖNTESZT"
    _studio = Label.new()
    _studio.text = "FULTECH STUDIOS"
    UiKit.style_label(_studio, 16, UiKit.CREAM, UiKit.TEXT)
    add_child(_studio)
    _build_star_total()
    language_button = _button(_switch_language)
    language_button.name = "Language"
    UiKit.style_button(language_button, 16, false, 12)
    language_button.text = "MAGYAR / ENGLISH"
    sound_button = _button(_switch_sound)
    sound_button.name = "Sound"
    UiKit.style_button(sound_button, 16, false, 12)
    _show_sound()
    save_button = _button(_open_saves)
    save_button.name = "Saves"
    UiKit.style_button(save_button, 16, false, 12)
    UiKit.set_content(save_button, preload("res://assets/ui/hud/icon_clock.png"), tr("MENTÉSEK"), 26, 16)
    _build_stages()

func _show_reach() -> void:
    _play.text = tr("FOLYTATÁS: %d. PÁLYA") % unlocked_stage if unlocked_stage > 1 else tr("JÁTÉK INDÍTÁSA")

func _build_stages() -> void:
    stage_panel = StageSelect.new()
    stage_panel.visible = false
    add_child(stage_panel)
    stage_panel.setup(unlocked_stage, 0, _difficulty_text())
    stage_panel.stage_chosen.connect(_open_stage)
    stage_panel.back_pressed.connect(func(): stage_panel.visible = false)
    stage_panel.difficulty_pressed.connect(_cycle_difficulty)

# Every star won so far, on a small plate in the sky.
func _build_star_total() -> void:
    _star_total = PanelContainer.new()
    _star_total.name = "StarTotal"
    _star_total.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var frame := UiFrame.make(Color(0.173, 0.165, 0.169, 0.92), Color(0.086, 0.082, 0.086, 0.94), Color("#c9a45a"), 14)
    frame.content_margin_left = 14
    frame.content_margin_right = 18
    frame.content_margin_top = 6
    frame.content_margin_bottom = 6
    _star_total.add_theme_stylebox_override("panel", frame)
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 10)
    _star_total.add_child(row)
    var star := UiKit.image_rect(preload("res://assets/ui/hud/icon_star.png"))
    star.custom_minimum_size = Vector2(36, 36)
    row.add_child(star)
    var count := Label.new()
    count.name = "Count"
    count.text = "%d / %d" % [Progress.total_stars(), Progress.STAGES * 3]
    UiKit.style_label(count, 24, UiKit.GOLD)
    count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(count)
    add_child(_star_total)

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
    _star_total.reset_size()
    _star_total.position = safe.position+(Vector2(24, 18) if upright else Vector2(36, 28))
    # Lying down the corner buttons follow the stars; upright they sit on the right.
    language_button.size = CORNER
    language_button.position = Vector2(safe.end.x-24-CORNER.x, safe.position.y+18) if upright else Vector2(_star_total.position.x+_star_total.size.x+16, safe.position.y+28)
    var step := -(CORNER.x+12) if upright else CORNER.x+12
    sound_button.size = CORNER
    sound_button.position = language_button.position+Vector2(step, 0)
    save_button.size = CORNER
    save_button.position = Vector2(language_button.position.x, language_button.position.y+CORNER.y+12) if upright else _star_total.position+Vector2(0, _star_total.size.y+12)
    if _self_test: # Beside it; upright the title is there, so at the bottom.
        _self_test.size = CORNER
        _self_test.position = Vector2(safe.position.x+24, safe.end.y-CORNER.y-24) if upright else save_button.position+Vector2(step, 0)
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
    _heading.position = Vector2(title_center - 300, safe.position.y + 40 + title_size * 1.25)
    _heading.size = Vector2(600, 30)
    _title.arrange(Rect2(title_center - title_width * 0.5, safe.position.y + 32, title_width, title_size * 1.25), title_size)
    var bottom := safe.end.y - 44.0
    var row := bottom - 62 * 3 - 14 * 2
    _stages.position = Vector2(right - column, row)
    _stages.size = Vector2(column * 0.5 - 10, 62)
    journal_button.position = Vector2(right - column * 0.5 + 10, row)
    journal_button.size = _stages.size
    daily_button.position = Vector2(right - column, row + 62 + 14)
    daily_button.size = _stages.size
    smithy_button.position = Vector2(right - column * 0.5 + 10, row + 62 + 14)
    smithy_button.size = _stages.size
    difficulty_button.position = Vector2(right - column, bottom - 62)
    difficulty_button.size = _stages.size
    endless_button.position = Vector2(right - column * 0.5 + 10, bottom - 62)
    endless_button.size = _stages.size
    _play.position = Vector2(right - column, row - 16 - 80)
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
    _heading.position = Vector2(center-300, safe.position.y+152+title_size*1.25)
    _heading.size = Vector2(600, 30)
    _title.arrange(Rect2(safe.position.x, safe.position.y+144, safe.size.x, title_size*1.25), title_size)
    var bottom := safe.end.y-96.0
    var row := bottom-70*3-16*2
    _stages.position = Vector2(center-column*0.5, row)
    _stages.size = Vector2(column*0.5-10, 70)
    journal_button.position = Vector2(center+10, row)
    journal_button.size = _stages.size
    daily_button.position = Vector2(center-column*0.5, row+70+16)
    daily_button.size = _stages.size
    smithy_button.position = Vector2(center+10, row+70+16)
    smithy_button.size = _stages.size
    difficulty_button.position = Vector2(center-column*0.5, bottom-70)
    difficulty_button.size = _stages.size
    endless_button.position = Vector2(center+10, bottom-70)
    endless_button.size = _stages.size
    _play.position = Vector2(center-column*0.5, row-20-92)
    _play.size = Vector2(column, 92)
    _studio.position = Vector2(center-_studio.get_minimum_size().x*0.5, safe.end.y-56)

func _run_self_test() -> void:
    # Not preloaded: it brings in every stage's art, which the title must not wait for.
    load("res://scripts/self_test.gd").start(get_tree())

func _difficulty_text() -> String:
    return UiKit.difficulty_text(difficulty_index)

func _cycle_difficulty() -> void:
    var open := Progress.open_level()
    if difficulty_index == open and open < Progress.LEVELS - 1:
        if not _peek:
            _peek = true
            _show_difficulty(UiKit.locked_text(open + 1))
            get_tree().create_timer(1.8).timeout.connect(_end_peek)
            return
        if open == 0:
            _end_peek()
            return
    _peek = false
    difficulty_index = Progress.next_level(difficulty_index)
    Progress.set_difficulty(difficulty_index)
    # Every difficulty has its own open stages.
    unlocked_stage = Progress.unlocked_stage()
    _show_reach()
    var shown := stage_panel.visible
    remove_child(stage_panel)
    stage_panel.queue_free()
    _build_stages()
    stage_panel.visible = shown
    _show_difficulty(_difficulty_text())

func _show_difficulty(caption: String) -> void:
    difficulty_button.text = caption
    stage_panel.set_difficulty_text(caption)

func _end_peek() -> void:
    _peek = false
    _show_difficulty(_difficulty_text())

func _switch_sound() -> void:
    Sound.set_enabled(not Sound.enabled())
    _show_sound()

func _show_sound() -> void:
    var icon := preload("res://assets/ui/hud/icon_sound.svg") if Sound.enabled() else preload("res://assets/ui/hud/icon_sound_off.svg")
    UiKit.set_content(sound_button, icon, tr("HANG BE") if Sound.enabled() else tr("HANG KI"), 26, 16)

# Rebuilds the menu, so every caption changes at once.
func _switch_language() -> void:
    var code := "en" if TranslationServer.get_locale().begins_with("hu") else "hu"
    TranslationServer.set_locale(code)
    if not Progress.set_language(code):
        push_error("Unable to save language")
    _rebuild()

func _rebuild() -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    _build_menu()
    _arrange()

func _open_stages() -> void:
    stage_panel.visible = true

func _open_journal() -> void:
    journal = Journal.new()
    journal.name = "JournalPanel"
    add_child(journal)
    journal.setup()
    journal.back_pressed.connect(_close_journal)

func _close_journal() -> void:
    journal.queue_free()
    journal = null

func _open_smithy() -> void:
    smithy = Upgrades.new()
    smithy.name = "SmithyPage"
    add_child(smithy)
    smithy.setup()
    smithy.back_pressed.connect(_close_smithy)

func _close_smithy() -> void:
    smithy.queue_free()
    smithy = null

func _open_daily() -> void:
    daily_page = DailyPage.new()
    daily_page.name = "DailyPage"
    add_child(daily_page)
    daily_page.setup(difficulty_index)
    daily_page.back_pressed.connect(_close_daily)
    daily_page.start_pressed.connect(_start_daily)

func _close_daily() -> void:
    daily_page.queue_free()
    daily_page = null

func _open_saves() -> void:
    save_page = SavePage.new()
    save_page.name = "SavePage"
    add_child(save_page)
    save_page.setup()
    save_page.back_pressed.connect(_close_saves)
    save_page.restored.connect(_take_restored)

func _close_saves() -> void:
    save_page.queue_free()
    save_page = null

# The menu behind the page shows the game that was brought back.
func _take_restored() -> void:
    save_page = null
    difficulty_index = Progress.difficulty()
    unlocked_stage = Progress.unlocked_stage()
    _rebuild()

# Every stage may come up, also one the player has not reached yet.
func _start_daily() -> void:
    Endless.stop()
    _enter(Daily.start())

func _start_endless() -> void:
    Daily.stop()
    Endless.start()
    _enter(Endless.stage())

func _start() -> void:
    _open_stage(unlocked_stage)

func _open_stage(number: int) -> void:
    if number < 1 or number > unlocked_stage:
        return
    _enter(number)

func _enter(number: int) -> void:
    StageDoor.enter(get_tree(), StageDoor.path_of(number), _ahead)
    if _ahead and _ahead.path == StageDoor.path_of(number):
        _ahead = null # The door has it now.

# The stage of the big button is read while the menu is only looked at.
func _process(delta: float) -> void:
    _shown += minf(delta, 0.05)
    if _shown < AHEAD or StageDoor.closed(get_tree()):
        return
    if _ahead == null:
        _ahead = StageDoor.Fetch.new(StageDoor.path_of(unlocked_stage))
    _ahead.step(1)
    if _ahead.finished():
        set_process(false)

func _exit_tree() -> void:
    if _ahead:
        _ahead.stop()
