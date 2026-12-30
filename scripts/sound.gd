extends Node
# All sound of the game. One node under the root plays it, so music carries on
# across scene changes. The files are made by tools/build_sounds.py.
#   Sound.music("castle")   Sound.air("birds")   Sound.play("hit")

const Progress = preload("res://scripts/progress.gd")
const MUSIC_DB := -9.0
const AIR_DB := -9.0
const SILENT_DB := -60.0
const VOICES := 10
const REPEAT := 0.045 # Seconds before the same effect may sound again.
const EFFECTS := [
    "step_stone_1", "step_stone_2", "step_stone_3", "step_grass_1", "step_grass_2", "step_grass_3",
    "step_snow_1", "step_snow_2", "step_snow_3", "swing_1", "swing_2", "swing_3", "hit_1", "hit_2", "hit_3",
    "jump", "land", "block", "hurt", "foe_down", "heal", "shield", "power", "haste", "checkpoint", "star",
    "click", "arrow", "spikes", "flame", "splash", "sizzle",
]

# Without a sound card (test runs) nothing is started: voices still sounding
# when the engine quits are reported as leaks.
static var silent := AudioServer.get_driver_name() == "Dummy"
static var _node: Node

var music_name := ""
var air_name := ""
var _music: AudioStreamPlayer
var _air: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _effects := {}
var _last := {} # When each effect sounded last, in seconds.

# The player node; it joins the tree at the end of the frame that first needs it.
static func here() -> Node:
    if not is_instance_valid(_node):
        _node = new()
        _node.name = "Sound"
        (Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_node)
    return _node

static func music(track: String) -> void:
    here()._change_music(track)

static func air(track: String) -> void:
    here()._change_air(track)

# `name` may stand for a family: "hit" plays one of hit_1, hit_2, hit_3.
static func play(effect: String, volume_db := 0.0, pitch := 1.0) -> void:
    here()._play(effect, volume_db, pitch)

# Won or lost: the loop makes way for a short closing tune.
static func finish(won: bool) -> void:
    here()._change_music("won" if won else "lost", false)

static func enabled() -> bool:
    return Progress.sound()

static func set_enabled(on: bool) -> void:
    if not Progress.set_sound(on):
        push_error("Unable to save the sound setting")
    here()
    AudioServer.set_bus_mute(0, not on)

func _init() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if AudioServer.get_bus_index("Effects") < 0:
        for bus: String in ["Music", "Effects"]:
            AudioServer.add_bus()
            AudioServer.set_bus_name(AudioServer.bus_count-1, bus)
            AudioServer.set_bus_send(AudioServer.bus_count-1, "Master")
        AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
    AudioServer.set_bus_mute(0, not enabled())
    for effect: String in EFFECTS:
        _effects[effect] = load("res://assets/audio/effects/%s.wav" % effect)
    _music = _player("Music")
    _air = _player("Music")
    for i in range(VOICES):
        _voices.append(_player("Effects"))

func _ready() -> void:
    # Asked for before this node was in the tree.
    for player: AudioStreamPlayer in [_music, _air]:
        _start(player)
    get_tree().node_added.connect(_on_node_added)
    for button in get_tree().root.find_children("*", "BaseButton", true, false):
        _on_node_added(button)

func _player(bus: String) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.bus = bus
    add_child(player)
    return player

func _change_music(track: String, loop := true) -> void:
    if track == music_name:
        return
    music_name = track
    _swap(_music, "music", track, loop, MUSIC_DB if loop else MUSIC_DB+4.0)

func _change_air(track: String) -> void:
    if track == air_name:
        return
    air_name = track
    _swap(_air, "air", track, true, AIR_DB)

func _swap(player: AudioStreamPlayer, folder: String, track: String, loop: bool, volume_db: float) -> void:
    player.stop()
    player.stream = null
    if track == "":
        return
    var stream: AudioStreamOggVorbis = load("res://assets/audio/%s/%s.ogg" % [folder, track])
    stream.loop = loop
    player.stream = stream
    player.volume_db = volume_db
    _start(player)

func _start(player: AudioStreamPlayer) -> void:
    if is_inside_tree() and player.stream != null and not silent:
        player.play()

func stop_all() -> void:
    for player: AudioStreamPlayer in [_music, _air]+_voices:
        player.stop()

func _play(effect: String, volume_db: float, pitch: float) -> void:
    if not is_inside_tree() or volume_db <= SILENT_DB:
        return
    var now := Time.get_ticks_msec()*0.001
    if now-_last.get(effect, -1.0) < REPEAT:
        return
    _last[effect] = now
    var stream: AudioStream = _effects.get(effect)
    if stream == null:
        stream = _effects["%s_%d" % [effect, randi_range(1, 3)]]
        pitch *= randf_range(0.95, 1.06)
    # A free voice, or the one that has been sounding the longest.
    var voice := _voices[_next]
    for i in range(VOICES):
        if not _voices[(_next+i) % VOICES].playing:
            voice = _voices[(_next+i) % VOICES]
            break
    _next = (_voices.find(voice)+1) % VOICES
    voice.stream = stream
    voice.volume_db = volume_db
    voice.pitch_scale = pitch
    _start(voice)

# Every button of the menus clicks; the fighting controls make their own noise.
func _on_node_added(node: Node) -> void:
    var button := node as BaseButton
    if button == null or button.get_parent().name == "Actions":
        return
    if not button.button_down.is_connected(_click):
        button.button_down.connect(_click)

func _click() -> void:
    _play("click", -4.0, 1.0)
