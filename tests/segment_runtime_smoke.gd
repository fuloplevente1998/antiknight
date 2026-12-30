extends SceneTree

const EncounterDirectorScript = preload("res://scripts/encounter_director.gd")
const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")
const SegmentInstancerScript = preload("res://scripts/segment_instancer.gd")
const SegmentStreamerScript = preload("res://scripts/segment_streamer.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
const StageLayoutsScript = preload("res://scripts/stage_layouts.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func _verify() -> void:
    StageGenerator.streamed = true # The streamed 3D route stays available, but is no longer the default.
    if not _verify_director():
        return
    var instancer_ok: bool = await _verify_instancer()
    if not instancer_ok:
        return
    var streamer_ok: bool = await _verify_streamer()
    if not streamer_ok:
        return
    var biome_ok: bool = await _verify_biome_decor()
    if not biome_ok:
        return
    var tail_ok: bool = await _verify_tail_content()
    if not tail_ok:
        return
    var finish_ok: bool = await _verify_finish_line()
    if not finish_ok:
        return
    var signature_ok: bool = await _verify_signature_placements()
    if not signature_ok:
        return
    var parallax_ok: bool = await _verify_parallax()
    if not parallax_ok:
        return
    var ground_ok: bool = await _verify_ground_texture()
    if not ground_ok:
        return
    var kit_ok: bool = await _verify_gameplay_kit()
    if not kit_ok:
        return
    var apron_ok: bool = await _verify_lane_apron()
    if not apron_ok:
        return
    print("PASS: encounter director key elements and density, instancer node counts, streamer window for 10 stages, biome kit decor, populated tail on every stage, finish line at the real stage end, signature centerpieces placed and visible, parallax backdrop layers with kit textures in both views, stage floors carry their own ground texture pair, gameplay-kit trap/platform/checkpoint/goal models in place, lane apron skirt and side decor on stages 2 and 10")
    quit(0)

# Ground textures (KIT_MATRIX polish kit 3B): the long-stage floor
# slabs of stages 2 and 10 must carry the stage's own ground texture
# pair (diffuse + normal) on a world-triplanar material, so the
# biome ground reads as textured surface, not flat recipe colour.
func _verify_ground_texture() -> bool:
    var expected := {2: "ground_garden.png", 10: "ground_marble.png"}
    for number in expected.keys():
        var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        await process_frame
        if not _check(stage.segment_streamer != null, "Stage %d did not take the long path" % number):
            return false
        var floor_body = stage.find_child("GeneratedFloor*", true, false)
        if not _check(floor_body != null, "Stage %d has no generated floor slab" % number):
            return false
        var material: StandardMaterial3D = null
        for child in floor_body.get_children():
            if child is MeshInstance3D:
                material = (child as MeshInstance3D).material_override as StandardMaterial3D
        if not _check(material != null, "Stage %d floor slab has no override material" % number):
            return false
        if not _check(material.albedo_texture != null and material.albedo_texture.resource_path.ends_with(expected[number]), "Stage %d floor does not carry its ground texture %s" % [number, expected[number]]):
            return false
        if not _check(material.normal_enabled and material.normal_texture != null and material.normal_texture.resource_path.ends_with(expected[number].replace(".png", "_normal.png")), "Stage %d floor ground normal map missing" % number):
            return false
        if not _check(material.uv1_triplanar and material.uv1_world_triplanar, "Stage %d floor ground material is not world-triplanar" % number):
            return false
        stage.queue_free()
        await process_frame
    return true

# Parallax backdrops (KIT_MATRIX): every long stage builds a
# ParallaxBackdrop whose five side layers carry the stage's own kit
# textures on the side-only render layer, and whose three horizon
# cards carry the distant layers on the third-person-only layer.
func _verify_parallax() -> bool:
    var side_names := ["01Sky", "02Far", "03Middle", "04Near", "05Foreground"]
    var side_files := ["01_sky.webp", "02_far.webp", "03_middle.webp", "04_near.webp", "05_foreground.webp"]
    for number in [2, 10]:
        var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        await process_frame
        var backdrop = stage.get_node_or_null("ParallaxBackdrop")
        if not _check(backdrop != null, "Stage %d has no ParallaxBackdrop" % number):
            return false
        for i in range(side_names.size()):
            var group = backdrop.find_child("SideLayer%s" % side_names[i], true, false)
            if not _check(group != null, "Stage %d is missing side parallax layer %s" % [number, side_names[i]]):
                return false
            if not _check(group.get_child_count() == 3, "Stage %d side layer %s must hold 3 tiles, found %d" % [number, side_names[i], group.get_child_count()]):
                return false
            var tile = group.get_child(0) as MeshInstance3D
            if not _check(tile.layers == 4, "Stage %d side layer %s is not on the side-only render layer" % [number, side_names[i]]):
                return false
            var material = tile.material_override as StandardMaterial3D
            if not _check(material != null and material.albedo_texture != null and material.albedo_texture.resource_path.ends_with("stage%02d/%s" % [number, side_files[i]]), "Stage %d side layer %s does not carry its kit texture" % [number, side_names[i]]):
                return false
        for i in range(3):
            var card = backdrop.find_child("ParallaxHorizon%s" % side_names[i], true, false) as MeshInstance3D
            if not _check(card != null, "Stage %d is missing horizon parallax layer %s" % [number, side_names[i]]):
                return false
            if not _check(card.layers == 2, "Stage %d horizon layer %s is not on the third-person-only render layer" % [number, side_names[i]]):
                return false
            var horizon_material = card.material_override as StandardMaterial3D
            if not _check(horizon_material != null and horizon_material.albedo_texture != null and horizon_material.albedo_texture.resource_path.ends_with("stage%02d/%s" % [number, side_files[i]]), "Stage %d horizon layer %s does not carry its kit texture" % [number, side_names[i]]):
                return false
        stage.queue_free()
        await process_frame
    return true

# Tail content (2026-12-29): the procedural scatter must keep the
# director's final third of every long stage populated — at least one
# enemy, one hazard and one decor item after the director pass — and
# the raw scatter itself must reach beyond the authored arc.
func _verify_tail_content() -> bool:
    for number in range(1, 11):
        var raw: Array = StageLayoutsScript.build_segments(number)
        var directed: Array = EncounterDirectorScript.apply(raw, StageLayoutsScript.stage_seed(number))
        var foes := 0
        var hazards := 0
        var decor := 0
        for i in range(directed.size()):
            if EncounterDirectorScript.third_for(i, directed.size()) != 2:
                continue
            foes += directed[i]["enemies"].size()
            hazards += directed[i]["hazards"].size()
            decor += directed[i]["decor"].size()
        if not _check(foes > 0 and hazards > 0 and decor > 0, "Stage %d final third is empty after directing (foes %d, hazards %d, decor %d)" % [number, foes, hazards, decor]):
            return false
        var beyond := 0
        for segment in raw:
            for entry in segment["enemies"]:
                if float(entry["position"].z) > 60.0:
                    beyond += 1
        if not _check(beyond > 0, "Stage %d has no scattered enemies beyond the authored arc" % number):
            return false
    return true

# Biome kits (KIT_MATRIX): stage 2 decor must instance at least one
# model from the stage's own kit. The stage 10 gate_crown slot must
# NOT instance the waterfall anymore: the fall moved to the authored
# SignaturePlacements layer (see _verify_signature_placements), so
# the crown falls back to the plain decor path like every stage.
func _verify_biome_decor() -> bool:
    var parent := Node3D.new()
    parent.name = "BiomeDecorTestRoot"
    root.add_child(parent)
    var instancer2 = SegmentInstancerScript.new(null, 2)
    var raw2: Array = StageLayoutsScript.build_segments(2)
    var directed2: Array = EncounterDirectorScript.apply(raw2, StageLayoutsScript.stage_seed(2))
    var kit_nodes := 0
    for i in range(3):
        for node in instancer2.build_segment(parent, directed2[i]):
            if str(node.get_meta("model_path", "")).find("stage2_") >= 0:
                kit_nodes += 1
    if not _check(kit_nodes > 0, "Stage 2 decor uses no kit model"):
        return false
    var instancer10 = SegmentInstancerScript.new(null, 10)
    var raw10: Array = StageLayoutsScript.build_segments(10)
    var directed10: Array = EncounterDirectorScript.apply(raw10, StageLayoutsScript.stage_seed(10))
    var crown: Dictionary = {}
    for segment in directed10:
        for entry in segment["decor"]:
            if str(entry["kind"]) == "gate_crown":
                crown = entry
    if not _check(not crown.is_empty(), "Stage 10 has no gate_crown decor entry"):
        return false
    var crown_node = instancer10.build_entry(parent, "decor", crown, 0)
    if not _check(crown_node != null and not str(crown_node.get_meta("model_path", "")).ends_with("stage10_waterfall.glb"), "Stage 10 crown slot still instances the waterfall"):
        return false
    parent.queue_free()
    return true

# Signature centerpieces (KIT_MATRIX): the authored SignaturePlacements
# layer must put each stage's monumental pieces into the built scene,
# and the stage 10 waterfall must stand in the open beside the lane —
# not at z = 43 behind the gate facade, where it used to be hidden.
func _verify_signature_placements() -> bool:
    var expected := {
        2: ["Signature_stage2_rotunda_E", "Signature_stage2_fountain_W"],
        3: ["Signature_stage3_crag_E", "Signature_stage3_eagle_E"],
        6: ["Signature_stage6_windmill_W", "Signature_stage6_farmhouse_E"],
        9: ["Signature_stage9_watchtower_E", "Signature_stage9_guardian_E", "Signature_stage9_guardian_W"],
        10: ["Signature_stage10_trebuchet_E", "Signature_stage10_waterfall_W", "Signature_stage10_lion_E", "Signature_stage10_lion_W", "Signature_stage10_king_E", "Signature_stage10_king_W", "Signature_stage10_citadel"],
    }
    for number in expected.keys():
        var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        await process_frame
        if not _check(stage.segment_streamer != null, "Stage %d did not take the long path" % number):
            return false
        if not _check(stage.get_node_or_null("SignaturePlacements") != null, "Stage %d has no SignaturePlacements layer" % number):
            return false
        for node_name in expected[number]:
            if not _check(stage.find_child(node_name, true, false) != null, "Stage %d is missing signature node %s" % [number, node_name]):
                return false
        if number == 10:
            var fall = stage.find_child("Signature_stage10_waterfall_W", true, false) as Node3D
            var gate = stage.get_node("FortressGateVisual") as Node3D
            var half_width := StageGenerator.width(10) * 0.5
            if not _check(absf(fall.position.x) > half_width, "Waterfall is inside the playable lane: x=%f" % fall.position.x):
                return false
            if not _check(fall.position.z > gate.position.z + 50.0, "Waterfall is still hidden at the gate: fall z=%f, gate z=%f" % [fall.position.z, gate.position.z]):
                return false
            var falls := 0
            for node in stage.find_children("*", "Node3D", true, false):
                if str(node.get_meta("model_path", "")).ends_with("stage10_waterfall.glb"):
                    falls += 1
            if not _check(falls == 1, "Stage 10 must instance the waterfall exactly once, found %d" % falls):
                return false
            var water_found := false
            for mesh_node in fall.find_children("*", "MeshInstance3D", true, false):
                var mesh_instance := mesh_node as MeshInstance3D
                for surface in range(mesh_instance.mesh.get_surface_count()):
                    var material := mesh_instance.get_surface_override_material(surface) as StandardMaterial3D
                    if material != null and material.resource_name == "Water":
                        SegmentInstancerScript.update_waterfall()
                        if material.uv1_offset.y <= 0.0:
                            water_found = true
            if not _check(water_found, "Signature waterfall Water surface has no scrolling shared material"):
                return false
        stage.queue_free()
        await process_frame
    return true

# Gameplay kit (KIT_MATRIX): on a streamed stage the hazards carry the
# trap models (spikes/saw/fire), the bridges the moving-platform model
# and the checkpoint the flag model; every stage scene's Goal wears
# the crowned marker instead of the shipped gold cylinder.
func _verify_gameplay_kit() -> bool:
    var parent := Node3D.new()
    parent.name = "GameplayKitTestRoot"
    root.add_child(parent)
    var instancer = SegmentInstancerScript.new(null, 2)
    var directed: Array = EncounterDirectorScript.apply(
        StageLayoutsScript.build_segments(2), StageLayoutsScript.stage_seed(2))
    var trap_found := false
    var bridge_found := false
    var flag_found := false
    for i in range(mini(6, directed.size())):
        instancer.build_segment(parent, directed[i])
        for desc in parent.find_children("*", "Node3D", true, false):
            if not desc.has_meta("model_path"):
                continue
            var path := str(desc.get_meta("model_path"))
            if path.ends_with("trap_spikes.glb") or path.ends_with("trap_saw_base.glb") or path.ends_with("trap_fire.glb"):
                trap_found = true
            elif path.ends_with("moving_platform.glb"):
                bridge_found = true
            elif path.ends_with("checkpoint_flag.glb"):
                flag_found = true
        if trap_found and bridge_found and flag_found:
            break
    if not _check(trap_found, "Streamed hazards carry no gameplay-kit trap model"):
        return false
    if not _check(bridge_found, "Streamed bridges carry no moving-platform model"):
        return false
    if not _check(flag_found, "Streamed checkpoint carries no flag model"):
        return false
    parent.queue_free()
    await process_frame
    for number in [2, 10]:
        var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        await process_frame
        var goal = stage.get_node("Goal")
        var marker_found := false
        for desc in goal.find_children("*", "Node3D", true, false):
            if desc.has_meta("model_path") and str(desc.get_meta("model_path")).ends_with("goal_marker.glb"):
                marker_found = true
        if not _check(marker_found, "Stage %d goal has no kit marker" % number):
            return false
        if not _check(goal.get_node_or_null("Mesh") == null, "Stage %d goal still has the cylinder mesh" % number):
            return false
        stage.queue_free()
        await process_frame
    return true

# Lane apron (2026-12-29): the long stages' floating ribbon must be
# bedded into the landscape — stages 2 and 10 build a LaneApron
# whose opening window holds skirt meshes (textured slope strips on
# both floor edges) and deterministic side-decor instances on the
# slope.
func _verify_lane_apron() -> bool:
    for number in [2, 10]:
        var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        await process_frame
        await process_frame
        if not _check(stage.segment_streamer != null, "Stage %d did not take the long path" % number):
            return false
        var apron = stage.get_node_or_null("LaneApron")
        if not _check(apron != null, "Stage %d has no LaneApron layer" % number):
            return false
        var skirt_count := 0
        var decor_count := 0
        for desc in apron.find_children("*", "Node3D", true, false):
            if desc.name.begins_with("ApronSkirt"):
                skirt_count += 1
            if desc.has_meta("apron_decor"):
                decor_count += 1
        if not _check(skirt_count > 0, "Stage %d apron has no skirt mesh in the opening window" % number):
            return false
        if not _check(decor_count > 0, "Stage %d apron has no side decor in the opening window" % number):
            return false
        stage.queue_free()
        await process_frame
    return true

# Regression for the finish-line bug found on 2026-12-29: on long stages
# the goal and the invisible front wall must sit at the streamed stage
# end (z = 785..1285), not on the authored arc (goal z=39, wall z=44.7).
func _verify_finish_line() -> bool:
    for number in [2, 10]:
        var stage = load("res://scenes/stage%d.tscn" % number).instantiate()
        root.add_child(stage)
        await process_frame
        await process_frame
        if not _check(stage.segment_streamer != null, "Stage %d did not take the long path" % number):
            return false
        var end_z: float = stage.segment_streamer.stage_end_z()
        if not _check(end_z > 700.0, "Stage %d end is not a long-stage end: %f" % [number, end_z]):
            return false
        var goal = stage.get_node("Goal")
        if not _check(absf(goal.position.z - (end_z - 6.0)) < 0.01, "Stage %d goal is not at the stage end: goal z=%f, end z=%f" % [number, goal.position.z, end_z]):
            return false
        var front = stage.get_node("BoundaryFront")
        if not _check(absf(front.position.z - (end_z - 0.3)) < 0.01, "Stage %d front wall is not at the stage end: wall z=%f, end z=%f" % [number, front.position.z, end_z]):
            return false
        stage.queue_free()
        await process_frame
    return true

# The director scales only enemies and hazards: platforms, decor and
# the checkpoint must survive untouched on every stage, the density
# profile must not decrease across thirds, and the per-segment counts
# must follow the multiplier of the segment's third, deterministically.
func _verify_director() -> bool:
    if not _check(
        EncounterDirectorScript.enemy_multiplier(0) <= EncounterDirectorScript.enemy_multiplier(1)
        and EncounterDirectorScript.enemy_multiplier(1) <= EncounterDirectorScript.enemy_multiplier(2),
        "Enemy density decreases across thirds"):
        return false
    if not _check(
        EncounterDirectorScript.hazard_multiplier(0) <= EncounterDirectorScript.hazard_multiplier(1)
        and EncounterDirectorScript.hazard_multiplier(1) <= EncounterDirectorScript.hazard_multiplier(2),
        "Hazard density decreases across thirds"):
        return false
    for number in range(1, 11):
        var recipe: Dictionary = StageGenerator.STAGES[number - 1]
        var gaps: Array = recipe["gaps"]
        var raw: Array = StageLayoutsScript.build_segments(number)
        var seed_value: int = StageLayoutsScript.stage_seed(number)
        var directed: Array = EncounterDirectorScript.apply(raw, seed_value)
        if not _check(directed.size() == raw.size(), "Director changed segment count at stage %d" % number):
            return false
        var floors := 0
        var bridges := 0
        var checkpoints := 0
        var gate_decor := 0
        var captains := 0
        for i in range(raw.size()):
            var before: Dictionary = raw[i]
            var after: Dictionary = directed[i]
            if not _check(after["platforms"].size() == before["platforms"].size(), "Director touched platforms at stage %d segment %d" % [number, i]):
                return false
            if not _check(after["decor"].size() == before["decor"].size(), "Director touched decor at stage %d segment %d" % [number, i]):
                return false
            if not _check(after["checkpoint"] == before["checkpoint"], "Director touched checkpoint at stage %d segment %d" % [number, i]):
                return false
            var third: int = EncounterDirectorScript.third_for(i, raw.size())
            var expected_enemies := _directed_count(before["enemies"], EncounterDirectorScript.enemy_multiplier(third))
            if not _check(after["enemies"].size() == expected_enemies, "Directed enemy count wrong at stage %d segment %d" % [number, i]):
                return false
            var expected_hazards := _directed_count(before["hazards"], EncounterDirectorScript.hazard_multiplier(third))
            if not _check(after["hazards"].size() == expected_hazards, "Directed hazard count wrong at stage %d segment %d" % [number, i]):
                return false
            for entry in after["enemies"]:
                if str(entry["kind"]) == "captain":
                    if not _check(bool(entry.get("pinned", false)), "Captain lost its pinned flag at stage %d" % number):
                        return false
            for platform in after["platforms"]:
                if platform["kind"] == "floor":
                    floors += 1
                elif platform["kind"] == "bridge":
                    bridges += 1
            if not after["checkpoint"].is_empty():
                checkpoints += 1
            for entry in after["decor"]:
                if str(entry["kind"]).begins_with("gate"):
                    gate_decor += 1
            for entry in after["enemies"]:
                if str(entry["kind"]) == "captain":
                    captains += 1
        # Scatter rule (2026-12-29): the tail adds bridged gaps and a
        # checkpoint lattice, so the counts are floors == bridges + 1
        # (with at least the authored bridges) and the lattice count,
        # not the authored-only numbers.
        if not _check(floors == bridges + 1 and bridges >= gaps.size(), "Director lost floors or bridges at stage %d" % number):
            return false
        var expected_checkpoints := 1
        var cp_z: float = SegmentBuilderScript.CHECKPOINT_Z + SegmentBuilderScript.CHECKPOINT_SPACING
        var end_z: float = SegmentBuilderScript.STAGE_START_Z + StageLayoutsScript.target_length(number)
        while cp_z < end_z - 30.0:
            expected_checkpoints += 1
            cp_z += SegmentBuilderScript.CHECKPOINT_SPACING
        if not _check(checkpoints == expected_checkpoints, "Director lost checkpoints at stage %d" % number):
            return false
        if not _check(gate_decor == (4 if number == 10 else 3), "Director lost goal gate decor at stage %d" % number):
            return false
        if not _check(captains == (1 if number == 10 else 0), "Director lost or duplicated the captain at stage %d" % number):
            return false
        var rebuilt: Array = EncounterDirectorScript.apply(raw, seed_value)
        if not _check(_fingerprint(directed) == _fingerprint(rebuilt), "Director is not deterministic at stage %d" % number):
            return false
    # Difficulty extras are key elements: the directed enemy total
    # grows by exactly the difficulty over the base, matching the
    # encounter growth StageGenerator.build() produces.
    var base_directed: Array = EncounterDirectorScript.apply(
        StageLayoutsScript.build_segments(1, 0, 0), StageLayoutsScript.stage_seed(1, 0))
    var base_total := 0
    for segment in base_directed:
        base_total += segment["enemies"].size()
    for difficulty in [1, 2]:
        var directed_d: Array = EncounterDirectorScript.apply(
            StageLayoutsScript.build_segments(1, 0, difficulty), StageLayoutsScript.stage_seed(1, 0))
        var total := 0
        for segment in directed_d:
            total += segment["enemies"].size()
        if not _check(total == base_total + difficulty, "Directed enemy total does not grow by difficulty %d" % difficulty):
            return false
    return true

# The instancer must create exactly one node per data entry of the
# directed segment (plus the checkpoint node), tag every node with the
# segment index, and produce real bodies/actors for each entry type.
func _verify_instancer() -> bool:
    var parent := Node3D.new()
    parent.name = "InstancerTestRoot"
    root.add_child(parent)
    var instancer = SegmentInstancerScript.new(null, 2)
    var raw: Array = StageLayoutsScript.build_segments(2)
    var directed: Array = EncounterDirectorScript.apply(raw, StageLayoutsScript.stage_seed(2))
    var total_enemies := 0
    var total_hazards := 0
    var total_bridges := 0
    for i in range(3):
        var segment: Dictionary = directed[i]
        var expected: int = segment["platforms"].size() + segment["hazards"].size() \
            + segment["enemies"].size() + segment["decor"].size() \
            + (0 if segment["checkpoint"].is_empty() else 1)
        var created: Array = instancer.build_segment(parent, segment)
        if not _check(created.size() == expected, "Instancer node count wrong at segment %d" % i):
            return false
        for node in created:
            if not _check(int(node.get_meta("segment_index")) == i, "Instancer node missing segment meta at segment %d" % i):
                return false
            if node is AnimatableBody3D:
                total_bridges += 1
        total_enemies += segment["enemies"].size()
        total_hazards += segment["hazards"].size()
    await process_frame
    if not _check(get_nodes_in_group("enemies").size() == total_enemies, "Instancer enemies did not register in the enemies group"):
        return false
    if not _check(get_nodes_in_group("hazards").size() == total_hazards, "Instancer hazards did not register in the hazards group"):
        return false
    if not _check(total_bridges == StageGenerator.STAGES[1]["gaps"].size(), "Instancer bridge count wrong"):
        return false
    var bodies := 0
    for node in parent.get_children():
        if node is StaticBody3D:
            bodies += 1
    if not _check(bodies > 0, "Instancer created no static bodies"):
        return false
    parent.queue_free()
    return true

# The streamer keeps exactly the +-2 segment window around the player
# instantiated flat under the host, floors stay persistent, repeated
# updates never duplicate a segment, and the opening window rebuilds
# when the player returns.
func _verify_streamer() -> bool:
    var host := Node3D.new()
    host.name = "StreamerTestHost"
    root.add_child(host)
    var streamer = SegmentStreamerScript.new()
    streamer.name = "SegmentStreamer"
    host.add_child(streamer)
    streamer.setup(1, 0, 1, host)
    if not _check(streamer.segment_count() == StageLayoutsScript.segment_count(1), "Streamer segment count wrong"):
        return false
    var directed: Array = EncounterDirectorScript.apply(
        StageLayoutsScript.build_segments(1, 0, 1), StageLayoutsScript.stage_seed(1, 0))
    # Scatter rule (2026-12-29): procedural gaps split the stage 1
    # floor into one persistent slab per gap span, so the persistent
    # count is the directed floor count, not a hardcoded 1.
    var expected_floors := 0
    for segment in directed:
        for entry in segment["platforms"]:
            if str(entry["kind"]) == "floor":
                expected_floors += 1
    if not _check(streamer.persistent_node_count() == expected_floors, "Streamer floors are not persistent at stage 1"):
        return false
    streamer.update(-10.0)
    if not _check(streamer.live_segment_indices() == [0, 1, 2], "Streamer opening window wrong: %s" % str(streamer.live_segment_indices())):
        return false
    if not _check(streamer.live_node_count() == _window_entries(directed, [0, 1, 2]), "Streamer opening node count wrong"):
        return false
    var children_before: int = host.get_child_count()
    streamer.update(-10.0)
    streamer.update(0.0)
    if not _check(host.get_child_count() == children_before, "Streamer duplicated segments on repeated update"):
        return false
    streamer.update(400.0)
    if not _check(streamer.live_segment_indices() == [14, 15, 16, 17, 18], "Streamer mid-stage window wrong: %s" % str(streamer.live_segment_indices())):
        return false
    if not _check(streamer.live_node_count() == _window_entries(directed, [14, 15, 16, 17, 18]), "Streamer mid-stage node count wrong"):
        return false
    await process_frame
    await process_frame
    if not _check(host.get_child_count() == 1 + streamer.persistent_node_count() + streamer.live_node_count(), "Streamer did not free leaving segments"):
        return false
    streamer.update(-10.0)
    if not _check(streamer.live_segment_indices() == [0, 1, 2], "Streamer did not rebuild the opening window"):
        return false
    host.queue_free()
    return true

func _window_entries(segments: Array, indices: Array) -> int:
    var total := 0
    for i in indices:
        var segment: Dictionary = segments[i]
        for entry in segment["platforms"]:
            if str(entry["kind"]) != "floor":
                total += 1
        total += segment["hazards"].size() + segment["enemies"].size() + segment["decor"].size()
        if not segment["checkpoint"].is_empty():
            total += 1
    return total

# Pinned entries always survive; the multiplier scales the rest.
func _directed_count(entries: Array, multiplier: float) -> int:
    var pinned := 0
    for entry in entries:
        if bool(entry.get("pinned", false)):
            pinned += 1
    return pinned + int(round(float(entries.size() - pinned) * multiplier))

func _fingerprint(segments: Array) -> String:
    var text := ""
    for segment in segments:
        for bucket in ["enemies", "hazards"]:
            for entry in segment[bucket]:
                text += "%s@%s;" % [entry["kind"], entry["position"]]
    return text
