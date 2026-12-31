extends Control
# The smithy: four upgrades of three steps each, bought with the points that
# golden lilies and missions bring (the rules are in progress.gd). Opened from
# the title page; apply() gives the hero what was bought. Not in the daily run.

signal back_pressed

const Progress = preload("res://scripts/progress.gd")
const DAMAGE_STEP := 0.08
const HEALTH_STEP := 0.08
const BLOCK_STEP := 0.04 # Less of a blocked blow gets through.
const HEAL_STEP := 0.15
# [name, what one step does, icon], in the order of Progress.UPGRADE_KINDS.
const ITEMS := [
    ["KARD", "+8% sebzés fokozatonként", preload("res://assets/ui/hud/icon_sword.svg")],
    ["PÁNCÉL", "+8% életerő fokozatonként", preload("res://assets/ui/hud/icon_unhurt.png")],
    ["PAJZS", "védéskor kevesebb sebzés jut át", preload("res://assets/ui/hud/icon_shield.svg")],
    ["ITAL", "+15% gyógyítás fokozatonként", preload("res://assets/pickups/heal.webp")],
]
const CARD := Vector2(285, 392)

var _backdrop: TextureRect
var _shade: ColorRect
var _title: UiKit.GoldTitle
var _back: Button
var _points: Label
var _hint: Label
var _refund: Button
var _cards: Array[Panel] = []

static func apply(player: CharacterBody3D) -> void:
    var levels := Progress.upgrades()
    player.attack_damage = roundi(player.attack_damage*(1.0+DAMAGE_STEP*levels[0]))
    player.max_hp = roundi(player.max_hp*(1.0+HEALTH_STEP*levels[1]))
    player.hp = player.max_hp
    player.block_share -= BLOCK_STEP*levels[2]
    player.heal_amount = roundi(player.heal_amount*(1.0+HEAL_STEP*levels[3]))

# What the steps owned add up to.
static func effect(index: int, level: int) -> String:
    var percent: int = [roundi(DAMAGE_STEP*100), roundi(HEALTH_STEP*100), 28-roundi(BLOCK_STEP*100)*level, roundi(HEAL_STEP*100)][index]
    if index == 2:
        return str(TranslationServer.translate("ÁTJUT: %d%%")) % percent
    return str(TranslationServer.translate("MOST: +%d%%")) % (percent*level)

func setup() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _backdrop = UiKit.image_rect(preload("res://assets/menu/menu_key_dusk.png"), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    add_child(_backdrop)
    _shade = ColorRect.new()
    _shade.color = Color(0.05, 0.03, 0.06, 0.66)
    _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_shade)
    _title = UiKit.GoldTitle.new(tr("KOVÁCSMŰHELY"))
    add_child(_title)
    _back = Button.new()
    _back.name = "Back"
    UiKit.style_button(_back)
    UiKit.set_content(_back, preload("res://assets/ui/hud/icon_back.svg"), "", 36, 20)
    add_child(_back)
    _back.pressed.connect(func(): back_pressed.emit())
    _points = _label(self, "Points", 30, UiKit.GOLD)
    _hint = _label(self, "Hint", 18, UiKit.CREAM, UiKit.TEXT)
    _hint.text = tr("Arany liliom: 1 pont · teljesített küldetés: 2 pont\nA napi kihívásban a fejlesztések nem számítanak.")
    for index in range(ITEMS.size()):
        _cards.append(_build_card(index))
    _refund = Button.new()
    _refund.name = "Refund"
    _refund.text = tr("ÚJRAOSZTÁS")
    UiKit.style_button(_refund, 22)
    add_child(_refund)
    _refund.pressed.connect(_give_back)
    _refresh()
    resized.connect(_arrange)
    _arrange()

func _label(where: Control, node_name: String, font_size: int, tint: Color, font: Font = UiKit.STRONG) -> Label:
    var label := Label.new()
    label.name = node_name
    UiKit.style_label(label, font_size, tint, font)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    where.add_child(label)
    return label

