extends Node3D
# The modelled shape of a foe, a captain, a helper or a thing of the road, for
# the view from behind. The side view keeps its painted cards: what is here is
# on layer 2, which that camera leaves out.
# Two-legged figures have a skeleton and five clips; animals have loose parts.
# Models come in through tools/import_figures.py.
const Stride = preload("res://scripts/stride.gd")
const FOLDER := "res://assets/figures/"
const LAYER := 2
# The part of the attack clip at which the blow lands or the shot leaves.
const LANDS := {
    "captain_01":0.444, "captain_02":0.478, "captain_03":0.59, "captain_04":0.56, "captain_05":0.517,
    "captain_06":0.512, "captain_07":0.51, "captain_08":0.43, "captain_09":0.546, "captain_10":0.476,
    "captain_11":0.691, "captain_12":0.61, "captain_13":0.552, "captain_14":0.648, "captain_15":0.497,
    "foe_halberdier":0.454, "foe_trapper":0.65, "foe_thrower":0.66, "foe_froster":0.462, "foe_smith":0.498,
    "foe_reaper":0.571, "foe_bones":0.396, "foe_shade":0.553, "foe_wolfman":0.463, "foe_tower":0.482,
    "foe_raider":0.464, "foe_duelist":0.552, "foe_miner":0.558, "foe_blowgun":0.63, "foe_winged":0.547,
}
const BLENDS := 0.1

var id := ""
var animation: AnimationPlayer
var stride: SkeletonModifier3D
var model: Node3D
var _kit: Kit
var _meshes: Array[MeshInstance3D] = []
var _solid := true
var _at := 0.0 # Seconds into the clip that is led by hand.
var _gap := 0.0 # Until the next blow of a row, 0 for the last.
var _since := 0.0 # Since the last blow.
var _hurt := -1.0 # Seconds into the flinch, negative when there is none.
var _flashed := 0.0
var _parts := {} # Of an animal, by name.
var _said := {} # What the shader was last told.

static var _kits := {} # id -> WeakRef of the kit's holder: gone with the stage.

static func has(which: String) -> bool:
    return ResourceLoader.exists(FOLDER+which+".glb")

# The shape and its two skins. Whoever wants the figure later keeps this.
class Kit extends RefCounted:
    var scene: PackedScene
    var solid: ShaderMaterial
    var fading: ShaderMaterial

static func kit(which: String) -> Kit:
    var held: WeakRef = _kits.get(which)
    if held and held.get_ref():
        return held.get_ref()
    if not has(which):
        return null
    var made := Kit.new()
    made.scene = load(FOLDER+which+".glb")
    made.solid = ShaderMaterial.new()
    made.solid.shader = preload("res://assets/materials/figure.gdshader")
    made.solid.set_shader_parameter("colour", load(FOLDER+which+".webp"))
    made.solid.set_shader_parameter("surface", load(FOLDER+which+"_surface.webp"))
    made.fading = made.solid.duplicate()
    made.fading.shader = preload("res://assets/materials/figure_fade.gdshader")
    _kits[which] = weakref(made)
    return made

# Faces +Z, like the bodies that carry it; the origin is between the soles.
static func make(which: String, shade := Color.WHITE) -> Node3D:
    var parts := kit(which)
    if parts == null:
        return null
    var figure: Node3D = load("res://scripts/figure.gd").new()
    figure.name = "Figure"
    figure.id = which
    figure._kit = parts
    # Its parts turn every frame, its body is carried smoothly all the same.
    figure.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    figure.model = parts.scene.instantiate()
    figure.model.rotation.y = PI
    figure.add_child(figure.model)
    for mesh: MeshInstance3D in figure.model.find_children("*", "MeshInstance3D", true, false):
        mesh.layers = LAYER
        mesh.material_override = parts.solid
        figure._meshes.append(mesh)
    figure.tell("shade", Vector3(shade.r, shade.g, shade.b))
    figure.animation = figure.model.find_child("AnimationPlayer", true, false)
    if figure.animation:
        for clip: String in ["idle", "walk"]:
            figure.animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
        figure.animation.play("idle")
        figure.stride = Stride.attach(figure.model, figure.animation, "walk")
    return figure

func part(which: String) -> Node3D:
    return model.find_child(which, true, false) as Node3D

func tell(what: String, value: Variant) -> void:
    if _said.get(what) == value:
        return
    _said[what] = value
    for mesh in _meshes:
        mesh.set_instance_shader_parameter(what, value)

