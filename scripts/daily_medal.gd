extends Control
# The badge of the daily challenge, drawn: a gold disc on a ribbon with a star,
# or its empty dark place while the day is still to be won.

const STAR := preload("res://assets/ui/hud/icon_star.png")
const STAR_EMPTY := preload("res://assets/ui/hud/icon_star_empty.png")

var won := false:
    set(value):
        won = value
        queue_redraw()

func _init() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
    var wide := size.x
    var middle := Vector2(wide * 0.5, wide * 0.44)
    var round_size := wide * 0.4
    for side: float in [-1.0, 1.0]:
        var top := middle + Vector2(side * wide * 0.06, wide * 0.2)
        var foot := middle + Vector2(side * wide * 0.27, wide * 0.56)
        var half := Vector2(wide * 0.1, 0.0)
        var tail := PackedVector2Array([top - half, top + half, foot + half * 0.9, foot + Vector2(0, -wide * 0.07), foot - half * 0.9])
        draw_colored_polygon(tail, Color("#8d1f24") if won else Color("#2a2527"))
        draw_polyline(tail, Color("#d9a24a") if won else Color("#4d4540"), 2.0, true)
    draw_circle(middle, round_size, Color("#7a4d16") if won else Color("#4d4540"), true, -1.0, true)
    draw_circle(middle, round_size * 0.94, Color("#e8b755") if won else Color("#262224"), true, -1.0, true)
    draw_circle(middle, round_size * 0.78, Color("#a86f22") if won else Color("#1b1819"), true, -1.0, true)
    draw_arc(middle, round_size * 0.86, -2.7, -0.5, 24, Color(1, 0.95, 0.75, 0.75) if won else Color(1, 1, 1, 0.08), wide * 0.025, true)
    var star := Vector2.ONE * round_size * 1.35
    draw_texture_rect(STAR if won else STAR_EMPTY, Rect2(middle - star * 0.5, star), false)
