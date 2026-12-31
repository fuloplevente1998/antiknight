extends SceneTree
# The sun of the open stages travels with the time played, from the left of the
# screen to the right, and takes the shadows and the painted light along. In
# vaults, mines, at night and in the storm nothing may move.
const Daylight = preload("res://scripts/side_world_light.gd")
const Progress = preload("res://scripts/progress.gd")
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const SideWorldStage = preload("res://scripts/side_world_stage.gd")
const Pit = preload("res://scripts/side_paint.gd")
const World = preload("res://scripts/side_world_paint.gd")
const LEAST_HEIGHT := 0.44 # Lower, and the painted ground takes no shadow.

var _failed := 0

func _initialize() -> void:
    call_deferred("_verify")

func _check(right: bool, what: String) -> void:
    if not right:
        _failed += 1
        push_error(what)

func _verify() -> void:
    for number: int in [1, 6, 7, 11]:
        await _stage(number)
    if _failed > 0:
        quit(1)
        return
    print("DAYLIGHT_SMOKE_OK: the sun crosses the open stages from left to right, the others keep their light")
    quit(0)

func _stage(number: int) -> void:
    Progress.visit = {"difficulty":0,"side_view":false,"unlocked_stage":15,"open_level":2,"reach":[10,10,10]}
    SideWorldStage.course = {"stage":number}
    SideWorldStage.course_seed = 77
    SideStageOne.course_seed = 77
    SideStageOne.keep_course = true
    Daylight.hour = 1.0 # As an earlier stage left it.
    var stage: Node = (load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number) as PackedScene).instantiate()
    root.add_child(stage)
    var pivot: Node = stage.player.get_node("CameraPivot")
    pivot.set_view(false)
    var open := Daylight.sunny(number)
    var whole: float = Progress.par_time(number, 0)
    var across: Array[float] = []
    var height: Array[float] = []
    for part: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
        stage.run_time = whole*part
        for tick in 3:
            await physics_frame
        var sun: Vector3 = (stage.get_node("Sun") as DirectionalLight3D).global_basis.z
        across.append(sun.x)
        height.append(sun.y)
        _check(sun.y > LEAST_HEIGHT, "stage %d: the sun is too low at %.2f" % [number, part])
        for item: Array in Daylight._lit:
            var mat: ShaderMaterial = item[0].get_ref()
            if mat != null and item[1] == number:
                var painted: Vector3 = mat.get_shader_parameter("sunward")
                _check(painted.distance_to(sun) < 0.02, "stage %d: painted light and shadows disagree at %.2f" % [number, part])
    var casters := get_nodes_in_group("sun_casters").size()
    if open:
        # The view looks along +Z, so +X is the left of the screen.
        _check(across[0] > 0.3 and across[4] < -0.3, "stage %d: the sun does not cross the walk" % number)
        for step in 4:
            _check(across[step] > across[step+1], "stage %d: the sun turns back" % number)
        _check(height[2] > height[0]+0.1 and height[2] > height[4]+0.1, "stage %d: noon is not the highest" % number)
        _check(casters > 0, "stage %d: nothing throws a shadow" % number)
        pivot.set_view(true)
        for tick in 3:
            await physics_frame
        var turned: Vector3 = stage.get_node("Sun").rotation_degrees
        _check(turned.distance_to(Daylight.side_turn(number)) < 0.1, "stage %d: the side view forgets the hour" % number)
        await _side(stage, number, whole)
    else:
        _check(is_equal_approx(across[0], across[4]) and is_equal_approx(height[0], height[4]), "stage %d: its light moves" % number)
        _check(casters == 0, "stage %d: scenery throws shadows without a sun" % number)
        _check(stage.get_node_or_null("SideDaylight") == null, "stage %d: a sun hangs in its side view" % number)
    stage.queue_free()
    await process_frame
    await process_frame
    _check(_painted_plain(), "stage %d: its light stays in the pictures the next stage shares" % number)

# The painted view: its own sun, shadows on the walkway, colours of the hour.
func _side(stage: Node, number: int, whole: float) -> void:
    var light: Node3D = stage.get_node_or_null("SideDaylight")
    _check(light != null, "stage %d: no sun in the side view" % number)
    if light == null:
        return
    var eye: Node3D = stage.player.get_node("CameraPivot/Camera3D")
    var along: Array[float] = []
    var high: Array[float] = []
    var lean: Array[float] = []
    for part: float in [0.0, 0.5, 1.0]:
        stage.run_time = whole*part
        for tick in 3:
            await physics_frame
            await process_frame
        along.append(light._sun.global_position.z-eye.global_position.z)
        high.append(light._sun.global_position.y-eye.global_position.y)
        lean.append(light._still.get_shader_parameter("lean"))
        _check(_painted_plain() == (part == 0.5), "stage %d: wrong light in the pictures at %.1f" % [number, part])
    # This view looks along +X, so +Z is the right of the screen.
    _check(along[0] < -1.0 and absf(along[1]) < 0.2 and along[2] > 1.0, "stage %d: the painted sun does not cross" % number)
    _check(high[1] > high[0]+0.3 and high[1] > high[2]+0.3, "stage %d: the painted noon is not the highest" % number)
    _check(lean[0] > 0.5 and lean[2] < -0.5, "stage %d: the painted shadows do not turn" % number)
    var still := light.get_children().filter(func(part: Node) -> bool: return String(part.name).begins_with("SideShadows"))
    _check(not still.is_empty(), "stage %d: nothing throws a shadow in the side view" % number)
    for strip: MeshInstance3D in still:
        _check(strip.layers == 4, "stage %d: painted shadows hang in the 3D view" % number)
    stage.player.get_node("CameraPivot").set_view(false)
    for tick in 3:
        await process_frame
    _check(not light.visible and _painted_plain(), "stage %d: the painted light stays in the 3D view" % number)
    stage.player.get_node("CameraPivot").set_view(true)
    for tick in 3:
        await process_frame
    _check(not _painted_plain(), "stage %d: the painted light does not come back" % number)

# Whether the shared pictures show the colours they were painted in.
func _painted_plain() -> bool:
    for mat: Material in Pit.materials.values()+World.materials.values():
        if mat is StandardMaterial3D and mat.has_meta("base"):
            var base: Color = mat.get_meta("base")
            if not mat.albedo_color.is_equal_approx(base):
                return false
    return true
