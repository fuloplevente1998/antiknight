class_name UiKit
extends RefCounted

# One look for the title, the stage select and the in-game HUD.

const TEXT := preload("res://assets/fonts/ui_text.tres")
const STRONG := preload("res://assets/fonts/ui_strong.tres")
const TITLE := preload("res://assets/fonts/ui_title.tres")
const CREAM := Color("#f6ecd6")
const GOLD := Color("#f3d48b")
const TITLE_SHADER := preload("res://assets/ui/gold_text.gdshader")

static func safe_rect(viewport: Viewport) -> Rect2:
    var viewport_size := viewport.get_visible_rect().size
    var area := Rect2(Vector2.ZERO, viewport_size)
    if OS.has_feature("android"):
        var safe := DisplayServer.get_display_safe_area()
        var window_size := Vector2(DisplayServer.window_get_size())
        if safe.size.x > 0 and safe.size.y > 0 and window_size.x > 0 and window_size.y > 0:
            var factor := viewport_size / window_size
            area = area.intersection(Rect2(Vector2(safe.position) * factor, Vector2(safe.size) * factor))
    return area

# The canvas is 1280x720 lying down and 720x1280 upright, so that buttons keep
# their size in the hand whichever way the phone is held.
static func fit_canvas(window: Window) -> void:
    var upright := window.size.y > window.size.x
    var base := Vector2i(720, 1280) if upright else Vector2i(1280, 720)
    if window.content_scale_size != base:
        window.content_scale_size = base

static func is_upright(area: Vector2) -> bool:
    return area.y > area.x

static func style_label(label: Label, font_size: int, tint := CREAM, font: Font = STRONG) -> void:
    label.add_theme_font_override("font", font)
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", tint)
    label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
    label.add_theme_constant_override("shadow_offset_x", 0)
    label.add_theme_constant_override("shadow_offset_y", 2)
    label.add_theme_constant_override("shadow_outline_size", 6)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE

# What the difficulty button says: the level and what it brings.
static func difficulty_text(level: int) -> String:
    return str([TranslationServer.translate("NEHÉZSÉG: KÖNNYŰ\nrövid pálya"), TranslationServer.translate("NEHÉZSÉG: NORMÁL\nhosszabb, több ellenfél"), TranslationServer.translate("NEHÉZSÉG: NEHÉZ\na leghosszabb, sok ellenfél")][level])

# Shown on the difficulty button when the next level is still closed.
static func locked_text(level: int) -> String:
    return str([TranslationServer.translate("ZÁROLVA: NORMÁL\nelőbb vidd végig: KÖNNYŰ"), TranslationServer.translate("ZÁROLVA: NEHÉZ\nelőbb vidd végig: NORMÁL")][clampi(level, 1, 2)-1])

static func style_button(button: Button, font_size := 20, primary := false, corner := 14) -> void:
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_override("font", TITLE if primary else STRONG)
    button.add_theme_font_size_override("font_size", font_size)
    for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(state, CREAM)
    var normal: UiFrame
    var pressed: UiFrame
    if primary:
        normal = UiFrame.make(Color("#c8232f"), Color("#7d0f1b"), Color("#f0cb74"), corner)
        pressed = UiFrame.make(Color("#8f1621"), Color("#5c0a13"), Color("#ffe9ad"), corner)
    else:
        normal = UiFrame.make(Color(0.173, 0.165, 0.169, 0.95), Color(0.086, 0.082, 0.086, 0.96), Color("#c9a45a"), corner)
        pressed = UiFrame.make(Color("#4a2a2c"), Color("#2c1618"), Color("#ffe9ad"), corner)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", normal)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("hover_pressed", pressed)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

# Icon and caption as one centred (or left-aligned) group; the button's own
# text would drift off centre next to an icon.
static func set_content(button: Button, icon: Texture2D, caption: String, icon_size: float, font_size: int, left_padding := -1.0) -> void:
    button.text = ""
    var row := button.get_node_or_null("Content") as HBoxContainer
    if row == null:
        row = HBoxContainer.new()
        row.name = "Content"
        row.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        row.add_theme_constant_override("separation", 12)
        button.add_child(row)
    for child in row.get_children():
        row.remove_child(child)
        child.free()
    row.alignment = BoxContainer.ALIGNMENT_CENTER if left_padding < 0.0 else BoxContainer.ALIGNMENT_BEGIN
    row.offset_left = maxf(left_padding, 0.0)
    if icon != null:
        var image := image_rect(icon)
        image.custom_minimum_size = Vector2(icon_size, icon_size)
        row.add_child(image)
    if caption != "":
        var label := Label.new()
        label.text = caption
        style_label(label, font_size)
        label.size_flags_vertical = Control.SIZE_EXPAND_FILL
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        row.add_child(label)

static func image_rect(texture: Texture2D, stretch := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
    var image := TextureRect.new()
    image.texture = texture
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = stretch
    image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return image

# Gold display title: a dark copy underneath gives the depth, the shader
# paints the vertical gradient on the glyphs.
class GoldTitle extends Control:
    var back := Label.new()
    var front := Label.new()

    func _init(value: String) -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        for label: Label in [back, front]:
            label.text = value
            label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            label.mouse_filter = Control.MOUSE_FILTER_IGNORE
            label.add_theme_font_override("font", TITLE)
            add_child(label)
        back.add_theme_color_override("font_color", Color("#4a1a08"))
        back.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
        back.add_theme_constant_override("shadow_offset_y", 5)
        back.add_theme_constant_override("shadow_offset_x", 0)
        back.add_theme_constant_override("shadow_outline_size", 14)
        var gold := ShaderMaterial.new()
        gold.shader = TITLE_SHADER
        front.material = gold

    func arrange(area: Rect2, font_size: int) -> void:
        position = area.position
        size = area.size
        # A longer translation shrinks instead of spilling out.
        var wide := TITLE.get_string_size(front.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
        if wide > area.size.x:
            font_size = int(font_size * area.size.x / wide)
        for label: Label in [back, front]:
            label.add_theme_font_size_override("font_size", font_size)
            label.position = Vector2(0, 3) if label == back else Vector2.ZERO
            label.size = area.size
        front.material.set_shader_parameter("middle", area.size.y * 0.5)
        front.material.set_shader_parameter("span", float(font_size) * 0.8)
