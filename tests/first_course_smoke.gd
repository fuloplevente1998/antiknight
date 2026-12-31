extends SceneTree

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

const Course = preload("res://scripts/side_course.gd")
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")

func _verify() -> void:
    root.size = Vector2i(1280,720)
    for level in range(3):
        if not _rules(level): return
    # Walk as many shuffled courses as it takes to meet every piece once.
    var unseen := Course.PIECES.keys()
    var walked := 0
    while not unseen.is_empty():
        var best := 0
        var fresh := []
        for seed_value in range(1,300):
            var found: Array = Course.compose(seed_value,0)["order"].filter(func(id): return id in unseen)
            if found.size()>fresh.size():
                best = seed_value
                fresh = found
        if not _check(not fresh.is_empty(),"Pieces that never come up: %s" % [unseen]): return
        if not await _walk(best,0): return
        walked += 1
        unseen = unseen.filter(func(id): return id not in fresh)
    for level in [1,2]:
        if not await _walk(70+level,level): return
    if not await _shuffles(): return
    print("FIRST_COURSE_SMOKE_OK: 1000 shuffled courses on each difficulty obey the rules, every piece physically traversed on %d courses, real gaps, water recovery, checkpoints, clean camera, normal and hard walked too" % walked)
    quit(0)

# Every course the shuffle can deal must be fair, before any is built.
func _rules(level: int) -> bool:
    var end: float = [225.0,320.0,425.0][level]
    var orders := {}
    for seed_value in range(1000):
        var course: Dictionary = Course.compose(seed_value,level)
        var tag := " (seed %d, level %d)" % [seed_value,level]
        if not _check(str(course)==str(Course.compose(seed_value,level)),"Same seed, different course"+tag): return false
        orders[str(course["order"])] = true
        var order: Array = course["order"]
        if not _check(order.size()>=[6,9,12][level] and order.size()<=[7,10,14][level],"Course too short or too crowded"+tag): return false
        for i in range(order.size()):
            if not _check(order.count(order[i])<=[1,2,2][level],"A piece repeats"+tag): return false
            if i>0 and not _check(Course._family(order[i])!=Course._family(order[i-1]),"Two alike pieces in a row"+tag): return false
        var terrain: Array = course["terrain"]
        if not _check(terrain[0][0]==-15.0 and terrain[-1][1]==end and terrain[0][2]==0.0 and terrain[-1][3]==0.0,"Course must run from -15 to its end on level 0"+tag): return false
        var gaps := []
        for i in range(terrain.size()):
            var part: Array = terrain[i]
            var size: float = part[1]-part[0]
            var climb: float = part[3]-part[2]
            if not _check(size>=2.0 and size==roundf(size) and minf(part[2],part[3])>-1.47 and maxf(part[2],part[3])<2.21,"Terrain outside the kit"+tag): return false
            if not _check(climb==0.0 or (fposmod(size,4.0)==0.0 and absf(absf(climb)-size/4.0*0.7333)<0.001),"Slope does not match the ramp module"+tag): return false
            if i==0: continue
            var hole: float = part[0]-terrain[i-1][1]
            if not _check(hole>=0.0 and hole<=4.0 and part[2]-terrain[i-1][3]<=1.11,"Jump too long or too high"+tag): return false
            if hole>0.0: gaps.append(Vector2(terrain[i-1][1],part[0]))
        if not _check(gaps==course["gaps"] and gaps.size()>=2 and course["water"].size()==[1,1,2][level],"Gap list does not match the terrain"+tag): return false
        var flags: Array = course["checkpoints"]
        if not _check(flags.size()==[3,5,7][level] and flags[0]>30.0 and flags[-1]>end-110.0,"Checkpoints badly placed: %s" % [flags]+tag): return false
        for i in range(1,flags.size()):
            if not _check(flags[i]-flags[i-1]>=20.0,"Checkpoints badly spread: %s" % [flags]+tag): return false
        if not _check(course["foes"].size()==[7,order.size()+3,order.size()+5][level],"Wrong encounter count"+tag): return false
        for foe: Array in course["foes"]:
            for flag: float in flags:
                if not _check(absf(flag-foe[1])>=5.0,"Enemy on top of a checkpoint"+tag): return false
            for gap: Vector2 in gaps:
                if not _check(foe[1]<gap.x-1.0 or foe[1]>gap.y+1.0,"Enemy over a gap"+tag): return false
            for block: Array in course["blocks"]:
                if not _check(absf(foe[1]-block[2])>=2.0,"Enemy inside a block"+tag): return false
            for trap: float in course["spikes"]:
                if not _check(absf(foe[1]-trap)>=2.0,"Enemy on the spikes"+tag): return false
    return _check(orders.size()>900,"Courses hardly differ: %d" % orders.size())

