extends Control
# Points for a run: blows that follow each other quickly are worth more, and a
# hit the shield did not take ends the row. The labels change only with a value.

const UiKit = preload("res://scripts/ui_kit.gd")
const WINDOW := 3.0 # Seconds to the next blow before the row is over.
const HITS_PER_STEP := 4
const TOP_FACTOR := 5
const HIT := 10
const GUARD := 100
const CAPTAIN := 1000
const LEVEL := [1.0, 1.5, 2.0] # What the difficulty makes of every point.
# Bonuses at the goal.
const PER_SECOND := 20 # For each second under the par time.
const HEALTH := 1000 # For a full bar.
const LILY := 100
const SIZE := Vector2(260, 74)

var points := 0
var hits := 0
var level := 0
var _left := 0.0
var _total: Label
var _row: Label

static func add(game: Node3D) -> Control:
    var root: Control = new()
    root.name = "Score"
    root.level = game.difficulty_index
    root._make()
    game.get_node("UI").add_child(root)
    game.player.hit_landed.connect(root.hit)
    game.player.damage_taken.connect(root.hurt)
    for enemy: Node in game.get_tree().get_nodes_in_group("enemies"):
        if enemy.has_signal("defeated"):
            enemy.defeated.connect(root.gain.bind(CAPTAIN if enemy.is_in_group("captains") else GUARD))
    return root

# 1250 -> "1 250"
static func grouped(value: int) -> String:
    var digits := str(value)
    for at in range(digits.length() - 3, 0, -3):
        digits = digits.insert(at, " ")
    return digits

func _make() -> void:
    process_mode = Node.PROCESS_MODE_PAUSABLE # The rest of the UI runs in a pause.
    mouse_filter = MOUSE_FILTER_IGNORE
    size = SIZE
    _total = _label("Total", 24, UiKit.CREAM, 0.0)
    _row = _label("Row", 26, UiKit.GOLD, 32.0)
    _show()
    set_process(false)

func _label(node_name: String, font_size: int, tint: Color, y: float) -> Label:
    var label := Label.new()
    label.name = node_name
    UiKit.style_label(label, font_size, tint)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    label.position = Vector2(0, y)
    label.size = Vector2(SIZE.x, 34)
    add_child(label)
    return label

@warning_ignore("integer_division")
func factor() -> int:
    return mini(TOP_FACTOR, 1 + hits / HITS_PER_STEP)

func hit() -> void:
    hits += 1
    _left = WINDOW
    set_process(true)
    gain(HIT)

func gain(value: int) -> void:
    points += roundi(value * factor() * LEVEL[level])
    _show()

func hurt(_amount: int, blocked: bool) -> void:
    if not blocked:
        _end_row()

func _process(delta: float) -> void:
    _left -= delta
    if _left <= 0.0:
        _end_row()

func _end_row() -> void:
    set_process(false)
    if hits > 0:
        hits = 0
        _show()

func _show() -> void:
    if _total == null:
        return
    _total.text = tr("%s PONT") % grouped(points)
    _row.visible = hits > 1
    if _row.visible:
        _row.text = tr("%d TALÁLAT   ×%d") % [hits, factor()]

# At the goal: what time, health and lilies add to the points of the run.
func finish(seconds: float, par: float, health: float, lilies: int) -> int:
    _end_row()
    points += roundi((maxf(0.0, par - seconds) * PER_SECOND + clampf(health, 0.0, 1.0) * HEALTH + lilies * LILY) * LEVEL[level])
    _show()
    return points
