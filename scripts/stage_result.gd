extends Control
# The summary after a won stage: stars, time, guards and the two halves of the
# third star. The end buttons stay with the game, outside this panel.

const Progress = preload("res://scripts/progress.gd")
const Sound = preload("res://scripts/sound.gd")
const STAR := preload("res://assets/ui/hud/icon_star.png")
const STAR_EMPTY := preload("res://assets/ui/hud/icon_star_empty.png")
const CLOCK := preload("res://assets/ui/hud/icon_clock.png")
const UNHURT := preload("res://assets/ui/hud/icon_unhurt.png")
const Medal := preload("res://scripts/daily_medal.gd")
const Score := preload("res://scripts/score.gd")
const Missions := preload("res://scripts/missions.gd")
const TASK := 58.0 # A newly done mission.
const WIDE := 880.0
const NARROW := 640.0
const STAR_SIZE := 112.0
const ROW := 36.0
const MET := Color("#a9e08a")
const MISSING := Color("#ff9d85")

var result: Dictionary
var panel: Panel
var _heading: Label
var _name: Label
var _medal: Control # Of the daily challenge, in place of the stars.
var _stars: Array[TextureRect] = []
var _captions: Array[Label] = []
var _rows: Array = [] # [caption, value] labels; later summary lines join here.
var _chips: Array[Panel] = []
var _tasks: Panel # The missions this run has newly done.

static func clock(seconds: float) -> String:
    var tenths := int(floorf(seconds * 10.0 + 0.001))
    return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]

func setup(heading: String, stage_name: String, run: Dictionary) -> void:
    result = run
    name = "StageResult"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel = Panel.new()
    panel.name = "Panel"
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_theme_stylebox_override("panel", UiFrame.make(Color("#451a1f"), Color("#151113"), Color("#e1b764"), 22, 3))
    add_child(panel)
    # The closing message of the game takes two lines.
    var long := heading.contains(" — ")
    _heading = _label("Heading", heading.replace(" — ", "\n"), 29 if long else 36, UiKit.GOLD, UiKit.TITLE)
    _name = _label("StageName", stage_name, 21, UiKit.CREAM)
    if result.has("daily"):
        _set_up_day()
        return
    if result.get("opened", -1) > 0:
        _name.text = [tr("ÚJ NEHÉZSÉG NYÍLT: NORMÁL"), tr("ÚJ NEHÉZSÉG NYÍLT: NEHÉZ")][result["opened"] - 1]
        UiKit.style_label(_name, 24, MET)
    elif result.has("ability"):
        _name.text = {"double":tr("ÚJ KÉPESSÉG: DUPLA UGRÁS"), "dash":tr("ÚJ KÉPESSÉG: VÁGTA"), "break":tr("ÚJ KÉPESSÉG: PAJZSTÖRÉS")}[result["ability"]]
        UiKit.style_label(_name, 24, MET)
    elif result.get("new_cape", 0) > 0:
        _name.text = [tr("ÚJ KÖPENY: FEKETE"), tr("ÚJ KÖPENY: ARANY SZEGÉLYŰ")][result["new_cape"] - 1]
        UiKit.style_label(_name, 24, MET)
    var goals := [tr("PÁLYA TELJESÍTVE"), tr("AZ ŐRÖK %d%%-A") % Progress.GUARD_SHARE[result["level"]], tr("IDŐ ÉS ÉLETERŐ")]
    for index in range(3):
        var earned: bool = result["stars"] & (1 << index) != 0
        var star := UiKit.image_rect(STAR if earned else STAR_EMPTY)
        star.name = "Star%d" % (index + 1)
        star.set_meta("earned", earned)
        star.size = Vector2.ONE * STAR_SIZE
        star.pivot_offset = star.size * 0.5
        panel.add_child(star)
        _stars.append(star)
        _captions.append(_label("Goal%d" % (index + 1), goals[index], 17, UiKit.CREAM if earned else Color("#a89b84")))
    _row("Time", tr("IDŐ"), tr("%s   ÚJ REKORD!") % clock(result["time"]) if result["record"] else clock(result["time"]))
    _row("Par", tr("IDŐCÉL"), clock(result["par"]))
    _row("Best", tr("LEGJOBB IDŐ"), clock(result["best"]))
    _row("Guards", tr("ŐRÖK"), "%d / %d" % [result["defeated"], result["total"]])
    if result.has("lilies"):
        var count := "%d / %d" % [result["lilies"], result["lily_total"]]
        _row("Lilies", tr("ARANY LILIOM"), tr("NAPLÓOLDAL   •   %s") % count if result["page"] else count)
    if result.has("secrets"):
        _row("Secrets", tr("TITKOK"), "%d / %d" % [result["secrets"], result["secret_total"]])
    if result.has("score"):
        _score_row(result["score_record"])
    if not result.get("missions", []).is_empty():
        _new_tasks(result["missions"])
    _chip("TimeGoal", CLOCK, tr("IDŐCÉL"), result["time_done"])
    _chip("FlawlessGoal", UNHURT, tr("LEGALÁBB %d%% ÉLET") % Progress.HEALTH_SHARE[result["level"]], result["flawless_done"])