# A new start deals a new course; retrying after a defeat keeps the old one.
func _shuffles() -> bool:
    var seeds := []
    for keep in [false,false,true]:
        SideStageOne.keep_course = keep
        var stage = load("res://scenes/main.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        seeds.append(stage.get_meta("side_course")["seed"])
        stage.queue_free()
        await process_frame
    return _check(seeds[0]!=seeds[1] and seeds[1]==seeds[2] and not SideStageOne.keep_course,"Shuffle or retry is broken: %s" % [seeds])

func _walk(seed_value: int, level: int) -> bool:
    var progress := ConfigFile.new()
    progress.set_value("progress","difficulty",level)
    progress.save("user://reverse_platformer_progress.cfg")
    SideStageOne.course_seed = seed_value
    SideStageOne.keep_course = true
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    var player = stage.player
    var rig = player.camera_pivot
    if not _check(stage.side_view and rig.side_view,"First stage must start in side view"): return false
    if not _check(stage.get_meta("side_course_length")==[240.0,335.0,440.0][level],"The course does not grow with the difficulty"): return false
    if not _check(get_nodes_in_group("course_checkpoints").size()==[3,5,7][level],"Wrong number of checkpoints"): return false
    var floor_screen: Vector2 = rig.camera.unproject_position(Vector3(0,0,-10))
    if not _check(floor_screen.y/720.0>0.70 and floor_screen.y/720.0<0.82,"Ground is not in the lower part of the screen"): return false
    var player_screen: Vector2 = rig.camera.unproject_position(player.position)
    if not _check(player_screen.x/1280.0>0.25 and player_screen.x/1280.0<0.42,"Camera must show more of the route ahead"): return false
    for mesh: MeshInstance3D in stage.get_node("SideScene3D").find_children("*","MeshInstance3D",true,false):
        if not _check(mesh.layers==2,"Near-side 3D scenery leaks into side camera"): return false
    var actors: Array[RID] = [player.get_rid()]
    for enemy in get_nodes_in_group("enemies"): actors.append(enemy.get_rid())
    var course: Dictionary = stage.get_meta("side_course")
    var blocks: Array = course["blocks"]
    var gaps: Array = course["gaps"]
    for i in range(-14,int(course["end"])-1):
        var z := i+0.5
        if gaps.any(func(gap): return z>gap.x and z<gap.y) or blocks.any(func(block): return absf(block[2]-z)<1.2):
            continue
        var query := PhysicsRayQueryParameters3D.create(Vector3(0,8,z),Vector3(0,-9,z))
        query.exclude = actors
        var hit: Dictionary = stage.get_world_3d().direct_space_state.intersect_ray(query)
        if not _check(not hit.is_empty() and absf(hit.position.y-stage.side_ground_height(z))<0.05,"Bad terrain collision at %s" % z): return false
    for gap: Vector2 in stage.get_meta("side_course_gaps"):
        var z := (gap.x+gap.y)*0.5
        var query := PhysicsRayQueryParameters3D.create(Vector3(0,8,z),Vector3(0,-9,z))
        query.exclude = actors
        if not _check(stage.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),"A gap has an invisible floor"): return false
    CaptainFall.now(self)
    for enemy in get_nodes_in_group("enemies"):
        enemy.set_physics_process(false)
        enemy.collision_layer = 0
        enemy.collision_mask = 0
    for hazard in get_nodes_in_group("hazards"):
        hazard.set_physics_process(false)
    # Test real movement over every slope and jump with the normal player physics.
    player.position = Vector3(0,1.1,-10)
    player.velocity = Vector3.ZERO
    # Same 1/60 s physics step, only run six times as fast as the clock.
    Engine.physics_ticks_per_second = 360
    Engine.max_physics_steps_per_frame = 48
    Engine.time_scale = 6.0
    var top := func(z: float) -> float:
        for gap: Vector2 in gaps:
            if z>gap.x and z<gap.y: return -INF
        for block: Array in blocks:
            if absf(z-block[2])<=1.0: return stage.side_ground_height(block[2])+block[1]
        return stage.side_ground_height(z)
    var farthest := -10.0
    var top_speed := 0.0
    var leap_speed := 0.0
    var strides := 0 # Steps since the last landing, whose carry fades first.
    var apex := 0.0
    var reached := false
    var camera_y: float = rig.global_position.y
    for frame in range(7200):
        player.touch_axis = Vector2(1,0)
        # Like a player: jump at whatever comes up within a step or two.
        var ahead: float = top.call(player.position.z+1.6)
        var here: float = top.call(player.position.z)
        if player.is_on_floor() and here>-INF and (ahead==-INF or ahead-here>0.5):
            player.touch_jump = true
        await physics_frame
        if not _check(absf(player.position.x)<0.001,"Player left the gameplay plane"): return false
        if not _check(player.position.z>=farthest-8.0,"Traversal fell into a pit/water and respawned near %s (seed %d)" % [farthest,seed_value]): return false
        farthest = maxf(farthest,player.position.z)
        if player.haste_time>0.0: strides = 0 # Winged boots are meant to be quicker.
        elif player.is_on_floor():
            strides += 1
            if strides>8: top_speed = maxf(top_speed,absf(player.velocity.z))
        else:
            strides = 0
            leap_speed = maxf(leap_speed,absf(player.velocity.z))
        if player.position.z<5: apex = maxf(apex,player.position.y)
        if player.position.z>-1 and player.position.z<5:
            if not _check(absf(rig.global_position.y-camera_y)<0.15,"Camera bobs with a normal jump"): return false
        if stage.ended:
            reached = true
            break
    if not _check(top_speed>3.9 and top_speed<4.3,"Side view pace is off: %s" % top_speed): return false
    if not _check(leap_speed>4.8 and leap_speed<5.2,"A leap must carry over the gaps: %s" % leap_speed): return false
    if not _check(apex>2.8 and apex<3.4,"Side view jump height is off: %s" % apex): return false
    if not _check(root.scaling_3d_scale==1.0 and not stage.get_node("WorldEnvironment").environment.glow_enabled,"Side view must render sharp, without glow"): return false
    if not _check(reached and farthest>course["end"]-7.0,"Full course traversal did not reach the gate: %s (seed %d)" % [farthest,seed_value]): return false
    if not _check(stage.checkpoint_position.z==course["checkpoints"][-1],"Latest checkpoint was not activated"): return false
    Engine.time_scale = 1.0
    Engine.physics_ticks_per_second = 60
    # Water and pit recovery must return to the checkpoint height, not y=1.1.
    stage.ended = false
    player.grace = 0.0
    player.shield_hits = 0 # One may have been picked up on the way.
    var health: int = player.hp
    player.position = Vector3(0,course["water"][0].z-2.0,(course["water"][0].x+course["water"][0].y)*0.5)
    for i in range(4): await physics_frame
    if not _check(player.position.is_equal_approx(stage.checkpoint_position) and player.hp<health,"Water recovery failed"): return false
    print("walked seed %d: %s" % [seed_value,", ".join(PackedStringArray(course["order"]))])
    stage.queue_free()
    await process_frame
    return true
