extends SceneTree
var traps_seen := 0

func _initialize() -> void:
    call_deferred("_verify")

const SideStageOne = preload("res://scripts/side_stage_one.gd")

func _verify() -> void:
    # The counts below are for the normal course; a new player starts on easy.
    var progress := ConfigFile.new()
    progress.set_value("progress","difficulty",1)
    progress.save("user://reverse_platformer_progress.cfg")
    for seed_value in range(1,9):
        await _dressing(seed_value)
    assert(traps_seen>0,"No course had spikes to look at")
    await _play()
    print("SIDE_SAMPLE_SMOKE_OK: painted dressing, painted walkway of both views on the collision line of eight shuffled courses, shaded gaps, larger hero/guard silhouettes, HUD safe area, multitouch and actual combat defeat")
    quit(0)

func _dressing(seed_value: int) -> void:
    SideStageOne.course_seed = seed_value
    SideStageOne.keep_course = true
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    var sample = stage.get_node("SideArtSample")
    assert(stage.get_meta("side_art_sample",false))
    # The whole course is dressed from the painting, not only its start.
    var counts := {}
    var last_z := -INF
    var gaps: Array = stage.get_meta("side_course_gaps")
    var props := []
    for card: MeshInstance3D in sample.get_children():
        var id: String = card.material_override.albedo_texture.resource_path.get_file().get_basename()
        counts[id] = counts.get(id,0)+1
        last_z = maxf(last_z,card.position.z)
        assert(card.layers==4,"Side dressing leaks into the 3D view: "+id)
        # A prop rests on the walkway; greenery on the face hangs from its edge.
        var bounds: AABB = card.mesh.get_aabb()
        var ground: float = stage.side_ground_height(card.position.z)
        if id.begins_with("ivy") or id=="banner":
            assert(absf(card.position.y+bounds.end.y-ground)<0.4,"Hanging picture off the walkway edge at %s" % card.position.z)
            for spike: float in SideStageOne.course["spikes"]:
                assert(absf(card.position.z-spike)>bounds.size.z*0.5+1.0,"Picture hangs in front of the spikes at %s" % spike)
        else:
            assert(absf(card.position.y-ground)<0.15,"Painted prop off the ground: %s at %s" % [id,card.position.z])
            props.append([card.position.z,id])
            for gap: Vector2 in gaps:
                assert(card.position.z<=gap.x-2.0 or card.position.z>=gap.y+2.0,"Prop crowds a jump edge: %s at %s" % [id,card.position.z])
    for id in ["ivy_a","ivy_b","banner"]:
        assert(counts.get(id,0)>=4,"Painted cut-out missing from the course: "+id)
    for id in ["planter","urn","statue","lamp","brazier","barrel","crate","balustrade","roses","signpost","cypress_a","cypress_b"]:
        assert(counts.get(id,0)>=3,"Painted cut-out missing from the course: "+id)
    for id in ["lion","great_banner","flower_urn","fire_bowl","cargo","palisade","fountain","arch"]:
        assert(counts.get(id,0)>=(1 if id in ["fountain","arch"] else 3),"Painted cut-out missing from the course: "+id)
    var gates: Array = stage.find_children("CourseGate*","MeshInstance3D",true,false)
    assert(gates.size()>=2,"Castle gates missing from the middle layer")
    assert(stage.find_children("CourseFlowers","MeshInstance3D",true,false).size()==1,"Flower border missing")
    _painted_objects(stage)
    assert(last_z>220.0,"Dressing must reach the finish")
    props.sort()
    for i in range(1,props.size()):
        assert(props[i][1]!=props[i-1][1],"Same picture twice in a row at %s" % props[i][0])
    # The painted walkway must cover every stretch the player can stand on, at
    # the collision height, and leave each jump gap open with a shaded pit.
    var caps: Array = stage.find_children("PaintedCaps*","MeshInstance3D",true,false)
    var pits: Array = stage.find_children("PaintedPit*","MeshInstance3D",true,false)
    assert(pits.size()==gaps.size(),"Every jump gap needs its pit")
    for painted: MeshInstance3D in caps+pits+stage.find_children("PaintedWall*","MeshInstance3D",true,false):
        assert(painted.layers==4,"Painted walkway leaks into the 3D view")
    var covered := func(meshes: Array, z: float) -> Array:
        var tops := []
        for painted: MeshInstance3D in meshes:
            var box: AABB = painted.global_transform*painted.mesh.get_aabb()
            if z>box.position.z and z<box.end.z:
                var points: PackedVector3Array = painted.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
                var start: Vector3 = painted.global_transform*points[0]
                var end: Vector3 = painted.global_transform*points[1]
                tops.append(lerpf(start.y,end.y,(z-start.z)/(end.z-start.z)))
        return tops
    for gap: Vector2 in gaps:
        var z := (gap.x+gap.y)*0.5
        assert(covered.call(caps,z).is_empty(),"Painted walkway across the gap at %s" % z)
        assert(not covered.call(pits,z).is_empty(),"Gap without a pit at %s" % z)
    for step in range(0,int(SideStageOne.course["end"])*2-5):
        var z := step*0.5+0.25
        var open := false
        for gap: Vector2 in gaps:
            open = open or (z>gap.x and z<gap.y)
        if not open:
            var near := false
            for top: float in covered.call(caps,z):
                near = near or absf(top-0.05-stage.side_ground_height(z))<0.08
            assert(near,"No painted walkway at the collision height at %s" % z)
    # The painted walkway of the 3D view follows the same collision line.
    var scene: Node3D = stage.get_node("SideScene3D")
    for mesh: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
        assert(mesh.layers==2,"3D scene shows in the 2D view: "+mesh.name)
    var stones: Array = scene.find_children("SceneStone*","MeshInstance3D",true,false)
    for step in range(0,int(SideStageOne.course["end"])*2-5):
        var z := step*0.5+0.25
        var open := gaps.any(func(gap: Vector2): return z>gap.x and z<gap.y)
        var under := false
        for mesh: MeshInstance3D in stones:
            var arrays := mesh.mesh.surface_get_arrays(0)
            var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            # Four corners make one strip of the walkway; it may be cut along the way.
            # The upright faces beside a step are walls, not ground.
            for first in range(0,points.size(),6):
                if arrays[Mesh.ARRAY_NORMAL][first].y<0.5:
                    continue
                var from := points[first]
                var to := points[first+1]
                if z>minf(from.z,to.z) and z<maxf(from.z,to.z):
                    under = true
                    assert(absf(lerpf(from.y,to.y,(z-from.z)/(to.z-from.z))-stage.side_ground_height(z))<0.05,"3D walkway off the collision at %s" % z)
        assert(under!=open,"3D walkway and jump gaps disagree at %s" % z)
    stage.queue_free()
    await process_frame

