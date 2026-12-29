class_name UiFrame
extends StyleBox

# Crisp, resolution-independent button/card frame: dark rim, vertical
# gradient body and a gold line. Drawn from vectors, so it stays sharp
# on high-density phone screens (a 9-patch bitmap would blur).

@export var top_color := Color("#2c2a2b")
@export var bottom_color := Color("#161516")
@export var line_color := Color("#c9a45a")
@export var line_width := 2
@export var radius := 14
@export var shadow_color := Color(0, 0, 0, 0.42)
@export var shadow_size := 7

static func make(top: Color, bottom: Color, line: Color, corner := 14, width := 2) -> UiFrame:
    var frame := UiFrame.new()
    frame.top_color = top
    frame.bottom_color = bottom
    frame.line_color = line
    frame.radius = corner
    frame.line_width = width
    return frame

func _draw(canvas: RID, rect: Rect2) -> void:
    var rim := StyleBoxFlat.new()
    rim.bg_color = Color("#1a1208")
    rim.set_corner_radius_all(radius + 2)
    rim.shadow_color = shadow_color
    rim.shadow_size = shadow_size
    rim.shadow_offset = Vector2(0, 3)
    rim.draw(canvas, rect.grow(2))
    var points := PackedVector2Array()
    var colors := PackedColorArray()
    var body := rect.grow(-1)
    var corner := minf(radius, minf(body.size.x, body.size.y) * 0.5)
    var centers := [body.position + Vector2(corner, corner), Vector2(body.end.x - corner, body.position.y + corner), body.end - Vector2(corner, corner), Vector2(body.position.x + corner, body.end.y - corner)]
    for side in range(4):
        for step in range(7):
            var angle := PI + side * PI * 0.5 + step * PI / 12.0
            var point: Vector2 = centers[side] + Vector2(cos(angle), sin(angle)) * corner
            points.append(point)
            colors.append(top_color.lerp(bottom_color, clampf((point.y - body.position.y) / maxf(body.size.y, 1.0), 0.0, 1.0)))
    RenderingServer.canvas_item_add_polygon(canvas, points, colors)
    var line := StyleBoxFlat.new()
    line.draw_center = false
    line.border_color = line_color
    line.set_border_width_all(line_width)
    line.set_corner_radius_all(radius)
    line.draw(canvas, rect)

func _get_minimum_size() -> Vector2:
    return Vector2.ZERO
