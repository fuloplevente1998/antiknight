extends SceneTree

const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")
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
    var start_z: float = SegmentBuilderScript.STAGE_START_Z
    var segment_length: float = SegmentBuilderScript.SEGMENT_LENGTH
    if not _check(StageLayoutsScript.LAYOUTS.size() == StageGenerator.STAGES.size(), "Layout count does not match stage count"):
        return
    for number in range(1, 11):
        var recipe: Dictionary = StageGenerator.STAGES[number - 1]
        var stage_width: float = float(recipe["width"])
        var gaps: Array = recipe["gaps"]
        var length: float = StageLayoutsScript.target_length(number)
        # Every target length stays inside the #9 band and splits into
        # a whole number of 25 m segments.
        if not _check(length >= StageLayoutsScript.MIN_LENGTH and length <= StageLayoutsScript.MAX_LENGTH, "Target length outside #9 band at stage %d" % number):
            return
        if not _check(is_equal_approx(fmod(length, segment_length), 0.0), "Target length not a whole number of segments at stage %d" % number):
            return
        var expected_count: int = int(length / segment_length)
        if not _check(StageLayoutsScript.segment_count(number) == expected_count, "Layout segment count wrong at stage %d" % number):
            return
        if not _check(SegmentBuilderScript.segment_count(number, length) == expected_count, "Builder segment count wrong at stage %d" % number):
            return
        # The long definition builds a valid, contiguous segment list.
        var segments: Array = StageLayoutsScript.build_segments(number)
        var end_z: float = start_z + length
        if not _check(segments.size() == expected_count, "Built segment count wrong at stage %d" % number):
            return
        for i in range(segments.size()):
            var segment: Dictionary = segments[i]
            if not _check(is_equal_approx(float(segment["z_start"]), start_z + i * segment_length), "Segment start wrong at stage %d segment %d" % [number, i]):
                return
            var expected_end: float = minf(start_z + (i + 1) * segment_length, end_z)
            if not _check(is_equal_approx(float(segment["z_end"]), expected_end), "Segment end wrong at stage %d segment %d" % [number, i]):
                return
        if not _check(is_equal_approx(float(segments[segments.size() - 1]["z_end"]), end_z), "Long stage does not end at its target length at stage %d" % number):
            return
        # Nothing authored is lost over the long span and every
        # placement stays in bounds. Counts follow the scatter rule
        # (2026-12-29): past the authored arc the builder fills the
        # tail procedurally, so totals exceed the authored counts;
        # the invariants are authored presence, floors == bridges + 1
        # and the checkpoint lattice count.
        var enemies: int = 0
        var foe_keys := {}
        var bridge_zs := {}
        var floors: int = 0
        var bridges: int = 0
        var checkpoints: int = 0
        for segment in segments:
            enemies += segment["enemies"].size()
            for entry in segment["enemies"]:
                foe_keys["%s@%s" % [entry["kind"], entry["position"]]] = true
            for platform in segment["platforms"]:
                if platform["kind"] == "floor":
                    floors += 1
                elif platform["kind"] == "bridge":
                    bridges += 1
                    bridge_zs[float(platform["position"].z)] = true
            for bucket in ["platforms", "hazards", "enemies"]:
                for entry in segment[bucket]:
                    var at: Vector3 = entry["position"]
                    if not _check(at.z >= start_z - 0.01 and at.z <= end_z + 0.01, "Placement outside stage length at stage %d" % number):
                        return
                    if not _check(absf(at.x) <= stage_width * 0.5 + 0.01, "Placement outside stage width at stage %d" % number):
                        return
            for entry in segment["decor"]:
                var at: Vector3 = entry["position"]
                if not _check(at.z >= start_z - 0.01 and at.z <= end_z + 0.01, "Decor outside stage length at stage %d" % number):
                    return
            var checkpoint: Dictionary = segment["checkpoint"]
            if not checkpoint.is_empty():
                checkpoints += 1
                var at: Vector3 = checkpoint["position"]
                if not _check(at.z >= float(segment["z_start"]) and at.z < float(segment["z_end"]), "Checkpoint in wrong segment at stage %d" % number):
                    return
        for entry in recipe["enemies"]:
            var key := "%s@%s" % [str(entry[0]), Vector3(float(entry[1]), 1.1, float(entry[2]))]
            if not _check(foe_keys.has(key), "Authored enemy lost at stage %d" % number):
                return
        if not _check(enemies >= recipe["enemies"].size(), "Enemy total shrank at stage %d" % number):
            return
        for gap in gaps:
            if not _check(bridge_zs.has(float(gap)), "Authored gap lost its bridge at stage %d" % number):
                return
        if not _check(floors == bridges + 1 and bridges >= gaps.size(), "Floor or bridge count wrong at stage %d" % number):
            return
        # Checkpoint lattice: CHECKPOINT_Z, then every
        # CHECKPOINT_SPACING metres, none inside the last 30 m.
        var expected_checkpoints := 1
        var cp_z: float = SegmentBuilderScript.CHECKPOINT_Z + SegmentBuilderScript.CHECKPOINT_SPACING
        while cp_z < end_z - 30.0:
            expected_checkpoints += 1
            cp_z += SegmentBuilderScript.CHECKPOINT_SPACING
        if not _check(checkpoints == expected_checkpoints, "Checkpoint count wrong at stage %d" % number):
            return
    # Seed strategy: shipped layouts are stable, stage seeds never
    # collide, and a run seed re-dresses without touching gameplay.
    var seen := {}
    for number in range(1, 11):
        var seed_value: int = StageLayoutsScript.stage_seed(number)
        if not _check(not seen.has(seed_value), "Stage seed collision at stage %d" % number):
            return
        seen[seed_value] = true
    var shipped := _decor_fingerprint(StageLayoutsScript.build_segments(3, 0, 0))
    var rebuilt := _decor_fingerprint(StageLayoutsScript.build_segments(3, 0, 0))
    if not _check(shipped == rebuilt, "Default layout seed is not deterministic"):
        return
    var redressed := _decor_fingerprint(StageLayoutsScript.build_segments(3, 1, 0))
    if not _check(shipped != redressed, "Run seed did not change the dressing"):
        return
    print("PASS: stage layouts lengths, segment counts, bounds, checkpoint and seed strategy for 10 stages")
    quit(0)

func _decor_fingerprint(segments: Array) -> String:
    var text := ""
    for segment in segments:
        for entry in segment["decor"]:
            text += "%s@%s#%s;" % [entry["kind"], entry["position"], entry.get("variant", -1)]
    return text
