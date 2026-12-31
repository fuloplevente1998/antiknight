extends SceneTree
# The three learned abilities: each works only once learned, and what a stage
# keeps for them (a shelf, a far shelf, a barred hollow) opens with that
# ability and not without it. An older save has none and still loads.
# Arguments: stage=<n> level=<0-2>
const Progress = preload("res://scripts/progress.gd")
const SOLE := 0.9
var failed := false
var game: Node3D
var hero: CharacterBody3D

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> void:
    if not ok and not failed:
        failed = true
        push_error(message)
        quit(1)

func _frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _put(z: float, top: float) -> void:
    for action in ["dash", "jump"]:
        hero.set("touch_"+action, false)
    hero.touch_axis = Vector2.ZERO
    hero.dash_time = 0.0
    hero.dash_wait = 0.0
    hero.haste_time = 0.0 # Winged boots carry him further.
    hero.velocity = Vector3.ZERO
    hero.global_position = Vector3(0 if game.side_view else game.upper_way.TERRACE_X, top+SOLE+0.05, z)
    hero.reset_physics_interpolation()
    await _frames(6)

# Leaps from z towards the front, with whatever he has learned; the top he
# lands on within `land`, or the lowest he fell to.
func _leap(z: float, top: float, run: float, land: Vector2, dash: bool, late := false) -> float:
    await _put(z, top)
    var forward := Vector2(1, 0) if game.side_view else Vector2(0, 1)
    hero.touch_axis = forward if run > 0.0 else Vector2.ZERO
    while hero.global_position.z < z+run-0.1:
        await physics_frame
    hero.touch_jump = true
    var second := false
    var dashed := not dash
    for i in range(200):
        await physics_frame
        if not second and hero.velocity.y < (-5.0 if late else 0.3) and i > 5:
            second = true
            hero.touch_jump = true
        elif second and not dashed and hero.velocity.y < 0.0:
            dashed = true
            hero.touch_dash = true
        if hero.global_position.z > (land.x+land.y)*0.5:
            hero.touch_axis = Vector2.ZERO
        if hero.is_on_floor() and i > 5:
            break
    hero.touch_axis = Vector2.ZERO
    return hero.global_position.y-SOLE

func _learn(double: bool, dash: bool, power: bool) -> void:
    hero.can_double = double
    hero.can_dash = dash
    hero.can_break = power

func _enter(number: int) -> void:
    game = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(game)
    current_scene = game
    await _frames(4)
    hero = game.player

func _verify() -> void:
    var number := 1
    var level := 1
    for word in OS.get_cmdline_user_args()+OS.get_cmdline_args():
        if word.begins_with("stage="):
            number = int(word.trim_prefix("stage="))
        elif word.begins_with("level="):
            level = int(word.trim_prefix("level="))
    var visit := {"difficulty": level, "side_view": true, "unlocked_stage": 15, "open_level": 2, "reach": [15, 15, 15]}
    Progress.visit = visit
    _check(not Progress.has("double") and not Progress.has("dash") and not Progress.has("break"), "A save without abilities has none")
    await _enter(number)
    _check(not hero.can_double and not hero.can_dash and not hero.can_break, "The hero starts without abilities")
    _check(not game.get_node("UI/Controls/Actions/Dash").visible, "No dash button before the dash")
    # Before that nothing he cannot reach stands in sight.
    var bare: Node3D = game.get_node("AbilityWay")
    _check(bare.shelves.is_empty() and bare.spots.is_empty(), "A stage keeps nothing for abilities he has not learned")
    game.free()
    await _frames(2)
    visit["abilities"] = ["double"]
    Progress.visit = visit
    await _enter(number)
    _check(game.get_node("AbilityWay").shelves.size() == 1 and game.get_node("AbilityWay").spots.is_empty(), "The double jump alone brings its own shelf only")
    game.free()
    await _frames(2)
    visit["abilities"] = ["double", "dash", "break"]
    Progress.visit = visit
    await _enter(number)
    hero.max_hp = 100000
    hero.hp = 100000
    for foe in get_nodes_in_group("enemies"):
        foe.remove_from_group("enemies")
        foe.queue_free()
    await _frames(2)
    var ways: Node3D = game.get_node("AbilityWay")
    var kinds: Array = ways.shelves.map(func(shelf): return shelf[3])
    _check("double" in kinds, "Every stage has a shelf for the double jump")
    _check(ways.spots.size() == 1, "Every stage has a barred hollow")
    for keep in [ways, game.get_node("Secrets")]:
        for spot: Dictionary in keep.spots:
            _check(not is_instance_valid(spot.get("prize")) or absf(spot["prize"].position.x) <= 2.76, "A prize stands out on the land beside the road")
    for side: bool in [true, false]:
        hero.get_node("CameraPivot").set_view(side)
        await _frames(4)
        var near: Array = ways.shelves[0]
        var under: float = near[2]-ways.HIGH
        var middle: float = (near[0]+near[1])*0.5
        _learn(false, true, true)
        _check(await _leap(middle, under, 0.0, Vector2(near[0], near[1]), false) < near[2]-0.5, "One jump must not reach the shelf (side %s)" % side)
        _learn(true, false, false)
        _check(absf(await _leap(middle, under, 0.0, Vector2(near[0], near[1]), false)-near[2]) < 0.1, "The double jump reaches the shelf (side %s)" % side)
        if ways.shelves.size() > 1:
            var far: Array = ways.shelves[1]
            var land := Vector2(far[0], far[1])
            _check(absf(await _leap(near[0]+0.3, near[2], ways.SHELF-0.3, land, false, true)-far[2]) > 0.5, "Without the dash the far shelf stays out of reach (side %s)" % side)
            _learn(true, true, false)
            _check(absf(await _leap(near[0]+0.3, near[2], ways.SHELF-0.4, land, true)-far[2]) < 0.1, "Double jump and dash reach the far shelf (side %s)" % side)
    # The bars hold until he can break them.
    hero.get_node("CameraPivot").set_view(true)
    var spot: Dictionary = ways.spots[0]
    await _put(spot["z"]-0.6, spot["y"])
    hero.attack_performed.emit()
    _check(not spot["open"], "The bars hold without the ability")
    _learn(true, true, true)
    hero.attack_performed.emit()
    _check(spot["open"], "The shield break opens the bars")
    await _frames(70)
    _check(is_instance_valid(spot["prize"]) and absf(spot["prize"].position.x) < 0.1 and spot["prize"].monitoring or not is_instance_valid(spot["prize"]) or spot["prize"].taken, "What lay behind them comes out")
    print("ABILITIES_SMOKE_OK: stage %d level %d, %s" % [number, level, "+".join(kinds)])
    quit(0)
