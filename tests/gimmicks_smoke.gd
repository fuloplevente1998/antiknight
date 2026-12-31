extends SceneTree
# The playful parts of stages 2-10: fairly placed on every course, each does
# what it says, and one course of each stage is walked to the gate with all of
# them at work. Optional arguments pick the stages and the difficulty to walk:
# -- 2 3 level=2

const Course = preload("res://scripts/side_world_course.gd")
const Stage = preload("res://scripts/side_world_stage.gd")
const Worlds = preload("res://scripts/side_worlds.gd")
const Plan = preload("res://scripts/gimmick_plan.gd")
const Gimmick = preload("res://scripts/gimmick.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const FERRY_HALF := 1.25
const PLANK_HALF := 0.85

var stage: Node3D
var player: CharacterBody3D
var tag := ""

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message+tag)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    var numbers := []
    var level := 0
    for text in OS.get_cmdline_user_args():
        if text.is_valid_int(): numbers.append(int(text))
        elif text.begins_with("level="): level = int(text.trim_prefix("level="))
    if numbers.is_empty(): numbers = range(2,11)
    for number: int in numbers:
        for each in range(3):
            if not _fair(number,each): return
        await _open(number,200+number,level)
        if not await _works(): return
        await _close()
        await _open(number,200+number,level)
        if not await _walk(): return
        await _close()
    print("GIMMICKS_SMOKE_OK: stages %s, 60 fair plans on each difficulty, every kind at work, level %d walked to the gate" % [numbers,level])
    quit(0)

func _fair(number: int, level: int) -> bool:
    var mix: Dictionary = Plan.MIX[number]
    # Most gaps of the sky stage already have a ferry: gates fill the count.
    var least := 4 if number==6 else 3
    var share := 0.95 if number==6 else 0.85
    var laid := 0
    var asked := 0
    for seed_value in range(60):
        tag = " (stage %d, seed %d, level %d)" % [number,seed_value,level]
        var course: Dictionary = Course.compose(number,seed_value,level)
        var plan: Array = course["gimmicks"]
        if not _check(str(plan)==str(Plan.draw(course)),"Same course, different plan"): return false
        for kind: String in mix: asked += mix[kind][level]
        laid += plan.size()
        if not _check(plan.size()>=least,"Hardly any playful parts: %d" % plan.size()): return false
        for i in range(plan.size()):
            var item: Dictionary = plan[i]
            if i>0 and not _check(item["z0"]>=plan[i-1]["z1"],"Two parts overlap"): return false
            for gap: Vector2 in course["gaps"]:
                var over: bool = absf(gap.x-item["z0"])<0.01 and absf(gap.y-item["z1"])<0.01
                if not _check(over or gap.y<=item["z0"] or gap.x>=item["z1"],"%s half over a gap" % item["kind"]): return false
            for banner: float in course["checkpoints"]:
                if not _check(banner<item["z0"]-0.5 or banner>item["z1"]+0.5,"%s on a checkpoint" % item["kind"]): return false
    tag = " (stage %d, level %d)" % [number,level]
    return _check(laid>=asked*share,"Too few playful parts: %d of %d" % [laid,asked])

