extends Area3D

# Helpers lying on the course: a healing flask, a warding shield, a burning
# blade and winged boots; and what is kept for good: golden lilies and journal
# pages (keepsakes.gd lays those). A painted card for both cameras, or for the
# side view only where there is a model for the other one.

const Figure = preload("res://scripts/figure.gd")
const ART := {
    "heal": preload("res://assets/pickups/heal.webp"),
    "shield": preload("res://assets/pickups/shield.webp"),
    "power": preload("res://assets/pickups/power.webp"),
    "haste": preload("res://assets/pickups/haste.webp"),
    "lily": preload("res://assets/pickups/lily.webp"),
    "page": preload("res://assets/pickups/page.webp"),
}
const GLOW := preload("res://assets/pickups/glow.webp")
const TINT := {"heal": Color("#ff8a7a"), "shield": Color("#7fc4ff"), "power": Color("#ffb347"), "haste": Color("#8dffb0"), "lily": Color("#c9a2ff"), "page": Color("#ffe2a0")}
const SIZE := 1.15
const FLOAT := 1.25 # Chest height: walking through is enough.
const FIRST := 24.0
const STEP := Vector2(34.0, 46.0)

var kind := "heal"
var slot := 0 # Which lily of the stage.
var had := false # Collected on an earlier run: only its shade is left.
var secret := false # Out of a hiding place (secrets.gd).
var taken := false
var upper := false # Lies on the upper way, taken only from up there.
var _age := 0.0
var _icon: Sprite3D
var _halo: Sprite3D
var _figure: Figure

# Spots come from the course seed, so a retry finds them in the same places.
static func scatter(game: Node3D, course: Dictionary, height_at: Callable, end: float) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course.get("seed", 0), end, "pickups"])
    var bag: Array = []
    var z := FIRST+rng.randf_range(0.0, 8.0)
    while z < end-16.0:
        var spot := _clear_spot(course, z)
        if spot < end-12.0:
            if bag.is_empty():
                bag = ["heal", "power", "shield", "haste"]
            var item: Area3D = new()
            item.kind = bag.pop_at(rng.randi_range(0, bag.size()-1))
            item.name = "Pickup%d" % roundi(spot)
            item.position = Vector3(0, float(height_at.call(spot))+FLOAT, spot)
            game.add_child(item)
        # Steps run from the planned place, or every sidestep would thin the row out.
        z = maxf(z+rng.randf_range(STEP.x, STEP.y), spot+STEP.x)

# The next place along the way that is not over a gap, a ditch, a block or a trap.
static func _clear_spot(course: Dictionary, z: float) -> float:
    while true:
        var clear := true
        for gap: Vector2 in course["gaps"]:
            clear = clear and (z < gap.x-1.6 or z > gap.y+1.6)
        for ditch: Vector3 in course["water"]:
            clear = clear and (z < ditch.x-1.6 or z > ditch.y+1.6)
        for block: Array in course["blocks"]:
            clear = clear and absf(z-float(block[2] if block.size() > 2 else block[0])) > 2.4
        for trap in course.get("traps", [])+course.get("spikes", []):
            clear = clear and absf(z-float(trap[1] if trap is Array else trap)) > 3.0
        for part: Dictionary in course.get("gimmicks", []):
            clear = clear and (z < part["z0"]-1.8 or z > part["z1"]+1.8)
        if clear:
            return z
        z += 0.5
    return z

func _ready() -> void:
    add_to_group("keepsakes" if kind in ["lily", "page"] else "secret_prizes" if secret else "upper_pickups" if upper else "pickups")
    var shape := CollisionShape3D.new()
    var ball := SphereShape3D.new()
    ball.radius = 0.8
    shape.shape = ball
    add_child(shape)
    _halo = _card(GLOW, SIZE*1.9, TINT[kind], -1)
    _icon = _card(ART[kind], SIZE, Color.WHITE, 1)
    _age = fposmod(position.z, TAU)
    if Figure.has("pickup_"+kind):
        _icon.layers = 4
        _figure = Figure.make("pickup_"+kind)
        _figure.scale = Vector3.ONE*1.15
        add_child(_figure)
    if had:
        _icon.modulate.a = 0.35
        _follow()
        _halo.visible = false
        return
    body_entered.connect(_on_body_entered)

func _card(art: Texture2D, size: float, tint: Color, order: int) -> Sprite3D:
    var sprite := Sprite3D.new()
    sprite.texture = art
    sprite.pixel_size = size/art.get_height()
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.shaded = false
    sprite.modulate = tint
    sprite.render_priority = order
    sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sprite)
    return sprite

func _process(delta: float) -> void:
    _age += delta
    var lift := sin(_age*2.4)*0.09
    _icon.position.y = lift
    _halo.position.y = lift
    var there := _clear_of_camera()
    _icon.modulate.a = there*(0.35 if had else 1.0)
    _halo.modulate.a = there*(0.85+sin(_age*3.1)*0.15)
    _follow()

# The model does as the card does, and turns about.
func _follow() -> void:
    if _figure:
        _figure.position.y = _icon.position.y
        # Mostly seen from the front: it swings more than it spins.
        _figure.rotation.y = PI+sin(_age*1.5)*0.9
        _figure.visible = _icon.modulate.a > 0.01
        _figure.look(0.0, 0.0, _icon.modulate.a)

# Missed and left behind, it must not float right before the camera behind the hero.
func _clear_of_camera() -> float:
    var camera := get_viewport().get_camera_3d()
    if camera == null or camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
        return 1.0
    return smoothstep(1.6, 3.2, global_position.z-camera.global_position.z)

func _on_body_entered(body: Node3D) -> void:
    if not body.has_method("grant") or body.dead:
        return
    if upper and body.global_position.y < global_position.y-0.7:
        return # A leap from below does not reach it.
    taken = true
    set_deferred("monitoring", false)
    set_process(false)
    body.grant(kind, slot)
    var burst := create_tween().set_parallel()
    burst.tween_property(_icon, "position:y", 1.1, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
    burst.tween_property(_icon, "modulate:a", 0.0, 0.25).set_delay(0.2)
    burst.tween_property(_halo, "scale", Vector3.ONE*2.2, 0.35).set_ease(Tween.EASE_OUT)
    burst.tween_property(_halo, "modulate:a", 0.0, 0.35)
    if _figure:
        burst.tween_method(func(_part: float) -> void: _follow(), 0.0, 1.0, 0.45)
    burst.chain().tween_callback(queue_free)
