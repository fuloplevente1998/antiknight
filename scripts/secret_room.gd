extends Node3D
# The chamber behind a cracked wall of the side view. It stands high above
# the road, out of everything's reach; a short blackout covers the way there.
# In through the left door, past the helper on its plinth, out on the right.

const Art = preload("res://scripts/gimmick_art.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Sound = preload("res://scripts/sound.gd")

const LIFT := {3:1.7, 4:1.4, 5:3.6, 7:3.0, 8:3.0, 9:3.2} # Dark masonry, lit by the torches.
const RISE := 24.0
const HALF := 4.6
const TALL := 3.9
const DOOR := Vector2(1.5, 2.4)
const PLINTH := Vector2(1.3, 0.9) # Length and height.
const IN := -3.1
const OUT := 3.3
const STILL := 0.3 # Standing in the doorway for this long is going in.
const FEET := 0.95

var secrets: Node3D
var spot: Dictionary
var prize: Area3D
var inside := false
var busy := false
var _armed := true
var _stood := 0.0
var _curtain: ColorRect

static func build(owner_node: Node3D, for_spot: Dictionary) -> Node3D:
    var room: Node3D = new()
    room.name = "SecretRoom"
    room.secrets = owner_node
    room.spot = for_spot
    room.position = Vector3(0, float(for_spot["y"])+RISE, for_spot["z"])
    owner_node.add_child(room)
    return room

func _ready() -> void:
    _card(Vector3(3.2,-14,0), Vector2(60,34), Color(0.012,0.011,0.016), false)
    _card(Vector3(2.7,0,0), Vector2(HALF*2.0,TALL), Color(0.5,0.47,0.46))
    _card(Vector3(-0.95,-1.3,0), Vector2(HALF*2.0,1.3), Color(0.33,0.31,0.31))
    var top := _card(Vector3(0.9,0.0,0), Vector2(HALF*2.0,3.7), Color(0.58,0.53,0.48))
    top.rotation = Vector3(-PI*0.5,-PI*0.5,0)
    (top.mesh as QuadMesh).center_offset = Vector3.ZERO
    _card(Vector3(2.62,0,IN-0.1), DOOR, Color(0.03,0.027,0.035), false)
    _card(Vector3(2.62,0,OUT+0.35), DOOR+Vector2(0.2,0.14), Color(0.27,0.2,0.13), false)
    var way_out := _card(Vector3(2.6,0,OUT+0.35), DOOR, Color.WHITE, false)
    way_out.material_override.albedo_texture = _radial([Color(1.0,0.95,0.8), Color(0.98,0.78,0.45), Color(0.5,0.3,0.14)], Vector2i(64,96), Vector2(0.5,0.8))
    _card(Vector3(0.7,0,0.2), PLINTH, Color(0.6,0.55,0.5))
    _card(Vector3(0.68,PLINTH.y-0.2,0.2), Vector2(PLINTH.x+0.2,0.2), Color(0.95,0.88,0.78))
    _card(Vector3(0.68,0,0.2), Vector2(PLINTH.x+0.2,0.14), Color(0.42,0.38,0.35))
    for z: float in [-1.5,1.9]:
        Art.side(self, "torch", Vector3(2.5,1.0,z), 1.5)
        _glow(Vector3(2.45,2.2,z), 3.4, Color(1.0,0.55,0.2,0.5))
    _glow(Vector3(2.3,1.3,OUT+0.35), 3.6, Color(1.0,0.85,0.6,0.35))
    _gloom()
    var body := StaticBody3D.new()
    add_child(body)
    Art.box(body, Vector3(4,1,HALF*2.0+2.0), Vector3(0,-0.5,0))
    Art.box(body, Vector3(4,6,1), Vector3(0,3,-HALF-0.2))
    Art.box(body, Vector3(4,6,1), Vector3(0,3,HALF+0.2))
    Art.box(body, Vector3(4,PLINTH.y,PLINTH.x), Vector3(0,PLINTH.y*0.5,0.2))
    prize = secrets._prize(spot, position+Vector3(0,PLINTH.y+Pickup.FLOAT,0.2))
    var layer := CanvasLayer.new()
    layer.layer = 0
    add_child(layer)
    _curtain = ColorRect.new()
    _curtain.color = Color(0.01,0.01,0.015,0)
    _curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
    _curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _curtain.visible = false
    layer.add_child(_curtain)

func _card(at: Vector3, size: Vector2, shade: Color, painted := true) -> MeshInstance3D:
    if painted:
        shade *= float(LIFT.get(secrets.game.stage_number, 1.0))
        shade.a = 1.0
    var card: MeshInstance3D = secrets._panel(self, at, size, shade, painted)
    return card

func _glow(at: Vector3, size: float, shade: Color) -> void:
    var halo := Sprite3D.new()
    halo.texture = _radial([Color.WHITE, Color(1,1,1,0.4), Color(1,1,1,0)], Vector2i(64,64), Vector2(0.5,0.5))
    halo.pixel_size = size/64.0
    halo.shaded = false
    halo.modulate = shade
    halo.layers = Art.SIDE
    halo.position = at
    halo.rotation.y = -PI*0.5
    add_child(halo)

# The masonry sinks into the dark at its edges instead of ending in a ruled rectangle.
func _gloom() -> void:
    var fade := Gradient.new()
    fade.colors = PackedColorArray([Color(0.012,0.011,0.016,0), Color(0.012,0.011,0.016,0), Color(0.012,0.011,0.016,0.4), Color(0.012,0.011,0.016,1), Color(0.012,0.011,0.016,1), Color(0.012,0.011,0.016,0)])
    fade.offsets = PackedFloat32Array([0.0, 0.5, 0.68, 0.79, 0.86, 1.0])
    var dark := GradientTexture2D.new()
    dark.gradient = fade
    dark.width = 128
    dark.height = 128
    dark.fill = GradientTexture2D.FILL_SQUARE
    dark.fill_from = Vector2(0.5,0.5)
    dark.fill_to = Vector2(1.0,0.5)
    var veil := Sprite3D.new()
    veil.texture = dark
    veil.pixel_size = 1.0/128.0
    veil.shaded = false
    veil.layers = Art.SIDE
    veil.position = Vector3(-1.1,(TALL-1.3)*0.5,0)
    veil.rotation.y = -PI*0.5
    veil.scale = Vector3(HALF*2.5,(TALL+1.3)*1.25,1)
    add_child(veil)

func _radial(shades: Array, size: Vector2i, from: Vector2) -> Texture2D:
    var fade := Gradient.new()
    fade.colors = PackedColorArray(shades)
    fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
    var light := GradientTexture2D.new()
    light.gradient = fade
    light.width = size.x
    light.height = size.y
    light.fill = GradientTexture2D.FILL_RADIAL
    light.fill_from = from
    light.fill_to = Vector2(0.5, 0.0)
    return light

func empty() -> bool:
    return not is_instance_valid(prize) or prize.taken

func _physics_process(delta: float) -> void:
    var game: Node3D = secrets.game
    if game.ended or busy:
        return
    var hero: CharacterBody3D = game.player
    if inside:
        if hero.global_position.z > float(spot["z"])+OUT:
            _pass(false)
        return
    var near: bool = game.side_view and hero.is_on_floor() and absf(hero.global_position.z-float(spot["z"])) < 0.75 and absf(hero.global_position.y-float(spot["y"])) < 1.6
    if not near:
        _armed = true
    _stood = _stood+delta if near and _armed and absf(hero.velocity.z) < 0.3 and not empty() and not _foe_near(hero) else 0.0
    if _stood > STILL:
        _pass(true)

func _foe_near(hero: Node3D) -> bool:
    return get_tree().get_nodes_in_group("enemies").any(func(foe: Node3D) -> bool:
        return foe.global_position.distance_to(hero.global_position) < 3.5)

func _pass(going_in: bool) -> void:
    busy = true
    _stood = 0.0
    Sound.play("block", -8.0, 0.55)
    _curtain.visible = true
    var fade := create_tween()
    fade.tween_property(_curtain, "color:a", 1.0, 0.16)
    fade.tween_callback(_move.bind(going_in))
    fade.tween_interval(0.06)
    fade.tween_property(_curtain, "color:a", 0.0, 0.2)
    fade.tween_callback(_curtain.set.bind("visible", false))

func _move(going_in: bool) -> void:
    var game: Node3D = secrets.game
    var hero: CharacterBody3D = game.player
    inside = going_in
    _armed = false
    busy = false
    game.room_floor = position.y if going_in else -INF
    hero.global_position = position+Vector3(0,FEET,IN) if going_in else Vector3(0,float(spot["y"])+FEET,spot["z"])
    hero.velocity = Vector3.ZERO
    hero.reset_physics_interpolation()
    hero.get_node("CameraPivot").set_view(true)
    if going_in:
        if not spot.get("seen", false):
            spot["seen"] = true
            secrets.found(spot)
    elif empty():
        spot["hollow"].material_override.albedo_color = Color(0.035,0.03,0.05)
        spot["light"].visible = false