func _build_card(index: int) -> Panel:
    var card := Panel.new()
    card.name = "Card%d" % index
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_theme_stylebox_override("panel", UiFrame.make(Color("#451a1f"), Color("#151113"), Color("#c9a45a"), 18, 3))
    card.size = CARD
    add_child(card)
    var icon := UiKit.image_rect(ITEMS[index][2])
    icon.position = Vector2((CARD.x-72.0)*0.5, 18)
    icon.size = Vector2.ONE*72.0
    card.add_child(icon)
    var title := _label(card, "Name", 28, UiKit.GOLD, UiKit.TITLE)
    title.text = tr(ITEMS[index][0])
    title.position = Vector2(8, 96)
    title.size = Vector2(CARD.x-16, 40)
    var what := _label(card, "What", 18, UiKit.CREAM, UiKit.TEXT)
    what.text = tr(ITEMS[index][1])
    what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    what.clip_text = true # Else its height follows the width it had before.
    what.position = Vector2(18, 140)
    what.size = Vector2(CARD.x-36, 54)
    for step in range(Progress.UPGRADE_COSTS.size()):
        var pip := Panel.new()
        pip.name = "Pip%d" % step
        pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pip.position = Vector2(CARD.x*0.5-84.0+step*60.0, 204)
        pip.size = Vector2(48, 18)
        card.add_child(pip)
    var now := _label(card, "Now", 21, Color("#a9e08a"))
    now.position = Vector2(8, 236)
    now.size = Vector2(CARD.x-16, 32)
    var buy := Button.new()
    buy.name = "Buy"
    UiKit.style_button(buy, 18, true)
    var closed := UiFrame.make(Color("#3a3432"), Color("#2a2523"), Color("#8a7a5c"), 14)
    buy.add_theme_stylebox_override("disabled", closed)
    buy.add_theme_color_override("font_disabled_color", Color("#a89b84"))
    buy.position = Vector2(24, CARD.y-92)
    buy.size = Vector2(CARD.x-48, 68)
    card.add_child(buy)
    buy.pressed.connect(_buy.bind(index))
    return card

func _buy(index: int) -> void:
    if Progress.buy(index):
        _refresh()

func _give_back() -> void:
    if not Progress.refund():
        push_error("Unable to save the upgrades")
    _refresh()

func _refresh() -> void:
    var levels := Progress.upgrades()
    var points := Progress.points()
    _points.text = tr("KOVÁCSPONT: %d") % points
    _refund.disabled = levels.max() == 0
    _refund.modulate.a = 0.5 if _refund.disabled else 1.0
    for index in range(_cards.size()):
        var card := _cards[index]
        var level: int = levels[index]
        for step in range(Progress.UPGRADE_COSTS.size()):
            var full := StyleBoxFlat.new()
            full.bg_color = Color("#f3d48b") if step < level else Color("#191315")
            full.border_color = Color("#c9a45a")
            full.set_border_width_all(2)
            full.set_corner_radius_all(6)
            card.get_node("Pip%d" % step).add_theme_stylebox_override("panel", full)
        card.get_node("Now").text = effect(index, level)
        var buy: Button = card.get_node("Buy")
        var maxed := level >= Progress.UPGRADE_COSTS.size()
        buy.disabled = maxed or points < Progress.UPGRADE_COSTS[level]
        buy.text = tr("KÉSZ") if maxed else tr("MEGVESZEM: %d PONT") % Progress.UPGRADE_COSTS[level]

func _arrange() -> void:
    var safe := UiKit.safe_rect(get_viewport())
    var upright := UiKit.is_upright(safe.size)
    _backdrop.position = Vector2.ZERO
    _backdrop.size = size
    _shade.size = size
    var top := safe.position.y+28.0
    _back.position = Vector2(safe.position.x+36, top)
    _back.size = Vector2(64, 64)
    var center := safe.get_center().x
    _title.arrange(Rect2(center-260, top+(78 if upright else -6), 520, 72), 42)
    var head := top+(160.0 if upright else 74.0)
    _points.position = Vector2(center-300, head)
    _points.size = Vector2(600, 40)
    _hint.position = Vector2(center-330, head+42)
    _hint.size = Vector2(660, 52)
    var columns := 2 if upright else 4
    var rows := 4/columns
    var gap := 18.0
    var foot := 62.0+28.0
    var room := Vector2(safe.size.x-48.0, safe.end.y-foot-head-108.0)
    var shrink := minf(1.0, minf((room.x-gap*(columns-1))/(CARD.x*columns), (room.y-gap*(rows-1))/(CARD.y*rows)))
    var card := CARD*shrink
    var origin := Vector2(center-(card.x*columns+gap*(columns-1))*0.5, head+108.0+maxf(0.0, (room.y-card.y*rows-gap*(rows-1))*0.4))
    for index in range(_cards.size()):
        @warning_ignore("integer_division")
        _cards[index].position = origin+Vector2(index%columns, index/columns)*(card+Vector2(gap, gap))
        _cards[index].scale = Vector2.ONE*shrink
    _refund.size = Vector2(300, 62)
    _refund.position = Vector2(center-150, safe.end.y-foot)
