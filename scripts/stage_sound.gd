extends Node
# Listens to a running stage and gives it its sounds. It only watches: nothing
# in the game depends on it.

const Sound = preload("res://scripts/sound.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
# Music, air and ground of the fifteen stages.
const STAGES := [
    ["castle", "birds", "stone"], ["castle", "birds", "stone"], ["journey", "wind", "stone"],
    ["deep", "wind", "snow"], ["battle", "fire", "stone"], ["journey", "wind", "grass"],
    ["deep", "cave", "stone"], ["journey", "wind", "stone"], ["deep", "night", "grass"],
    ["battle", "wind", "stone"],
    ["journey", "wind", "stone"], ["castle", "wind", "stone"], ["deep", "cave", "stone"],
    ["deep", "night", "grass"], ["battle", "wind", "stone"],
]
const EAR := 13.0 # Metres at which a trap or a guard falls silent.
const STEP := 1.25 # Metres between two footfalls.
const JUMP_SPEED := 4.0

const BIG := ["brute", "captain", "thrower", "smith", "tower", "froster"]
const SHOOTERS := ["archer", "trapper", "thrower", "blowgun", "wisp"]

var game: Node3D
var player: CharacterBody3D
var ground := "stone"
var saw: AudioStreamPlayer
var _known := {} # Last seen state of guards, traps and shots, by instance id.
var _walked := 0.0
var _airborne := false
var _fall := 0.0
var _flag := Vector3.ZERO
var _over := false

func _ready() -> void:
    name = "StageSound"
    game = get_parent()
    player = game.player
    var setup: Array = STAGES[game.stage_number-1]
    Sound.music(setup[0])
    Sound.air(setup[1])
    ground = setup[2]
    _flag = game.checkpoint_position
    _airborne = not player.is_on_floor()
    player.attack_performed.connect(func(): Sound.play("swing", -3.0))
    player.damage_taken.connect(_on_player_damage)
    player.keepsake_found.connect(func(_kind: String, _slot: int): Sound.play("star", -3.0))
    player.boon_gained.connect(func(kind: String): Sound.play(kind if kind in Sound.EFFECTS else "star", -3.0))
    var lava := bool(game.on_side_course()) and StageGenerator.SideWorldStage.is_lava(game.stage_number)
    for area: Area3D in get_tree().get_nodes_in_group("side_liquid"):
        area.body_entered.connect(func(body: Node3D):
            if body == player and not game.ended:
                Sound.play("sizzle" if lava else "splash")
        )
    # The whirr of the nearest blade. It hangs here, so a pause stops it.
    saw = AudioStreamPlayer.new()
    var whirr: AudioStreamOggVorbis = load("res://assets/audio/air/saw.ogg")
    whirr.loop = true
    saw.stream = whirr
    saw.volume_db = Sound.SILENT_DB
    add_child(saw)
    saw.bus = "Effects"

func _physics_process(delta: float) -> void:
    if game.ended:
        if not _over:
            _over = true
            saw.stop()
            Sound.finish(not player.dead)
        return
    _follow_hero(delta)
    _follow_guards()
    _follow_traps(delta)

func _follow_hero(delta: float) -> void:
    if game.checkpoint_position != _flag:
        _flag = game.checkpoint_position
        Sound.play("checkpoint", -2.0)
    if not player.is_on_floor():
        if not _airborne and player.velocity.y > JUMP_SPEED:
            Sound.play("jump", -4.0)
        _airborne = true
        _fall = player.velocity.y
        return
    if _airborne:
        _airborne = false
        _walked = 0.0
        if _fall < -JUMP_SPEED:
            Sound.play("land", -4.0)
    _walked += Vector2(player.velocity.x, player.velocity.z).length()*delta
    if _walked > STEP:
        _walked = 0.0
        Sound.play("step_"+ground, -9.0)

func _follow_guards() -> void:
    for guard in get_tree().get_nodes_in_group("enemies"):
        var id: int = guard.get_instance_id()
        var winding: bool = guard.attack_marker != null and guard.attack_marker.visible
        if not _known.has(id):
            _known[id] = [guard.hp, winding]
            var big: bool = guard.archetype in BIG
            guard.defeated.connect(func(): Sound.play("foe_down", 0.0, 0.8 if big else 1.0))
            guard.defeated.connect(func(): Sound.play("hit", -2.0))
            continue
        var before: Array = _known[id]
        if guard.hp < before[0]:
            Sound.play("hit", -1.0)
        # Who shoots or throws is heard by the shot, the others by the blade.
        if before[1] and not winding and guard.archetype not in SHOOTERS:
            Sound.play("swing", _volume(guard, -5.0), 0.78)
        before[0] = guard.hp
        before[1] = winding
    for shot in get_tree().get_nodes_in_group("projectiles"):
        if not _known.has(shot.get_instance_id()):
            _known[shot.get_instance_id()] = true
            Sound.play("arrow", _volume(shot, -3.0))

func _follow_traps(delta: float) -> void:
    var whirr := Sound.SILENT_DB
    for trap in get_tree().get_nodes_in_group("hazards"):
        if trap.kind == "saw":
            whirr = maxf(whirr, _volume(trap, -9.0))
            continue
        var id: int = trap.get_instance_id()
        if trap.active and not _known.get(id, true):
            Sound.play("flame" if trap.kind == "fire" else "spikes", _volume(trap, -6.0))
        _known[id] = trap.active
    if whirr > Sound.SILENT_DB and not saw.playing and not Sound.silent:
        saw.play()
    elif whirr <= Sound.SILENT_DB and saw.playing and saw.volume_db <= Sound.SILENT_DB+1.0:
        saw.stop()
    saw.volume_db = move_toward(saw.volume_db, whirr, 90.0*delta)

# Quieter with every metre, silent from EAR on.
func _volume(source: Node3D, loudest: float) -> float:
    var far := source.global_position.distance_to(player.global_position)
    return loudest-far*1.3 if far < EAR else Sound.SILENT_DB

func _on_player_damage(amount: int, blocked: bool) -> void:
    if blocked:
        Sound.play("block", -2.0)
    elif amount > 0:
        Sound.play("hurt")