func _new_tasks(done: Array) -> void:
    _tasks = Panel.new()
    _tasks.name = "Missions"
    _tasks.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _tasks.add_theme_stylebox_override("panel", UiFrame.make(Color("#22301f"), Color("#141a12"), MET, 12))
    panel.add_child(_tasks)
    var head := _label("Head", tr("ÚJ KÜLDETÉS  +%d PONT") % (done.size() * Progress.MISSION_POINTS), 20, MET, UiKit.STRONG, _tasks)
    head.position = Vector2(0, 8)
    for index in range(done.size()):
        var tick := Missions.Tick.new(true)
        tick.name = "Tick%d" % index
        _tasks.add_child(tick)
        var task := _label("Task%d" % index, done[index], 18, UiKit.CREAM, UiKit.TEXT, _tasks)
        task.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        task.clip_text = true # Else its height follows the width it had before.

# Fills `box` of the panel with the new missions.
func _place_tasks(box: Rect2) -> void:
    _tasks.position = box.position
    _tasks.size = box.size
    var head: Label = _tasks.get_node("Head")
    head.size = Vector2(box.size.x, 30)
    var count: int = result["missions"].size()
    var top := 42.0 + maxf(0.0, (box.size.y - 48.0 - TASK * count) * 0.5)
    for index in range(count):
        var tick: Control = _tasks.get_node("Tick%d" % index)
        tick.position = Vector2(16, top + index * TASK + (TASK - tick.size.y) * 0.5)
        var task: Label = _tasks.get_node("Task%d" % index)
        task.position = Vector2(50, top + index * TASK)
        task.size = Vector2(box.size.x - 62, TASK)

func _set_up_day() -> void:
    _medal = Medal.new()
    _medal.name = "Medal"
    _medal.won = true
    _medal.size = Vector2.ONE * 132.0
    _medal.pivot_offset = _medal.size * 0.5
    panel.add_child(_medal)
    _captions.append(_label("Badge", tr("ÚJ NAPI JELVÉNY!") if result["badge"] else tr("A MAI JELVÉNY MÁR A TIÉD"), 19, MET if result["badge"] else UiKit.CREAM))
    _row("Time", tr("IDŐ"), tr("%s   ÚJ REKORD!") % clock(result["time"]) if result["record"] else clock(result["time"]))
    if result["best"] > 0.0:
        _row("Best", tr("MAI LEGJOBB IDŐ"), clock(result["best"]))
    _row("Streak", tr("SOROZAT"), tr("%d NAP") % result["streak"])
    _row("Badges", tr("NAPI JELVÉNYEK"), str(result["badges"]))
    _score_row(false)

func _score_row(record: bool) -> void:
    var points := Score.grouped(result["score"])
    _row("Score", tr("PONTSZÁM"), tr("%s   ÚJ REKORD!") % points if record else points)

# The newly won stars pop in; nothing here takes a touch from the buttons.
func _ready() -> void:
    if _medal:
        if result["badge"]:
            _pop(_medal, 0)
        return
    for index in range(3):
        if result["new_stars"] & (1 << index):
            _pop(_stars[index], index)

