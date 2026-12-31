extends HBoxContainer

# What the hero is carrying right now: shield hits and running timers.

const Pickup := preload("res://scripts/pickup.gd")

var player: Node
var _chips := {}

static func make(hero: Node) -> HBoxContainer:
    var bar: HBoxContainer = new()
    bar.player = hero
    bar.name = "BoonBar"
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_theme_constant_override("separation", 16)
    for kind: String in ["shield", "power", "haste"]:
        var chip := HBoxContainer.new()
        chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        chip.add_theme_constant_override("separation", 5)
        var icon := TextureRect.new()
        icon.texture = Pickup.ART[kind]
        icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icon.custom_minimum_size = Vector2(40, 40)
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        chip.add_child(icon)
        var label := Label.new()
        UiKit.style_label(label, 22, UiKit.CREAM)
        chip.add_child(label)
        chip.visible = false
        bar.add_child(chip)
        bar._chips[kind] = chip
    return bar

func _process(_delta: float) -> void:
    _show("shield", player.shield_hits, "×%d")
    _show("power", ceili(player.power_time), tr("%d mp"))
    _show("haste", ceili(player.haste_time), tr("%d mp"))

func _show(kind: String, left: int, pattern: String) -> void:
    var chip: Control = _chips[kind]
    chip.visible = left > 0
    if left > 0:
        (chip.get_child(1) as Label).text = pattern % left
