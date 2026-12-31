extends SceneTree
# Stars, the save and the stage summary: old saves survive, nothing earned is
# lost, and the screen fits lying down and upright.

const Progress = preload("res://scripts/progress.gd")
const SideCourse = preload("res://scripts/side_course.gd")
const SideWorlds = preload("res://scripts/side_worlds.gd")
const WorldCourse = preload("res://scripts/side_world_course.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const PATH := "user://reverse_platformer_progress.cfg"

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok

func _verify() -> void:
    root.size = Vector2i(1280,720)
    if not _saves() or not _rules() or not _par_times() or not _locks(): return
    if not await _played(): return
    if not await _last_stage(): return
    if not await _menus(): return
    DirAccess.remove_absolute(PATH)
    print("PROGRESS_SMOKE_OK: old and broken saves, star rules, 30 par times, summary on a real stage, menus lying down and upright")
    quit(0)

func _write(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value("progress", key, values[key])
    file.save(PATH)

func _saved(key: String) -> Variant:
    var file := ConfigFile.new()
    file.load(PATH)
    return file.get_value("progress", key, null)

func _saves() -> bool:
    DirAccess.remove_absolute(PATH)
    var state := Progress.read()
    if not _check(state["unlocked_stage"]==1 and state["difficulty"]==0 and state["open_level"]==0 and state["side_view"] and state["stars"].size()==15 and Progress.total_stars()==0,"Empty save must give the defaults"): return false
    _write({"unlocked_stage":7,"difficulty":2,"later":"kept"})
    state = Progress.read()
    if not _check(state["unlocked_stage"]==7 and state["difficulty"]==2 and state["stars"]==[1,1,1,1,1,1,0,0,0,0,0,0,0,0,0] and state["best_times"][6]==[0.0,0.0,0.0],"Old save did not load"): return false
    Progress.record_run(3,2,100.0,1,2,0.3)
    if not _check(_saved("unlocked_stage")==7 and _saved("difficulty")==2 and _saved("later")=="kept","A result dropped old keys"): return false
    Progress.unlock(4)
    Progress.set_difficulty(0)
    if not _check(Progress.unlocked_stage()==7 and Progress.difficulty()==0 and Progress.stars(3)==1 and _saved("later")=="kept","Saving a key dropped another one"): return false
    for bad in ["text",5,true,[],{},["x"],null,NAN]:
        _write({"unlocked_stage":bad,"difficulty":bad,"stars":bad,"star3_time":bad,"star3_flawless":bad,"best_times":bad})
        state = Progress.read()
        var number: bool = bad is int
        if not _check(state["unlocked_stage"]==(5 if number else 1) and state["difficulty"]==(2 if number else (0 if bad==null else 1)) and Progress.total_stars()==(4 if number else 0) and state["star3_time"].count(false)==15 and state["best_times"][9]==[0.0,0.0,0.0],"Broken value not defaulted: %s" % [bad]): return false
    _write({"stars":["7",3.5,99,true],"star3_time":[1,"yes",true],"best_times":[["a",-4.0,INF],7,[12,13.5]]})
    state = Progress.read()
    if not _check(state["stars"]==[0,0,3,0,0,0,0,0,0,0,0,0,0,0,0] and state["star3_time"][0]==false and state["star3_time"][2]==true,"Broken list items not defaulted"): return false
    return _check(state["best_times"][0]==[0.0,0.0,0.0] and state["best_times"][1]==[0.0,0.0,0.0] and state["best_times"][2]==[12.0,13.5,0.0],"Broken times not defaulted: %s" % [state["best_times"]])

func _rules() -> bool:
    DirAccess.remove_absolute(PATH)
    var state := Progress.read()
    var par := Progress.par_time(2,1)
    var run := Progress.apply_run(state,2,1,par+0.1,7,10,0.69)
    if not _check(run["stars"]==1 and not run["time_done"] and not run["flawless_done"],"A plain finish is one star"): return false
    run = Progress.apply_run(state,2,1,par+0.1,8,10,0.3)
    if not _check(run["stars"]==3 and run["new_stars"]==2,"Enough guards is the second star"): return false
    run = Progress.apply_run(state,2,1,par,0,10,0.69)
    if not _check(run["stars"]==3 and run["time_done"] and not run["flawless_done"],"Exactly par counts, weary blocks the third"): return false
    run = Progress.apply_run(state,2,1,par+50.0,0,10,0.7)
    if not _check(run["stars"]==7 and run["new_stars"]==4,"The third star must add up over two runs"): return false
    run = Progress.apply_run(state,2,1,999.0,0,10,0.3)
    if not _check(run["stars"]==7 and run["new_stars"]==0 and run["time_done"] and run["flawless_done"] and not run["record"] and is_equal_approx(run["best"],par),"Something earned was lost"): return false
    run = Progress.apply_run(state,2,1,par-20.0,0,10,0.3)
    if not _check(run["record"] and is_equal_approx(run["best"],par-20.0),"Best time did not improve"): return false
    run = Progress.apply_run(state,2,2,400.0,0,10,0.3)
    if not _check(run["record"] and run["best"]==400.0 and run["stars"]==7 and state["best_times"][1][1]<par-19.0,"Best times are kept per difficulty"): return false
    run = Progress.apply_run(state,3,0,Progress.par_time(3,0)+0.1,0,5,0.8)
    if not _check(run["stars"]==1 and run["flawless_done"] and not run["time_done"],"Health alone is not the third star"): return false
    run = Progress.apply_run(state,3,2,Progress.par_time(3,2),0,5,0.3)
    if not _check(run["stars"]==5,"The halves may come from different difficulties"): return false
    Progress.record_run(1,0,50.0,3,3,0.8)
    Progress.record_run(1,0,60.0,0,3,0.3)
    return _check(Progress.stars(1)==7 and Progress.read()["best_times"][0][0]==50.0 and Progress.total_stars()==3,"The save lost a star or a best time")

func _par_times() -> bool:
    for number in range(1,11):
        for level in range(3):
            var course: Dictionary = SideCourse.compose(1,level) if number==1 else WorldCourse.compose(number,1,level)
            var length := Progress.length(number,level)
            var par := Progress.par_time(number,level)
            if not _check(length==course["end"] and par>0.0 and absf(par-length/[1.44,2.0,2.55][level]-[12.0,16.0,20.0][level])<=0.051,"Par time is off on stage %d level %d" % [number,level]): return false
    return _check(Progress.par_time(1,0)==168.3 and Progress.par_time(10,2)==snappedf(896.0/2.55+20.0,0.1),"Par times differ from the plan")

func _load(number: int) -> Node:
    var stage = load("res://scenes/main.tscn" if number==1 else "res://scenes/stage%d.tscn" % number).instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    for group in ["enemies","hazards"]:
        for actor in get_nodes_in_group(group): actor.process_mode = Node.PROCESS_MODE_DISABLED
    return stage

func _unload(stage: Node) -> void:
    paused = false
    stage.queue_free()
    await process_frame
    await process_frame

# Each difficulty opens only after the whole game on the one before it.
func _locks() -> bool:
    DirAccess.remove_absolute(PATH)
    Progress.set_side_view(false)
    if not _check(not Progress.side_view() and Progress.difficulty()==0 and Progress.next_level(0)==0,"The view of a new player opened a difficulty"): return false
    Progress.set_difficulty(2)
    if not _check(Progress.difficulty()==0,"A locked difficulty could be chosen"): return false
    for number in range(1,10):
        Progress.record_run(number,0,500.0,0,5,0.1)
        Progress.unlock(number+1)
    if not _check(Progress.unlocked_stage()==10 and Progress.open_level()==0,"Nine stages opened the next difficulty"): return false
    if not _check(Progress.record_run(10,0,500.0,0,5,0.1)["opened"]==1 and Progress.next_level(0)==1 and Progress.next_level(1)==0,"Easy did not open normal"): return false
    if not _check(Progress.record_run(10,0,400.0,0,5,0.1)["opened"]==-1,"Normal opened twice"): return false
    # The road past the citadel: open at once, also for who won it before there was one.
    if not _check(Progress.unlocked_stage()==11,"A winner of the citadel must find the harbour open"): return false
    for number in range(11,16):
        Progress.unlock(number)
        if not _check(Progress.record_run(number,0,500.0,0,5,0.1)["opened"]==-1,"Only the citadel opens a difficulty"): return false
    Progress.unlock(16)
    if not _check(Progress.unlocked_stage()==15,"There is no sixteenth stage"): return false
    Progress.set_difficulty(1)
    if not _check(Progress.difficulty()==1 and Progress.unlocked_stage()==1 and Progress.total_stars()==15,"Normal must start at stage one and keep the stars"): return false
    Progress.unlock(3)
    Progress.set_difficulty(0)
    if not _check(Progress.unlocked_stage()==15 and Progress.reach(1)==3 and not Progress.side_view(),"The levels lost their own stages"): return false
    Progress.set_difficulty(1)
    if not _check(Progress.record_run(10,1,500.0,0,5,0.1)["opened"]==2 and Progress.next_level(1)==2,"Normal did not open hard"): return false
    # A test round plays anything and writes nothing.
    var saved := FileAccess.get_file_as_string(PATH)
    Progress.visit = {"difficulty":2,"side_view":true}
    Progress.record_run(4,2,9.0,5,5,1.0)
    Progress.unlock(9)
    var kept := FileAccess.get_file_as_string(PATH)==saved and Progress.difficulty()==2 and Progress.side_view()
    Progress.visit = {}
    if not _check(kept and Progress.difficulty()==1,"The self test touched the save"): return false
    # Old saves keep what they played.
    _write({"unlocked_stage":5,"difficulty":0,"best_times":[[0.0,80.0,0.0]]})
    return _check(Progress.open_level()==1 and Progress.reach(1)==5 and Progress.reach(2)==1,"An old save lost its difficulty")

func _played() -> bool:
    _write({"unlocked_stage":2,"difficulty":1})
    var stage = await _load(2)
    for i in range(30): await physics_frame
    var before: float = stage.run_time
    if not _check(before>0.4 and before<1.0,"The run clock is not running: %s" % before): return false
    stage._open_stage_panel()
    for i in range(30): await physics_frame
    if not _check(stage.run_time==before,"The clock runs in the pause"): return false
    stage._close_stage_panel()
    var player = stage.player
    player.grace = 0.0
    player.shield_hits = 1
    player.take_damage(10)
    if not _check(player.hp==player.max_hp,"A warded blow counts as damage"): return false
    # Defeat: nothing is recorded and the old end screen stays.
    var saved := FileAccess.get_file_as_string(PATH)
    player.grace = 0.0
    player.take_damage(10000)
    if not _check(stage.ended and stage.result_screen==null and stage.status_label.visible and FileAccess.get_file_as_string(PATH)==saved,"A defeat must record nothing"): return false
    before = stage.run_time
    for i in range(10): await physics_frame
    if not _check(stage.run_time==before,"The clock runs after the end"): return false
    await _unload(stage)
    stage = await _load(2)
    if not _check(stage.run_time<0.2 and stage.enemies_defeated==0 and stage.result_screen==null,"A new run did not start clean"): return false
    stage._on_goal_body_entered(stage.player)
    if not _check(not stage.ended,"The captain of stage 2 can be skipped"): return false
    CaptainFall.now(self)
    for enemy in get_nodes_in_group("enemies"): enemy.take_damage(10000)
    for i in range(30): await physics_frame
    stage._on_goal_body_entered(stage.player)
    stage._on_goal_body_entered(stage.player)
    var screen: Control = stage.result_screen
    if not _check(screen!=null and stage.ended and stage.find_children("StageResult","Control",true,false).size()==1,"No summary at the goal"): return false
    var run: Dictionary = screen.result
    if not _check(run["stars"]==7 and run["defeated"]==stage.enemies_total and run["total"]==stage.enemies_total and run["time"]>0.0 and run["par"]==Progress.par_time(2,1) and run["best"]==run["time"],"Wrong summary: %s" % [run]): return false
    if not _check(screen.panel.get_node("Heading").text=="2. PÁLYA TELJESÍTVE" and screen.panel.get_node("StageName").text=="A KIRÁLYI KERTEK" and screen.panel.get_node("Guards").text=="%d / %d" % [run["total"],run["total"]] and screen.panel.get_node("Star3").get_meta("earned"),"Summary texts are wrong"): return false
    if not _check(Progress.stars(2)==7 and Progress.unlocked_stage()==3 and Progress.read()["best_times"][1][1]==run["time"],"The result was not saved"): return false
    if not await _fits(stage,[stage.next_button,stage.restart_button,stage.home_button]): return false
    await _unload(stage)
    return true

func _last_stage() -> bool:
    _write({"unlocked_stage":10,"difficulty":0})
    var stage = await _load(10)
    stage._on_goal_body_entered(stage.player)
    if not _check(not stage.ended and stage.result_screen==null and Progress.stars(10)==0,"The captain can be skipped"): return false
    stage.player.hp = 1
    CaptainFall.now(self)
    stage._on_goal_body_entered(stage.player)
    if not _check(stage.result_screen!=null and Progress.stars(10)==1 and Progress.open_level()==1 and Progress.reach(1)==1 and stage.result_screen.panel.get_node("StageName").text=="ÚJ NEHÉZSÉG NYÍLT: NORMÁL" and stage.result_screen.panel.get_node("Heading").text=="A KAPITÁNY LEGYŐZVE\nA HERCEGNŐ VÁRA A TIÉD!" and stage.next_button.visible,"The closing summary is wrong"): return false
    if not await _fits(stage,[stage.next_button,stage.restart_button,stage.home_button]): return false
    if not _check(Progress.unlocked_stage()==11,"The citadel did not open the harbour"): return false
    await _unload(stage)
    # The very last stage: nothing follows, and it opens no difficulty.
    _write({"unlocked_stage":15,"difficulty":0,"open_level":1,"reach":[15,1,1]})
    stage = await _load(15)
    stage._on_goal_body_entered(stage.player)
    if not _check(not stage.ended,"The last captain can be skipped"): return false
    CaptainFall.now(self)
    stage._on_goal_body_entered(stage.player)
    if not _check(stage.result_screen!=null and Progress.stars(15)>=1 and Progress.open_level()==1 and Progress.unlocked_stage()==15 and not stage.next_button.visible and stage.result_screen.panel.get_node("Heading").text.begins_with("A CSILLAGŐR LEGYŐZVE"),"The end of the last stage is wrong: %s" % [stage.result_screen.panel.get_node("Heading").text if stage.result_screen else ""]): return false
    if not await _fits(stage,[stage.restart_button,stage.home_button]): return false
    await _unload(stage)
    return true

# Inside the safe area and clear of the buttons, on several screens.
func _fits(stage: Node, buttons: Array) -> bool:
    for size in [Vector2i(1280,720),Vector2i(720,1280),Vector2i(1920,1080),Vector2i(1080,2160),Vector2i(1024,768),Vector2i(2400,1080)]:
        for notched in [false,true]:
            root.size = size
            await process_frame
            await process_frame
            var safe := Rect2(Vector2.ZERO,root.get_visible_rect().size)
            if notched:
                safe = safe.grow_individual(-60,-30,-60,-30) if size.x>size.y else safe.grow_individual(-12,-80,-12,-60)
                stage._layout_mobile_interface(safe)
            var panel: Rect2 = stage.result_screen.panel.get_global_rect()
            var tag := " at %s notched=%s: %s in %s" % [size,notched,panel,safe]
            if not _check(safe.grow(0.5).encloses(panel) and panel.size.x>300,"Summary leaves the screen"+tag): return false
            var heading: Control = stage.result_screen.panel.get_node("Heading")
            if not _check(heading.position.y+heading.size.y<=stage.result_screen.panel.get_node("StageName").position.y+4.0 and heading.size.x<=stage.result_screen.panel.size.x,"Heading is out of place: %s" % heading.get_rect()+tag): return false
            var rects: Array = [panel]
            for button: Button in buttons:
                var rect := button.get_global_rect()
                if not _check(button.visible and safe.grow(0.5).encloses(rect) and rects.all(func(other): return not rect.intersects(other)),"Button off screen or overlapping: %s %s" % [button.text,rect]+tag): return false
                rects.append(rect)
    root.size = Vector2i(1280,720)
    await process_frame
    return true

func _menus() -> bool:
    _write({"unlocked_stage":4,"stars":[7,3,1,0]})
    var title = load("res://scenes/title.tscn").instantiate()
    root.add_child(title)
    for size in [Vector2i(1280,720),Vector2i(720,1280),Vector2i(1920,1080),Vector2i(1080,2160)]:
        root.size = size
        title.stage_panel.visible = false
        for i in range(3): await process_frame
        var plate: PanelContainer = title.get_node("StarTotal")
        var rect := plate.get_global_rect()
        if not _check(plate.find_child("Count",true,false).text=="6 / 45" and root.get_visible_rect().encloses(rect),"Star total is wrong at %s" % size): return false
        for other: Control in [title._heading,title._play,title._stages,title.difficulty_button]:
            var area := other.get_global_rect()
            if other==title._heading: # Its box is wider than its words.
                var words: float = other.get_minimum_size().x
                area = Rect2(area.get_center().x-words*0.5,area.position.y,words,area.size.y)
            if not _check(not rect.intersects(area),"Star total covers the menu at %s" % size): return false
        title.stage_panel.visible = true
        for i in range(3): await process_frame
        for number in range(1,11):
            var card: Button = title.stage_panel.get_node("Stage%d" % number)
            if not _check(card.has_node("Stars")==(number<=4),"Stars belong to open stages only"): return false
            if number>4: continue
            var strip: Control = card.get_node("Stars")
            var box := strip.get_rect()
            for part in ["Badge","Flag","Caption","State"]:
                if card.has_node(part) and not _check(not box.intersects(card.get_node(part).get_rect()),"Stars cover %s on stage %d at %s" % [part,number,size]): return false
            var shown := 0
            for index in range(1,4):
                shown += int(strip.get_node("Star%d" % index).get_meta("earned"))
            if not _check(Rect2(Vector2.ZERO,card.size).encloses(box) and shown==[3,2,1,0][number-1],"Wrong stars on stage %d" % number): return false
    title.queue_free()
    await process_frame
    return true
