extends Node3D
# The ground before every stage's end: a captain (captain.gd), one thing the
# hero can turn against him, and a portcullis that stays shut while he stands.
const Captain = preload("res://scripts/captain.gd")
const Arena = preload("res://scripts/captain_arena.gd")
const Art = preload("res://scripts/gimmick_art.gd")
const Secrets = preload("res://scripts/secrets.gd")
const Sound = preload("res://scripts/sound.gd")
const BEFORE := 4.5 # Metres before the end.
const POST := 0.75
const TALL := 3.05
const WIDE := 3.0 # Of the opening in the side view.
const LINTEL := 0.8
const DROP_AT := 27.0 # The last gate falls shut behind his back.
const PROPS := {1:"barrel", 2:"cauldron", 3:"barrel", 4:"cauldron", 5:"cauldron", 6:"barrel", 7:"chandelier", 8:"barrel", 9:"cauldron", 10:"chandelier",
    11:"barrel", 12:"barrel", 13:"chandelier", 14:"cauldron", 15:"chandelier"}

var game: Node3D
var end := 0.0
var captains := []
var open := false
var arena: Node3D
var _shape: CollisionShape3D
var _cards := []
var _slide: Tween

# How far before the end the captain stands.
static func post(number: int) -> float:
    return {1:10.5, 10:18.0}.get(number, 13.0)

static func build(host: Node3D, number: int, finish: float, ground: float) -> Node3D:
    var root: Node3D = new()
    root.name = "CaptainGate"
    root.game = host
    root.end = finish
    root.position = Vector3(0, ground, finish-BEFORE)
    Art.use(number)
    host.add_child(root)
    root._raise_walls()
    var stand := finish-post(number)
    root._post(Captain.make(number, Vector3(0, ground+1.0, stand)))
    if number == 10:
        root._post(Captain.make(number, Vector3(0, ground+1.0, stand+6.0), true))
        root._lift(true, 0.0)
    root.arena = Arena.build(root, PROPS[number], stand, ground)
    return root

func _post(captain: CharacterBody3D) -> void:
    captains.append(captain)
    game.add_child(captain)
    captain.defeated.connect(_on_defeated)

func standing() -> int:
    return captains.filter(func(captain) -> bool: return is_instance_valid(captain) and not captain.dead).size()

func _on_defeated() -> void:
    if standing() == 0:
        _lift(true, 1.1)
        Sound.play("block", -2.0, 0.55)

func _raise_walls() -> void:
    var body := StaticBody3D.new()
    body.name = "Gate"
    add_child(body)
    # Higher than any jump from the upper way.
    _shape = Art.box(body, Vector3(6.0, 14.0, 2.4), Vector3(0, 7.0, 0))
    var half := WIDE*0.5
    _cards.append(Art.side(self, "grate", Vector3(0.9,0,0), TALL, WIDE))
    for z: float in [-half-POST*0.5, half+POST*0.5]:
        _stone(Vector3(0.8, -0.05, z), Vector2(POST, TALL+0.1), true)
    _stone(Vector3(0.75, TALL, 0), Vector2(WIDE+POST*2.0+0.3, LINTEL), true)
    for x: float in [-1.0, 1.0]:
        _cards.append(Art.scene(self, "grate", Vector3(x*1.32,0,0), TALL, 2.64, x > 0.0))
        _stone(Vector3(x*(2.64+POST*0.5), -0.6, -0.15), Vector2(POST, TALL+0.65), false)
    _stone(Vector3(0, TALL, -0.2), Vector2(5.28+POST*2.0+0.3, LINTEL), false)
    for card: MeshInstance3D in _cards:
        card.set_instance_shader_parameter("floor_y", position.y-0.02)
        card.set_instance_shader_parameter("roof_y", position.y+TALL+LINTEL*0.5)

func _stone(at: Vector3, size: Vector2, side: bool) -> void:
    var mat: StandardMaterial3D = Secrets.panel_skin(true).duplicate()
    mat.albedo_color = Color(0.86,0.86,0.88)
    var span := Art.wall_span(mat.albedo_texture)
    mat.uv1_scale = Vector3(size.x/span.x, size.y/span.y, 1)
    mat.uv1_offset = Vector3(at.z*0.21+at.x*0.13, at.y*0.1, 0)
    var mesh := QuadMesh.new()
    mesh.size = size
    mesh.center_offset = Vector3(0, size.y*0.5, 0)
    var card := MeshInstance3D.new()
    card.mesh = mesh
    card.material_override = mat
    card.layers = Art.SIDE if side else Art.SCENE
    card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    card.position = at
    card.rotation.y = -PI*0.5 if side else PI
    add_child(card)

func _lift(up: bool, time: float) -> void:
    open = up
    _shape.set_deferred("disabled", up)
    if _slide:
        _slide.kill()
    var to := TALL*0.93 if up else 0.0
    if time <= 0.0:
        for card: Node3D in _cards:
            card.position.y = to
        return
    _slide = create_tween().set_parallel(true)
    for card: Node3D in _cards:
        _slide.tween_property(card, "position:y", to, time).set_trans(Tween.TRANS_SINE if up else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN_OUT if up else Tween.EASE_OUT)

func _physics_process(_delta: float) -> void:
    if open and standing() > 0 and game.player.global_position.z > end-DROP_AT:
        _lift(false, 0.6)
        Sound.play("hit_3", -1.0, 0.6)
