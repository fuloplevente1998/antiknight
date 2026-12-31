extends SceneTree
# Draws every stage in the 3D view and measures the pictures: dark or burnt out
# sides, ground without drawing on it, a hero who does not stand out. They land
# in previews/look_<stage>_<place>.png (run_preview.sh), measured or not.
# Arguments: numbers of the stages; without any all ten.
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const SideWorldStage = preload("res://scripts/side_world_stage.gd")
const Course = preload("res://scripts/side_world_course.gd")
const PLACES := [0.06, 0.4, 0.72] # Of the way to the gate.
const TILE := 20 # Pixels; the picture is measured in tiles.
const BLACK := 0.02
const BURNT := 0.93
const FLAT := 0.02 # Least spread of brightness in a tile with drawing on it, against its light.
const SKY := 0.42 # Share of the picture's height above the ground: a bright sky is not burnt.
const DARK_SIDE := 0.25 # Most black tiles in a third of the picture.
const BURNT_SIDE := 0.12
const FLAT_GROUND := 0.3 # Most empty tiles on the walkway in front of the hero.
const FEWEST_TONES := 0.08 # Least spread of brightness in the whole picture.

var _failed := 0

func _initialize() -> void:
    call_deferred("_draw_all")

func _draw_all() -> void:
    root.size = Vector2i(1280, 720)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://previews"))
    var stages := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.is_valid_int()).map(func(arg: String) -> int: return int(arg))
    for number: int in (stages if not stages.is_empty() else range(1, 11)):
        await _stage(number)
    if _failed > 0:
        push_error("%d pictures of the 3D view look wrong" % _failed)
        quit(1)
        return
    print("SCENE_LOOK_OK")
    quit(0)

func _stage(number: int) -> void:
    RenderingServer.render_loop_enabled = false
    load("res://scripts/progress.gd").visit = {"difficulty":0,"side_view":false,"unlocked_stage":10,"open_level":2,"reach":[10,10,10]}
    SideWorldStage.course = {"stage":number}
    SideWorldStage.course_seed = 77
    SideStageOne.course_seed = 77
    SideStageOne.keep_course = true
    load("res://scripts/stage_generator.gd").keep_course(true)
    var stage = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    for i in range(6):
        await physics_frame
    stage.get_node("UI").visible = false
    for foe in get_nodes_in_group("enemies"):
        foe.queue_free()
    var course: Dictionary = SideStageOne.course if number == 1 else SideWorldStage.course
    stage.player.get_node("CameraPivot").set_view(false)
    stage.player.set_physics_process(false)
    for k in range(PLACES.size()):
        var z := _firm(course, course["terrain"][-1][1]*PLACES[k])
        stage.player.global_position = Vector3(0, Course.height_at(course, z)+0.93, z)
        stage.player.velocity = Vector3.ZERO
        for i in range(40):
            await physics_frame
        RenderingServer.render_loop_enabled = true
        for i in range(2):
            await process_frame
        await RenderingServer.frame_post_draw
        var picture := root.get_texture().get_image()
        RenderingServer.render_loop_enabled = false
        picture.save_png("res://previews/look_%02d_%d.png" % [number, k])
        _measure("stage %d, z %.0f" % [number, z], picture)
    stage.queue_free()
    await process_frame

# The next place without a gap or a step within ten metres ahead.
func _firm(course: Dictionary, z: float) -> float:
    for k in range(60):
        var at := z+k
        if not course["gaps"].any(func(gap: Vector2) -> bool: return gap.y > at-3.0 and gap.x < at+7.0) \
            and absf(Course.height_at(course, at+4.0)-Course.height_at(course, at)) < 0.05:
            return at
    return z

func _measure(place: String, picture: Image) -> void:
    picture.convert(Image.FORMAT_RGB8)
    var size := picture.get_size()
    var pixels := picture.get_data()
    var sides := [[0,0,0], [0,0,0], [0,0,0]] # Tiles, black ones, burnt ones.
    var ground := [0, 0] # Tiles, empty ones.
    var tones := [0.0, 0.0, 0]
    for y in range(0, size.y-TILE+1, TILE):
        for x in range(0, size.x-TILE+1, TILE):
            var sum := 0.0
            var squares := 0.0
            for v in range(y, y+TILE, 2):
                for u in range(x, x+TILE, 2):
                    var i := (v*size.x+u)*3
                    var light := (pixels[i]*0.3+pixels[i+1]*0.59+pixels[i+2]*0.11)/255.0
                    sum += light
                    squares += light*light
            var count := TILE*TILE/4.0
            var mean := sum/count
            var spread := sqrt(maxf(0.0, squares/count-mean*mean))
            var side: Array = sides[mini(2, x*3/size.x)]
            side[0] += 1
            side[1] += int(mean < BLACK)
            side[2] += int(mean > BURNT and y > size.y*SKY)
            tones = [tones[0]+mean, tones[1]+mean*mean, tones[2]+1]
            # On the walkway beside the hero.
            if y > size.y*0.78 and x > size.x*0.5 and x < size.x*0.7:
                ground[0] += 1
                ground[1] += int(spread < FLAT*mean)
    var middle: float = tones[0]/tones[2]
    var range_of_tones: float = sqrt(tones[1]/tones[2]-middle*middle)
    var black := sides.map(func(side: Array) -> float: return float(side[1])/side[0])
    var burnt := sides.map(func(side: Array) -> float: return float(side[2])/side[0])
    var empty: float = float(ground[1])/ground[0]
    print("LOOK %s: light %.2f, tones %.2f, black %.2f %.2f %.2f, burnt %.2f %.2f %.2f, empty ground %.2f" % ([place, middle, range_of_tones]+black+burnt+[empty]))
    if black.max() > DARK_SIDE or burnt.max() > BURNT_SIDE or empty > FLAT_GROUND or range_of_tones < FEWEST_TONES:
        _failed += 1
        print("FLAW ", place)
