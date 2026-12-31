extends SceneTree
# Stages 2-10: every shuffled course is fair, and one of each is played from
# start to gate with the normal player physics, ferries and all.
# Optional arguments pick the stages, and the difficulty to walk: -- 2 3 level=2

const Course = preload("res://scripts/side_world_course.gd")
const Stage = preload("res://scripts/side_world_stage.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Paint = preload("res://scripts/side_world_paint.gd")
const Dressing = preload("res://scripts/side_world_dressing.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const FERRY_HALF := 1.25

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    var numbers := []
    var levels := [0,2]
    for text in OS.get_cmdline_user_args():
        if text.is_valid_int(): numbers.append(int(text))
        elif text.begins_with("level="): levels = [int(text.trim_prefix("level="))]
    if numbers.is_empty(): numbers = range(2,16)
    for number: int in numbers:
        for level in range(3):
            if not _rules(number,level) or not _landmarks(number,level): return
        for level: int in levels:
            if not await _walk(number,100+number,level): return
        if number==2 and not await _shuffles(): return
    print("SIDE_WORLDS_SMOKE_OK: stages %s, 300 fair courses on each difficulty, difficulty %s walked to the gate" % [numbers,levels])
    quit(0)

func _rules(number: int, level: int) -> bool:
    var world: Dictionary = Worlds.WORLDS[number]
    var end := Worlds.end_z(number,level)
    var mix := Course.mix(number,level)
    if level>0:
        var before := Course.mix(number,level-1)
        if not _check(end>Worlds.end_z(number,level-1)*1.25 and mix.keys().all(func(group): return mix[group]>=before[group]) and mix["trap"]>before["trap"],"Stage %d is hardly longer on level %d" % [number,level]): return false
        if not _check(Course.crowd(number,level).size()>=Course.crowd(number,level-1).size()+3,"Stage %d is hardly more crowded on level %d" % [number,level]): return false
    elif not _check(mix==world["mix"] and end==world["end"] and Course.crowd(number,0)==world["foes"],"Easy must be the plain recipe"): return false
    var orders := {}
    for seed_value in range(300):
        var course: Dictionary = Course.compose(number,seed_value,level)
        var tag := " (stage %d, seed %d, level %d)" % [number,seed_value,level]
        if seed_value<20 and not _check(str(course)==str(Course.compose(number,seed_value,level)),"Same seed, different course"+tag): return false
        var order: Array = course["order"]
        orders[str(order)] = true
        for group: String in mix:
            if not _check(order.filter(func(id): return Course.PIECES[id]["group"]==group).size()==mix[group],"Wrong number of %s pieces" % group+tag): return false
        for i in range(1,order.size()):
            if not _check(Course.family(order[i])!=Course.family(order[i-1]),"Two alike pieces in a row"+tag): return false
        var terrain: Array = course["terrain"]
        if not _check(terrain[0][0]==Course.START and terrain[-1][1]==end and terrain[0][2]==0.0 and terrain[-1][3]==0.0,"Course has loose ends"+tag): return false
        var gaps := []
        for i in range(terrain.size()):
            var part: Array = terrain[i]
            if not _check(part[1]-part[0]>=2.0 and absf(part[3]-part[2])<=(part[1]-part[0])*0.21,"Ground too short or too steep"+tag): return false
            if i==0: continue
            var from: float = terrain[i-1][1]
            var hole: float = part[0]-from
            if not _check(hole>=0.0 and part[2]-terrain[i-1][3]<=0.81,"Step too high"+tag): return false
            if hole==0.0: continue
            gaps.append(Vector2(from,part[0]))
            # At its nearest, each ferry is an easy hop away, and so on across.
            var edge := from
            for ferry: Array in course["ferries"].filter(func(item): return item[0]>from and item[0]<part[0]):
                if not _check(ferry[0]-ferry[1]-FERRY_HALF>=from+0.2 and ferry[0]+ferry[1]+FERRY_HALF<=part[0]-0.2,"Ferry runs into the bank"+tag): return false
                if not _check(ferry[0]-ferry[1]-FERRY_HALF-edge<=2.0,"Ferry out of reach"+tag): return false
                edge = ferry[0]+ferry[1]+FERRY_HALF
            if not _check(part[0]-edge<=(4.0 if edge==from else 2.0),"Jump too long at %s" % from+tag): return false
        if not _check(gaps==course["gaps"] and course["water"].size()==(gaps.size() if world.has("liquid") else 0),"Gap list does not match the terrain"+tag): return false
        var flags: Array = course["checkpoints"]
        if not _check(flags.size()>=3 and flags[0]>30.0,"Too few checkpoints"+tag): return false
        for i in range(1,flags.size()):
            if not _check(flags[i]-flags[i-1]>=20.0,"Checkpoints badly spread: %s" % [flags]+tag): return false
        for flag: float in flags:
            if not _check(gaps.all(func(gap): return flag<gap.x-1.0 or flag>gap.y+1.0),"Checkpoint over a gap"+tag): return false
        if not _check(course["foes"].size()==Course.crowd(number,level).size()+(1 if number==9 else 0),"Wrong encounter count"+tag): return false
        for foe: Array in course["foes"]:
            for flag: float in flags:
                if not _check(absf(flag-foe[1])>=5.0,"Enemy on top of a checkpoint"+tag): return false
            for gap: Vector2 in gaps:
                if not _check(foe[1]<gap.x-1.0 or foe[1]>gap.y+1.0,"Enemy over a gap"+tag): return false
            for block: Array in course["blocks"]:
                if not _check(absf(foe[1]-block[0])>=2.0,"Enemy inside a block"+tag): return false
            for trap: Array in course["traps"]:
                if not _check(absf(foe[1]-trap[1])>=2.0,"Enemy in a trap"+tag): return false
    return _check(orders.size()>250,"Courses hardly differ on stage %d: %d" % [number,orders.size()])

# Every landmark of the stage stands on every course, on flat open ground.
func _landmarks(number: int, level: int) -> bool:
    Paint.use(number)
    var props: Dictionary = Dressing.pictures()
    # From stage 11 on the landmarks came in one set with the other pictures.
    var muse: Dictionary = Paint.world["muse"] if number<=10 else Paint.world["props"]
    if not _check(muse.size()>=8,"Stage %d lost a landmark picture" % number): return false
    for seed_value in range(25):
        var tag := " (stage %d, seed %d, level %d)" % [number,seed_value,level]
        var course: Dictionary = Course.compose(number,seed_value,level)
        var rng := RandomNumberGenerator.new()
        rng.seed = seed_value
        var placed: Array = Dressing.standing(course,props,rng)
        for id: String in muse:
            if not _check(muse[id][2]=="hang" or placed.any(func(item): return item[0]==id),"%s is missing" % id+tag): return false
        for item: Array in placed:
            var half: float = props[item[0]][1]*0.5
            if props[item[0]][2]!="tall" and not _check(course["gaps"].all(func(gap): return item[1]+half<=gap.x+0.01 or item[1]-half>=gap.y-0.01),"%s hangs over a gap" % item[0]+tag): return false
    return true

# A new start deals a new course; retrying after a defeat keeps the old one.
func _shuffles() -> bool:
    var seeds := []
    for keep in [false,false,true]:
        Stage.keep_course = keep
        var stage = load("res://scenes/stage2.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        seeds.append(stage.get_meta("side_course")["seed"])
        stage.queue_free()
        await process_frame
    return _check(seeds[0]!=seeds[1] and seeds[1]==seeds[2] and not Stage.keep_course,"Shuffle or retry is broken: %s" % [seeds])

func _walk(number: int, seed_value: int, level: int) -> bool:
    var tag := " (stage %d, seed %d, level %d)" % [number,seed_value,level]
    var progress := ConfigFile.new()
    progress.set_value("progress","difficulty",level)
    progress.save("user://reverse_platformer_progress.cfg")
    Stage.course_seed = seed_value
    Stage.course = {"stage":number}
    Stage.keep_course = true
    Stage.bare = true # The road itself; gimmicks_smoke.gd walks it with its moving parts.
    var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    var player = stage.player
    var rig = player.camera_pivot
    var course: Dictionary = stage.get_meta("side_course")
    if not _check(course["seed"]==seed_value and course["level"]==level and stage.side_view and rig.side_view,"Stage must start in side view on the asked course"+tag): return false
    if not _check(stage.has_node("SideWorldBackdrop") and stage.has_node("SideFinishFlag"),"Painted world is missing"+tag): return false
    for picture in ["Painted_scene*","Painted_border*"]:
        if not _check(not stage.get_node("SideWorldBackdrop").find_children(picture,"MeshInstance3D",true,false).is_empty(),picture+" is missing"+tag): return false
    var gaps: Array = course["gaps"]
    var blocks: Array = course["blocks"]
    var ferries := get_nodes_in_group("moving_platforms")
    if not _check(ferries.size()==course["ferries"].size(),"Ferry count"+tag): return false
    var actors: Array[RID] = [player.get_rid()]
    for body in get_nodes_in_group("enemies")+ferries: actors.append(body.get_rid())
    var probe := func(z: float) -> Dictionary:
        var query := PhysicsRayQueryParameters3D.create(Vector3(0,8,z),Vector3(0,-7,z))
        query.exclude = actors
        return stage.get_world_3d().direct_space_state.intersect_ray(query)
    for i in range(int(Course.START)+1,int(Worlds.end_z(number,level))-1):
        var z := i+0.5
        if gaps.any(func(gap): return z>gap.x and z<gap.y) or blocks.any(func(block): return absf(block[0]-z)<1.2):
            continue
        var hit: Dictionary = probe.call(z)
        if not _check(not hit.is_empty() and absf(hit.position.y-stage.side_ground_height(z))<0.05,"Bad terrain collision at %s" % z+tag): return false
    for gap: Vector2 in gaps:
        if not _check(probe.call((gap.x+gap.y)*0.5).is_empty(),"A gap has an invisible floor"+tag): return false
    CaptainFall.now(self) # The last gate opens only then.
    for enemy in get_nodes_in_group("enemies"):
        enemy.set_physics_process(false)
        enemy.collision_layer = 0
        enemy.collision_mask = 0
    for hazard in get_nodes_in_group("hazards"):
        hazard.set_physics_process(false)
    # Same 1/60 s physics step, only run six times as fast as the clock.
    Engine.physics_ticks_per_second = 360
    Engine.max_physics_steps_per_frame = 48
    Engine.time_scale = 6.0
    # Height of whatever carries the player at z, or -INF over a hole.
    var top := func(z: float) -> float:
        for ferry: Node3D in ferries:
            if absf(z-ferry.position.z)<=FERRY_HALF: return ferry.position.y+Stage.FERRY.y*0.5
        for gap: Vector2 in gaps:
            if z>gap.x and z<gap.y: return -INF
        for block: Array in blocks:
            if absf(z-block[0])<=1.0: return stage.side_ground_height(block[0])+block[1]
        return stage.side_ground_height(z)
    var farthest: float = player.position.z
    var reached := false
    var stuck := 0
    var leaping := false # Once off the edge there is no turning back.
    var target: Node3D = null # The ferry a leap aims at, if any.
    var berths := {} # Where each ferry was a step ago.
    for frame in range(24000):
        var at: float = player.position.z
        var go := 1.0
        var ferry: Node3D = null # The one below the player.
        for item: Node3D in ferries:
            if absf(at-item.position.z)<=FERRY_HALF: ferry = item
        # Next edge of what is underfoot, and the next floor beyond it.
        var gap := Vector2.INF
        for item: Vector2 in gaps:
            if item.y>at and gap==Vector2.INF: gap = item
        if gap!=Vector2.INF and gap.y-gap.x>4.0:
            var edge: float = gap.x if ferry==null else ferry.position.z+FERRY_HALF
            var landing := gap.y
            var next: Node3D = null
            for item: Node3D in ferries:
                var near: float = item.position.z-FERRY_HALF
                if item!=ferry and near>at-0.5 and near<landing:
                    landing = near
                    next = item
            if leaping:
                if target!=null: go = clampf((target.position.z-at)*3.0,-1.0,1.0)
            elif player.is_on_floor():
                target = next
                # Like a player, never leap from the bank after a ferry that is leaving.
                var leaving: bool = ferry==null and next!=null and next.position.z>berths.get(next,INF)+0.001
                var steady: bool = landing-edge<=1.6 and not leaving
                if ferry!=null and not steady: go = clampf((ferry.position.z-at)*3.0,-1.0,1.0)
                elif ferry==null and at>gap.x-1.4 and not steady: go = 0.0
        for item: Node3D in ferries: berths[item] = item.position.z
        player.touch_axis = Vector2(go if absf(go)>0.15 else 0.0,0)
        var here: float = top.call(at)
        var ahead: float = top.call(at+1.0)
        if player.is_on_floor() and here>-INF and go>0.5 and (ahead==-INF or top.call(at+1.6)-here>0.5):
            player.touch_jump = true
            leaping = true
        await physics_frame
        if leaping and player.is_on_floor() and player.velocity.y<=0.0 and not player.touch_jump: leaping = false
        if not _check(absf(player.position.x)<0.001,"Player left the gameplay plane"+tag): return false
        if not _check(player.position.z>=farthest-8.0,"Fell and respawned near %s" % farthest+tag): return false
        stuck = 0 if player.position.z>farthest+0.01 else stuck+1
        farthest = maxf(farthest,player.position.z)
        if not _check(stuck<1500,"Stuck at %s, farthest %s" % [player.position,farthest]+tag): return false
        if stage.ended:
            reached = true
            break
    Engine.time_scale = 1.0
    Engine.physics_ticks_per_second = 60
    if not _check(reached and farthest>Worlds.end_z(number,level)-8.0,"Did not reach the gate: %s" % farthest+tag): return false
    if not _check(stage.checkpoint_position.z==course["checkpoints"][-1],"Latest checkpoint was not activated"+tag): return false
    # Falling must return to the last checkpoint, at its height, for some health.
    stage.ended = false
    player.touch_axis = Vector2.ZERO
    player.velocity = Vector3.ZERO
    player.grace = 0.0
    player.shield_hits = 0 # One may have been picked up on the way.
    var health: int = player.hp
    var hole: Vector2 = gaps[0]
    # The hero stands still after the gate, so start at the depth that counts.
    player.position = Vector3(0,-1.6 if Worlds.WORLDS[number].has("liquid") else -6.5,(hole.x+hole.y)*0.5)
    for i in range(120):
        await physics_frame
        if player.hp<health: break
    for i in range(3): await physics_frame
    if not _check(player.position.distance_to(stage.checkpoint_position)<0.3 and player.hp<health,"Recovery after a fall failed: %s, banner %s, health %d of %d" % [player.position,stage.checkpoint_position,player.hp,health]+tag): return false
    print("walked stage %d: %s" % [number,", ".join(PackedStringArray(course["order"]))])
    stage.queue_free()
    await process_frame
    return true