func _pop(item: Control, index: int) -> void:
    item.scale = Vector2.ZERO
    var tween := create_tween()
    tween.tween_interval(0.15 + 0.22 * index)
    tween.tween_callback(Sound.play.bind("star", -3.0, 1.0 + 0.12 * index))
    tween.tween_property(item, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Fits the panel into `area`, shrinking it if the screen is tighter than planned.
func arrange(area: Rect2) -> void:
    var upright := UiKit.is_upright(get_viewport_rect().size)
    var width := NARROW if upright else WIDE
    _heading.position = Vector2(30, 14)
    _heading.size = Vector2(width - 60, 88)
    _name.position = Vector2(30, 100)
    _name.size = Vector2(width - 60, 28)
    var spread := 200.0 if upright else 220.0
    if _medal:
        _medal.position = Vector2((width - _medal.size.x) * 0.5, 126)
        _captions[0].position = Vector2(30, 256)
        _captions[0].size = Vector2(width - 60, 26)
    for index in range(_stars.size()):
        var center := width * 0.5 + (index - 1) * spread
        _stars[index].position = Vector2(center - STAR_SIZE * 0.5, 134)
        _captions[index].position = Vector2(center - spread * 0.5, 248)
        _captions[index].size = Vector2(spread, 24)
    var y := 292.0
    var half := 260.0
    var left := width * 0.5 - half
    # Lying down the new missions stand beside the rows: the panel has no
    # height to spare there.
    var beside := _tasks != null and not upright
    if beside:
        half = 215.0
        left = 40.0
    for row: Array in _rows:
        row[0].position = Vector2(left, y)
        row[0].size = Vector2(half * 2, ROW)
        row[1].position = row[0].position
        row[1].size = row[0].size
        y += ROW
    if beside:
        _place_tasks(Rect2(left + half * 2 + 22.0, 290.0, width - left * 2 - half * 2 - 22.0, y - 290.0))
    elif _tasks:
        var tall: float = 48.0 + TASK * result["missions"].size()
        _place_tasks(Rect2(60, y + 8.0, width - 120, tall))
        y += tall + 8.0
    if not _chips.is_empty():
        y += 14.0
    var chip := Vector2(width - 120, 48) if upright else Vector2(392, 48)
    for index in range(_chips.size()):
        _chips[index].position = Vector2(60, y + index * 58) if upright else Vector2(width * 0.5 - chip.x - 8 + index * (chip.x + 16), y)
        _chips[index].size = chip
    var foot := 0.0 if _chips.is_empty() else chip.y
    if upright and not _chips.is_empty():
        foot = 58.0 * _chips.size() - 10.0
    var height := y + foot + 22.0
    panel.size = Vector2(width, height)
    var shrink := minf(1.0, minf(area.size.x / width, area.size.y / height))
    panel.scale = Vector2.ONE * shrink
    panel.position = area.get_center() - panel.size * shrink * 0.5

func _label(node_name: String, value: String, font_size: int, tint: Color, font: Font = UiKit.STRONG, parent: Control = null) -> Label:
    var label := Label.new()
    label.name = node_name
    label.text = value
    UiKit.style_label(label, font_size, tint, font)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    (panel if parent == null else parent).add_child(label)
    return label

func _row(node_name: String, caption: String, value: String) -> void:
    var left := _label(node_name + "Caption", caption, 20, Color("#c9b994"), UiKit.TEXT)
    left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    var right := _label(node_name, value, 24, UiKit.CREAM)
    right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _rows.append([left, right])

func _chip(node_name: String, icon: Texture2D, caption: String, met: bool) -> void:
    var chip := Panel.new()
    chip.name = node_name
    chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    chip.add_theme_stylebox_override("panel", UiFrame.make(Color("#22301f") if met else Color("#2c2224"), Color("#141a12") if met else Color("#191315"), MET if met else Color("#8a5a52"), 12))
    panel.add_child(chip)
    var label := _label("Text", (tr("%s: MEGVAN") if met else tr("%s: HIÁNYZIK")) % caption, 19, MET if met else MISSING, UiKit.STRONG, chip)
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    label.offset_left = 44
    var picture := UiKit.image_rect(icon)
    picture.position = Vector2(12, 6)
    picture.size = Vector2(36, 36)
    chip.add_child(picture)
    _chips.append(chip)