# Banners, traps and water have a face for each view.
func _painted_objects(stage: Node) -> void:
    var layers := func(node: Node) -> Dictionary:
        var found := {}
        for mesh: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
            var painted: bool = String(mesh.name).begins_with("Painted")
            assert(mesh.layers==(4 if painted else 2),"Wrong view for %s of %s" % [mesh.name,node.name])
            found[painted] = true
        return found
    var checkpoints := get_nodes_in_group("course_checkpoints")
    assert(checkpoints.size()>=3)
    for area in checkpoints:
        assert(layers.call(area).size()==2,"Checkpoint needs its model and its picture")
        assert(area.get_node("Painted_checkpoint_off").visible and not area.get_node("Painted_checkpoint_on").visible)
    var area: Area3D = checkpoints[0]
    area.body_entered.emit(stage.player)
    assert(area.get_node("Painted_checkpoint_on").visible and not area.get_node("Painted_checkpoint_off").visible,"Reached banner stays furled")
    for ditch in stage.find_children("WaterDitch*","Area3D",true,false):
        assert(layers.call(ditch).size()==2)
    var traps := stage.find_children("SideSpikes*","Area3D",true,false)
    assert(traps.size()>=SideStageOne.course["spikes"].size(),"Spikes of the course are missing")
    traps_seen += traps.size()
    for trap in traps:
        assert(layers.call(trap).size()==2,"Spikes need their model and their picture")
        var heights := {}
        for state in [0.1,0.6]:
            trap.elapsed = state*trap.period-trap.phase
            for i in range(20):
                trap._update_phase()
            heights[trap.active] = trap.painted_spikes.position.y
        assert(heights[true]-heights[false]>0.4,"Painted blades must rise only while they hurt")
    assert(stage.get_node("SideFinishFlag").layers==4)
    assert(stage.get_node_or_null("CourtyardEnvironmentVisual")==null,"The old modelled yard is back under the painted one")

