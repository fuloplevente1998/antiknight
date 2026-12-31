extends SceneTree
# Every sound file is there, every stage has its music, and what happens on a
# stage is heard. The switch is saved with the progress.

const Progress = preload("res://scripts/progress.gd")
const Sound = preload("res://scripts/sound.gd")
const StageSound = preload("res://scripts/stage_sound.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    var before := FileAccess.get_file_as_string(Progress.SAVE_PATH)
    Sound.silent = false # The dummy driver plays along here.
    var node = Sound.here()
    await process_frame
    if not _check(node.is_inside_tree() and Sound.here()==node,"One sound node under the root"): return
    for effect: String in Sound.EFFECTS:
        var stream: AudioStream = node._effects[effect]
        if not _check(stream!=null and stream.get_length()>0.02 and stream.get_length()<3.0,"Bad effect: "+effect): return
    if not _check(StageSound.STAGES.size()==15,"Fifteen stages need music"): return
    var tracks := {"menu":"music"}
    for setup: Array in StageSound.STAGES:
        tracks[setup[0]] = "music"
        tracks[setup[1]] = "air"
        if not _check("step_%s_1" % setup[2] in Sound.EFFECTS,"No footfall for "+setup[2]): return
    for track: String in tracks:
        var stream: AudioStream = load("res://assets/audio/%s/%s.ogg" % [tracks[track], track])
        if not _check(stream!=null and stream.get_length()>20.0,"Bad loop: "+track): return
    if not await _stage(node): return
    # The switch: saved, and it silences everything.
    Sound.set_enabled(false)
    if not _check(not Progress.sound() and AudioServer.is_bus_mute(0),"Switching off must be saved"): return
    Sound.set_enabled(true)
    if not _check(Progress.sound() and not AudioServer.is_bus_mute(0),"Switching on must be saved"): return
    if before!="":
        var file := FileAccess.open(Progress.SAVE_PATH, FileAccess.WRITE)
        file.store_string(before)
        file.close()
    else:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.SAVE_PATH))
    node.stop_all()
    await create_timer(0.5).timeout # The mixer lets go of the voices.
    print("SOUND_SMOKE_OK: %d effects, %d loops, a stage is heard" % [Sound.EFFECTS.size(), tracks.size()])
    quit(0)

func _stage(node) -> bool:
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    for i in range(30): await physics_frame
    if not _check(node.music_name=="castle" and node.air_name=="birds" and node._music.playing and node._music.stream.loop,"Stage one needs its music"): return false
    for actor in get_nodes_in_group("hazards"): actor.process_mode = Node.PROCESS_MODE_DISABLED
    var player = stage.player
    var guards := get_nodes_in_group("enemies")
    for guard in guards: guard.set_physics_process(false)
    var heard := func(effect: String) -> bool:
        return node._last.has(effect)
    node._last.clear()
    player.attack_performed.emit()
    player.damage_taken.emit(12, false)
    if not _check(heard.call("swing") and heard.call("hurt"),"The hero's blow and hurt must be heard"): return false
    player.damage_taken.emit(0, true)
    player.boon_gained.emit("shield")
    if not _check(heard.call("block") and heard.call("shield"),"Shield sounds are missing"): return false
    guards[0].hp -= 1
    for i in range(3): await physics_frame
    if not _check(heard.call("hit"),"A wounded guard must be heard"): return false
    guards[0].take_damage(9999)
    if not _check(heard.call("foe_down"),"A falling guard must be heard"): return false
    player.velocity.y = player.SIDE_JUMP
    for i in range(120): await physics_frame
    if not _check(heard.call("jump") and heard.call("land"),"Jump and landing must be heard: %s" % [node._last.keys()]): return false
    stage.checkpoint_position += Vector3(0,0,1)
    for i in range(3): await physics_frame
    if not _check(heard.call("checkpoint"),"The flag must be heard"): return false
    player.dead = true
    stage.ended = true
    for i in range(3): await physics_frame
    if not _check(node.music_name=="lost" and not node._music.stream.loop,"The end needs its tune"): return false
    stage.queue_free()
    await process_frame
    return _check(is_instance_valid(node) and node.is_inside_tree(),"The sound must outlive the stage")