func look(glow: float, flash: float, fade: float) -> void:
    tell("glow", glow)
    tell("flash", flash)
    tell("fade", fade)
    if (fade >= 1.0) != _solid:
        _solid = fade >= 1.0
        for mesh in _meshes:
            mesh.material_override = _kit.solid if _solid else _kit.fading
    if flash > _flashed+0.3:
        _hurt = 0.0
    _flashed = flash

# Out of sight it costs nothing.
func rest(asleep: bool) -> void:
    visible = not asleep
    if animation:
        animation.active = not asleep
        if stride:
            stride.active = not asleep

# The blow lands now; `gap` seconds later the next one of the row does.
func strike(gap := 0.0) -> void:
    _since = 0.0
    _gap = gap
    _at = _ready_at()

func _ready_at() -> float:
    return maxf(0.0, LANDS.get(id, 0.5)*animation.get_animation("attack").length-0.03)

# `doing`: wind (`part_of` runs from 0 to 1), blow, charge, heap, dead or "".
func act(doing: String, part_of: float, body: CharacterBody3D, delta: float) -> void:
    var flat := Vector2(body.velocity.x, body.velocity.z).length()
    var moving := flat > 0.2 and doing not in ["heap", "dead"]
    if stride:
        stride.drive(body.velocity if doing not in ["heap", "dead"] else Vector3.ZERO, self, body.is_on_floor(), body.get_floor_normal() if body.is_on_floor() else Vector3.UP, delta)
    _since += delta
    if _hurt >= 0.0:
        _hurt += delta
        if _hurt > animation.get_animation("hit").length:
            _hurt = -1.0
    match doing:
        "wind":
            _lead("attack", part_of*_ready_at())
            _since = INF
        "charge":
            _lead("attack", _ready_at()*0.9)
        "blow":
            if _gap > 0.0:
                # Back the way it came, for the next one.
                var turn := _gap*0.45
                _at = _ready_at()+(_since if _since < turn else maxf(0.0, _gap-_since)*turn/(_gap-turn))
            else:
                _at += delta
            _lead("attack", _at)
        "heap":
            _lead("death", part_of)
        "dead":
            if animation.current_animation != "death":
                _at = 0.0
            _at += delta*1.3
            _lead("death", _at)
        _:
            if _since < 1.2 and _at < animation.get_animation("attack").length and not moving:
                _at += delta # Follows the blow through.
                _lead("attack", _at)
            elif _hurt >= 0.0:
                _lead("hit", _hurt)
            else:
                _go(moving)

func _lead(clip: String, at: float) -> void:
    if animation.current_animation != clip or animation.speed_scale != 1.0:
        animation.speed_scale = 1.0
        animation.play(clip, BLENDS, 0.0)
    animation.seek(minf(at, animation.get_animation(clip).length-0.001))

func _go(moving: bool) -> void:
    var clip := "walk" if moving else "idle"
    var length := animation.get_animation(clip).length
    if animation.current_animation != clip:
        animation.play(clip, 0.12)
        if stride and moving:
            animation.seek(stride.clip_time(length))
    animation.speed_scale = stride.cadence()*length if stride and moving else 1.0

# --- Animals: no bones, their parts are turned here ---------------------------

# `beat` is the running phase, `pace` how much of it shows.
func gallop(beat: float, pace: float, head: float) -> void:
    for leg: String in ["Leg_FL", "Leg_FR", "Leg_BL", "Leg_BR"]:
        # Front and hind pairs almost together: a gallop.
        var shift := (0.0 if leg[4] == "F" else PI*0.8)+(0.0 if leg[5] == "L" else 0.6)
        _turn_part(leg, Vector3(sin(beat+shift)*0.62*pace, 0, 0))
    _turn_part("Head", Vector3(head+sin(beat*2.0)*0.05*pace, 0, 0))
    _turn_part("Tail", Vector3(0, sin(beat*0.7)*0.3, 0))
    model.position.y = absf(sin(beat))*0.07*pace
    model.rotation.x = sin(beat+0.6)*0.07*pace

# `lift` is the wings' angle above the body, in radians.
func flap(lift: float) -> void:
    _turn_part("Wing_L", Vector3(0, 0, lift))
    _turn_part("Wing_R", Vector3(0, 0, -lift))

func _turn_part(which: String, to: Vector3) -> void:
    var found: Node3D = _parts.get(which)
    if found == null:
        found = part(which)
        if found == null:
            return
        _parts[which] = found
    found.rotation = to