func _open(number: int, seed_value: int, level: int) -> void:
    tag = " (stage %d, seed %d, level %d)" % [number,seed_value,level]
    var progress := ConfigFile.new()
    progress.set_value("progress","difficulty",level)
    progress.save("user://reverse_platformer_progress.cfg")
    Stage.course_seed = seed_value
    Stage.course = {"stage":number}
    Stage.keep_course = true
    stage = load("res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    player = stage.player
    CaptainFall.now(self)
    for enemy in get_nodes_in_group("enemies"):
        enemy.set_physics_process(false)
        enemy.collision_layer = 0
        enemy.collision_mask = 0
    for hazard in get_nodes_in_group("hazards"): hazard.set_physics_process(false)

func _close() -> void:
    Engine.time_scale = 1.0
    Engine.physics_ticks_per_second = 60
    stage.queue_free()
    await process_frame

func _put(z: float, height := 0.0) -> void:
    player.position = Vector3(0,stage.side_ground_height(z)+1.02+height,z)
    player.velocity = Vector3.ZERO
    player.touch_axis = Vector2.ZERO
    player.hp = player.max_hp
    player.grace = 0.0
    player.shield_hits = 0

func _wait(steps: int) -> void:
    for i in range(steps): await physics_frame

func _works() -> bool:
    var seen := {}
    for part: Node3D in get_nodes_in_group("gimmicks"):
        if seen.has(part.kind): continue
        seen[part.kind] = true
        var from: float = part.item["z0"]
        var to: float = part.item["z1"]
        match part.kind:
            "gate":
                part.time = 0.0
                _put(from-1.0)
                player.touch_axis = Vector2(1,0)
                await _wait(60)
                if not _check(not part.open and player.position.z<part.position.z-0.5,"A closed gate must stop the hero"): return false
                part.time = part.period*0.5
                await _wait(75)
                if not _check(player.position.z>part.position.z+0.5,"A sunk gate must let the hero pass: %s" % player.position.z): return false
                _put(part.position.z)
                await _wait(int(part.period*60.0)+20)
                if not _check(part.open and absf(player.position.y-stage.side_ground_height(part.position.z)-1.0)<0.2,"A gate must not rise under the hero"): return false
            "gust":
                _put(from-0.6)
                await _wait(10)
                var stood := player.position.z
                part.time = 0.4
                await _wait(20)
                if not _check(part.active and absf(player.wind)>0.4 and absf(player.position.z-stood)<0.02,"The gust must blow, but only move a leaping hero: %s" % [[part.active,player.wind,player.position,from]]): return false
                var before := player.position.z
                _put(from-0.6,1.5)
                await _wait(25)
                if not _check((player.position.z-before)*part.push>0.05,"The gust must push the leaping hero"): return false
                part.time = 3.0
                await _wait(3)
                if not _check(is_zero_approx(player.wind),"The gust must die down"): return false
                _put(from-8.0)
                await _wait(3)
            "ice":
                _put(part.position.z-1.5)
                await _wait(20)
                if not _check(is_equal_approx(player.surface_acceleration,0.2),"Ice must be slippery"): return false
                _put(to+2.0)
                await _wait(20)
                if not _check(is_equal_approx(player.surface_acceleration,1.0),"Firm ground must not be slippery"): return false
            "melt","crumble":
                var middle: float = (part.item["near"]+part.item["far"])*0.5
                _put(part.position.z)
                player.position.y = middle+1.3
                await _wait(30)
                if not _check(player.is_on_floor() and absf(player.position.y-middle-1.0)<0.25 and part.since>=0.0,"The bridge must carry the hero: %s" % (player.position.y-middle)): return false
                await _wait(int(part.period*60.0)+20)
                if not _check(not part.open and player.position.y<middle+0.8,"The bridge must give way under him"): return false
                _put(from-6.0)
                await _wait(240)
                if not _check(part.open and part.since<0.0,"The bridge must come back"): return false
            "spout","steam":
                var ground: float = part.position.y
                part.time = 0.1
                _put(part.position.z)
                player.position.y = ground+1.3
                var kept: int = player.hp
                await _wait(6)
                if not _check(player.hp==kept,"A quiet vent must not hurt"): return false
                part.time = part.period-0.95
                for i in range(20):
                    player.position = Vector3(0,ground+1.3,part.position.z)
                    player.velocity = Vector3.ZERO
                    await physics_frame
                if not _check(part.active and player.hp<kept and player.hp>=kept-26,"A blowing vent must hurt once: %d" % player.hp): return false
            "torch":
                _put(part.position.z)
                await _wait(5)
                if not _check(part.taken and stage.get_node("Gimmicks").torch>10.0,"The torch must be taken along"): return false
            "bush":
                _put(part.position.z)
                await _wait(5)
                var guards := get_nodes_in_group("enemies").filter(func(foe): return "sight" in foe and foe.archetype!="captain")
                if not _check(part.inside and guards.all(func(foe): return foe.sight<0.2),"The bush must hide the hero"): return false
                player.attack_performed.emit()
                await _wait(2)
                if not _check(guards.all(func(foe): return foe.sight>0.5),"A blow must give him away"): return false
            "catapult":
                _put(part.position.z)
                part.since = part.period-0.05
                var kept: int = player.hp
                await _wait(60)
                if not _check(part.active and player.hp==kept,"The shot must be shown first"): return false
                await _wait(60)
                if not _check(player.hp<kept,"The shot must hurt whoever stays"): return false
    return true

# Along the middle in the 2D view: waits for its moment, then goes.
func _walk() -> bool:
    var course: Dictionary = stage.get_meta("side_course")
    var gaps: Array = course["gaps"]
    var blocks: Array = course["blocks"]
    var parts := get_nodes_in_group("gimmicks")
    var ferries := get_nodes_in_group("moving_platforms")
    var end := Worlds.end_z(course["stage"],course["level"])
    # Same 1/60 s physics step, only run six times as fast as the clock.
    Engine.physics_ticks_per_second = 360
    Engine.max_physics_steps_per_frame = 48
    Engine.time_scale = 6.0
    var half := func(ferry: Node3D) -> float: return PLANK_HALF if ferry.name=="SwingBridge" else FERRY_HALF
    var spanned := func(gap: Vector2) -> Node3D:
        for part: Node3D in parts:
            if absf(part.item["z0"]-gap.x)<0.01 and absf(part.item["z1"]-gap.y)<0.01: return part
        return null
    var top := func(z: float) -> float:
        for ferry: Node3D in ferries:
            if absf(z-ferry.global_position.z)<=half.call(ferry): return ferry.global_position.y
        for gap: Vector2 in gaps:
            if z>gap.x and z<gap.y:
                var part: Node3D = spanned.call(gap)
                if part!=null and part.kind in ["melt","crumble"] and part.open: return lerpf(part.item["near"],part.item["far"],(z-gap.x)/(gap.y-gap.x))
                return -INF
        for block: Array in blocks:
            if absf(z-block[0])<=1.0: return stage.side_ground_height(block[0])+block[1]
        return stage.side_ground_height(z)
    var farthest: float = player.position.z
    var stuck := 0
    var leaping := false
    var target: Node3D = null
    var berths := {}
    var falls := 0
    for frame in range(36000):
        player.hp = player.max_hp
        var at: float = player.position.z
        var go := 1.0
        var ferry: Node3D = null
        for item: Node3D in ferries:
            if absf(at-item.global_position.z)<=half.call(item): ferry = item
        var gap := Vector2.INF
        for item: Vector2 in gaps:
            if item.y>at and gap==Vector2.INF: gap = item
        var span: Node3D = spanned.call(gap) if gap!=Vector2.INF else null
        var wait := false
        for part: Node3D in parts:
            var ahead: float = part.position.z-at
            match part.kind:
                "gate": wait = wait or (ahead>0.0 and ahead<1.9 and not (part.open and (ahead<1.3 or fposmod(part.time,part.period)<part.period*0.7)))
                "steam": wait = wait or (ahead>0.5 and ahead<1.9 and fposmod(part.time,part.period)>part.period-2.4)
                "spout","gust":
                    var edge: float = part.item["z0"]-at
                    var calm: bool = fposmod(part.time,part.period)<part.period-3.0 if part.kind=="spout" else fposmod(part.time,part.period)>2.2 and fposmod(part.time,part.period)<3.2
                    wait = wait or (edge>0.0 and edge<1.6 and not calm)
        if span!=null and span.kind=="wheel":
            # Board a paddle that comes up, step off as it comes down.
            var deck: Node3D = null
            for item: Node3D in span._decks:
                if absf(at-item.global_position.z)<=0.95 and player.position.y-0.9>item.global_position.y-0.3: deck = item
            if leaping and target!=null: go = clampf((target.global_position.z-at)*3.0,-1.0,1.0)
            elif leaping: go = 1.0
            elif player.is_on_floor() and deck!=null:
                go = clampf((deck.global_position.z-at)*3.0,-1.0,1.0)
                if deck.position.z>1.5 and deck.position.y<1.3 or deck.position.z>2.1:
                    target = null
                    go = 1.0
                    leaping = true
                    player.touch_jump = true
            elif player.is_on_floor() and at>gap.x-1.2 and at<gap.x+0.2:
                go = 1.0 if at<gap.x-0.35 else 0.0
                for item: Node3D in span._decks:
                    if go==0.0 and item.position.z<-1.5 and item.position.y>-0.9 and item.position.y<0.1:
                        target = item
                        leaping = true
                        go = 1.0
                        player.touch_jump = true
        elif gap!=Vector2.INF and (gap.y-gap.x>4.0 or (span!=null and span.kind=="plank")) and not (span!=null and span.kind in ["melt","crumble"]):
            var edge: float = gap.x if ferry==null else ferry.global_position.z+half.call(ferry)
            var landing := gap.y
            var next: Node3D = null
            for item: Node3D in ferries:
                var near: float = item.global_position.z-half.call(item)
                if item!=ferry and near>at-0.5 and near<landing:
                    landing = near
                    next = item
            if leaping:
                if target!=null: go = clampf((target.global_position.z-at)*3.0,-1.0,1.0)
            elif player.is_on_floor():
                target = next
                var leaving: bool = ferry==null and next!=null and next.global_position.z>berths.get(next,INF)+0.001
                var steady: bool = landing-edge<=1.6 and not leaving
                if ferry!=null and not steady: go = clampf((ferry.global_position.z-at)*3.0,-1.0,1.0)
                elif ferry==null and at>gap.x-1.4 and not steady: go = 0.0
        if wait and player.is_on_floor() and not leaping: go = 0.0
        for item: Node3D in ferries: berths[item] = item.global_position.z
        player.touch_axis = Vector2(go if absf(go)>0.15 else 0.0,0)
        var here: float = top.call(at)
        var before: float = top.call(at+1.0)
        if player.is_on_floor() and here>-INF and go>0.5 and not leaping and not (span!=null and span.kind=="wheel" and at>gap.x-1.3) and (before==-INF or top.call(at+1.6)-here>0.5):
            player.touch_jump = true
            leaping = true
        await physics_frame
        if leaping and player.is_on_floor() and player.velocity.y<=0.0 and not player.touch_jump: leaping = false
        if player.position.z<farthest-7.0 and stuck>=0:
            falls += 1 # Back at the banner: a missed leap costs health, not the run.
            print("fell near %.1f%s" % [farthest,tag])
            farthest = player.position.z
            leaping = false
            if not _check(falls<4,"Keeps falling near %s" % farthest): return false
        stuck = 0 if player.position.z>farthest+0.01 else stuck+1
        farthest = maxf(farthest,player.position.z)
        if not _check(stuck<2400,"Stuck at %s, farthest %s, next %s" % [player.position,farthest,span.name if span!=null else "-"]): return false
        if stage.ended: break
    if not _check(stage.ended and farthest>end-8.0,"Did not reach the gate: %s" % farthest): return false
    print("walked%s: %d parts, %d falls, %.0f s" % [tag,parts.size(),falls,stage.elapsed if "elapsed" in stage else 0.0])
    return true
