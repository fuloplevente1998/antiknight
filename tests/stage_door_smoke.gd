extends SceneTree
# Between two scenes a curtain falls at once, takes one tap only, reads the
# pictures of the stage before it opens and leaves nothing behind.

const Door = preload("res://scripts/stage_door.gd")
const PATH := "user://reverse_platformer_progress.cfg"
var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _check(right: bool, text: String) -> void:
    if not right:
        failed = true
        push_error(text)

func _through() -> void:
    for i in range(2000):
        await process_frame
        if root.get_node_or_null("StageDoor") == null:
            return
    _check(false, "The curtain stays down")

func _run() -> void:
    DirAccess.remove_absolute(PATH)
    Door.enter(self, "res://scenes/title.tscn")
    await _through()
    var title := current_scene
    _check(title.scene_file_path.ends_with("title.tscn"), "No menu")
    for i in range(400): # The stage of the big button is read ahead.
        await process_frame
        if not title.is_processing(): break
    _check(title._ahead != null and title._ahead.finished() and title._ahead.held.size() > 20, "The first stage was not read ahead")
    title._enter(1)
    title._enter(2)
    _check(Door.closed(self) and get_nodes_in_group("stage_door").size() == 1 and title._ahead == null, "A second tap must do nothing")
    await _through()
    _check(current_scene.stage_number == 1 and not Door.closed(self), "Not the stage that was tapped first")
    _check(not is_instance_valid(title), "The menu is still there")
    var stage := current_scene
    # The same stage once more, as a new one.
    Door.enter(self, Door.path_of(1))
    var door: CanvasLayer = root.get_node("StageDoor")
    await process_frame
    _check(stage.process_mode == Node.PROCESS_MODE_DISABLED, "The old stage must stand still")
    await _through()
    _check(not is_instance_valid(door) and current_scene != stage and current_scene.stage_number == 1, "The stage did not start over")
    # Pictures in every stage folder are found, in the exported game too.
    for number in range(1, 16):
        var fetch := Door.Fetch.new(Door.path_of(number))
        _check(ResourceLoader.exists(fetch.path) and fetch._total > 20, "Stage %d: %d files" % [number, fetch._total])
    # Leaving in the middle of the reading is allowed.
    var fetch := Door.Fetch.new(Door.path_of(3))
    fetch.step(6)
    fetch.stop()
    _check(fetch.finished(), "The reading was not stopped")
    current_scene.queue_free()
    await process_frame
    DirAccess.remove_absolute(PATH)
    print("STAGE_DOOR_SMOKE_%s" % ("FAILED" if failed else "OK"))
    quit(1 if failed else 0)
