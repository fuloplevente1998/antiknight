extends SceneTree
const PaintedFoe = preload("res://scripts/painted_foe.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    # The longest courses carry the most scenery.
    var progress := ConfigFile.new()
    progress.set_value("progress","difficulty",2)
    progress.save("user://reverse_platformer_progress.cfg")
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    _painted_scene(stage,1)
    assert(stage.get_node_or_null("FortressGateVisual") != null)
    assert(stage.get_node("CourtyardHurdle0") is StaticBody3D)
    assert(stage.get_node_or_null("SideBackdrop") != null)
    assert(stage.get_node("Player/CameraPivot").camera.cull_mask == 5)
    assert(stage.get_node("Player").model_animation != null)
    for enemy in get_nodes_in_group("enemies"):
        if enemy.is_in_group("captains"):
            continue # A painted card (captains_smoke.gd), not a rig.
        if PaintedFoe.knows(enemy.archetype):
            assert(enemy is PaintedFoe and enemy._card != null and enemy._card.mesh != null, "A painted defender without its card")
            continue
        assert(enemy.visual_root.find_child("EnemyRig", true, false) != null, "Prior defender model lost")
    stage.queue_free()
    await process_frame
    for number in range(2,16):
        stage=load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        if stage.has_node("SideScene3D"):
            _painted_scene(stage,number)
        else:
            assert(stage.get_meta("uses_blender_scenery",false), "Missing biome decoration")
            assert(stage.find_child("World_*",true,false) != null)
            assert(stage.get_node("LandscapeShelf").material_override.albedo_texture != null, "Outside ground needs a texture on every stage")
        assert(stage.get_node_or_null("FortressGateVisual") != null)
        stage.queue_free()
        await process_frame
    print("WORLD_ART_SMOKE_OK: painted walkway, land, props and horizon on all ten stages, few triangles, gate and defenders")
    quit(0)

# The 3D view: painted pictures on plain surfaces from the start to the gate.
func _painted_scene(stage: Node, number: int) -> void:
    var scene: Node3D = stage.get_node("SideScene3D")
    var end: float = stage.StageGenerator.end_z(number,stage.difficulty_index)
    var triangles := 0
    var reach := {}
    for mesh: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
        for surface in range(mesh.mesh.get_surface_count()):
            var arrays := mesh.mesh.surface_get_arrays(surface)
            triangles += arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX]!=null else arrays[Mesh.ARRAY_VERTEX].size()/3
        var kind := String(mesh.name)
        for key in ["SceneStone","SceneKerb","LandscapeShelf","Scene_near","Scene_mid","Scene_undergrowth","Scene_far"]:
            if not kind.begins_with(key):
                continue
            var mat: Material = mesh.material_override if mesh.material_override != null else mesh.get_active_material(0)
            if key != "Scene_far":
                assert(mat is ShaderMaterial and mat.get_shader_parameter("paint") is Texture2D,"%s of stage %d has no painting" % [kind,number])
            var box: AABB = mesh.global_transform*mesh.mesh.get_aabb()
            var span: Vector2 = reach.get(key,Vector2(INF,-INF))
            reach[key] = Vector2(minf(span.x,box.position.z),maxf(span.y,box.end.z))
    assert(triangles<60000,"Painted 3D scene is too heavy on stage %d: %d" % [number,triangles])
    for key in ["SceneStone","SceneKerb","LandscapeShelf","Scene_near","Scene_mid","Scene_undergrowth","Scene_far"]:
        assert(reach.has(key),"Stage %d has no %s" % [number,key])
        if key != "Scene_far":
            assert(reach[key].x<5.0 and reach[key].y>end-5.0,"%s stops short on stage %d: %s" % [key,number,reach[key]])
    print("stage %d: %d triangles" % [number,triangles])