func _play() -> void:
    root.size = Vector2i(1280,720)
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    var floor_mesh: MeshInstance3D = stage.get_node("SideScene3D").find_children("SceneStone*","MeshInstance3D",true,false)[1]
    var normals: PackedVector3Array = floor_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
    assert(normals[0].y > 0.99,"The walkway must face the sky to catch the shadows")
    var guard = stage.get_node("Guard_7")
    assert(guard.detail_animation.has_animation("walk") and guard.detail_animation.has_animation("attack"))
    assert(guard.visual_root.get_node("EnemyRig").scene_file_path.ends_with("foe_guard.glb"))
    assert(guard.visual_root.find_child("Skeleton3D",true,false).get_bone_count()>=10)
    stage.player._update_side_presentation()
    assert(stage.player.visual_root.scale.is_equal_approx(Vector3.ONE))
    assert(stage.player.visual_root.get_node("KnightModel").scale.x >= 0.99)
    assert(guard.visual_root.get_node("EnemyRig").scale.x >= 0.95)
    assert(absf(stage.player.visual_root.rotation.y)>0.5)
    assert(stage.hp_bar.get_theme_stylebox("fill").bg_color.r>0.7)
    for dimensions in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(2400,1080)]:
        root.size = dimensions
        for i in range(3): await process_frame
        var view := root.get_visible_rect()
        for node in ["UI/HealthPanel","UI/Controls/Actions/Jump","UI/Controls/Actions/Block","UI/Controls/Actions/Attack","UI/Controls/Joystick"]:
            assert(view.encloses(stage.get_node(node).get_global_rect()),"Clipped HUD at "+str(dimensions)+": "+node)
    var safe := Rect2(Vector2(70,24),root.get_visible_rect().size-Vector2(110,48))
    stage._layout_mobile_interface(safe)
    for node in ["UI/HealthPanel","UI/Controls/Actions/Attack","UI/Controls/Joystick"]:
        assert(safe.encloses(stage.get_node(node).get_global_rect()),"Safe-area layout ignored")
    var joystick = stage.get_node("UI/Controls/Joystick")
    var stick := InputEventScreenTouch.new()
    stick.index=0
    stick.pressed=true
    stick.position=joystick.size*0.5+Vector2(60,0)
    joystick._gui_input(stick)
    var jump = stage.get_node("UI/Controls/Actions/Jump")
    var block = stage.get_node("UI/Controls/Actions/Block")
    var tap := InputEventScreenTouch.new()
    tap.index=1
    tap.pressed=true
    tap.position=jump.get_global_rect().get_center()
    jump._input(tap)
    assert(stage.player.touch_jump and stage.player.touch_axis.x>0.2,"Movement + jump touch failed")
    tap.pressed=false
    tap.position=Vector2.ZERO
    jump._input(tap)
    tap.index=2
    tap.pressed=true
    tap.position=block.get_global_rect().get_center()
    block._input(tap)
    assert(stage.player.touch_block and stage.player.touch_axis.x>0.2,"Movement + block touch failed")
    tap.pressed=false
    tap.position=Vector2.ZERO
    block._input(tap)
    assert(not stage.player.touch_block and block.pointer==-1,"Outside release stuck")
    stick.pressed=false
    joystick._input(stick)
    # Use the real attack selection, range, HP and defeat path against the guard.
    stage.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemies"):
        enemy.set_physics_process(false)
    stage.player.position=Vector3(0,0.93,6)
    stage.player.rotation.y=0
    guard.position=Vector3(0,0.93,8)
    await physics_frame
    var hp: int = guard.hp
    stage.player.attack()
    assert(guard.hp<hp,"Detailed guard did not receive the actual player attack")
    await create_timer(0.5).timeout
    stage.player.attack()
    await create_timer(0.5).timeout
    stage.player.attack()
    await create_timer(0.5).timeout
    assert(stage.enemies_defeated>0,"Detailed guard defeat path failed")
    stage.queue_free()
    await process_frame
