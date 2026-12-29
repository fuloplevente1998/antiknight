extends SceneTree
func _initialize() -> void:
    call_deferred("_verify")

const SideStageOne = preload("res://scripts/side_stage_one.gd")

func _verify() -> void:
    for seed_value in range(1,9):
        await _dressing(seed_value)
    await _play()
    print("SIDE_SAMPLE_SMOKE_OK: painted dressing, painted walkway and terrace modules on the collision line of eight shuffled courses, shaded gaps, larger hero/guard silhouettes, HUD safe area, multitouch and actual combat defeat")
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
        if id.begins_with("ivy"):
            assert(absf(card.position.y+bounds.end.y-ground)<0.4,"Ivy off the walkway edge at %s" % card.position.z)
        else:
            assert(absf(card.position.y-ground)<0.15,"Painted prop off the ground: %s at %s" % [id,card.position.z])
            props.append([card.position.z,id])
            for gap: Vector2 in gaps:
                assert(card.position.z<=gap.x-2.0 or card.position.z>=gap.y+2.0,"Prop crowds a jump edge: %s at %s" % [id,card.position.z])
    for id in ["pot","crate","cypress_a","cypress_b","ivy_a","ivy_b","ivy_c"]:
        assert(counts.get(id,0)>=4,"Painted cut-out missing from the course: "+id)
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
    for step in range(0,445):
        var z := step*0.5+0.25
        var open := false
        for gap: Vector2 in gaps:
            open = open or (z>gap.x and z<gap.y)
        if not open:
            var near := false
            for top: float in covered.call(caps,z):
                near = near or absf(top-0.05-stage.side_ground_height(z))<0.08
            assert(near,"No painted walkway at the collision height at %s" % z)
    # The modelled terrace belongs to the 3D view alone and follows the collision.
    var modules := {}
    for model in stage.get_node("SideTerrace").get_children():
        if model.scene_file_path.is_empty():
            continue
        var id: String = model.scene_file_path.get_file().get_basename()
        modules[id] = modules.get(id,0)+1
        for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
            assert(mesh.layers==2,"Modelled terrace shows in the 2D view: "+id)
        if id!="stage1_terrace_ramp":
            assert(absf(model.position.y+3.12-stage.side_ground_height(model.position.z))<0.02,"Terrace module off the ground at %s" % model.position.z)
    for kind in ["straight","fill","end","ramp"]:
        assert(modules.get("stage1_terrace_"+kind,0)>=4,"Terrace module missing: "+kind)
    stage.queue_free()
    await process_frame

func _play() -> void:
    root.size = Vector2i(1280,720)
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    for i in range(3): await physics_frame
    var terrain = stage.get_node("SideTerrain0").get_child(1)
    var normals: PackedVector3Array = terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
    assert(normals[0].x < -0.99 and normals[12].y > 0.99,"Terrain normals must point toward camera and sky")
    var guard = stage.get_node("Guard_7")
    assert(guard.detail_animation.has_animation("walk") and guard.detail_animation.has_animation("attack"))
    assert(guard.visual_root.get_node("EnemyRig").scene_file_path.ends_with("enemy_guard_v2.glb"))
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
