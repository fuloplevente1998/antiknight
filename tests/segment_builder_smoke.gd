extends SceneTree

const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func _verify() -> void:
    var start_z: float = SegmentBuilderScript.STAGE_START_Z
    for number in range(1, 16):
        var recipe: Dictionary = StageGenerator.STAGES[number - 1]
        var stage_width: float = float(recipe["width"])
        var gaps: Array = recipe["gaps"]
        var segments: Array = SegmentBuilderScript.build_segments(number, 4242, 0)
        var total_length: float = SegmentBuilderScript.stage_length(number)
        var end_z: float = start_z + total_length
        # Segment count follows from the stage length, segments are contiguous.
        if not _check(segments.size() == SegmentBuilderScript.segment_count(number), "Segment count does not follow stage length at stage %d" % number):
            return
        if not _check(segments.size() == int(ceil(total_length / SegmentBuilderScript.SEGMENT_LENGTH)), "Segment count mismatch at stage %d" % number):
            return
        for i in range(segments.size()):
            var segment: Dictionary = segments[i]
            if not _check(is_equal_approx(float(segment["z_start"]), start_z + i * SegmentBuilderScript.SEGMENT_LENGTH), "Segment start wrong at stage %d segment %d" % [number, i]):
                return
            var expected_end: float = minf(start_z + (i + 1) * SegmentBuilderScript.SEGMENT_LENGTH, end_z)
            if not _check(is_equal_approx(float(segment["z_end"]), expected_end), "Segment end wrong at stage %d segment %d" % [number, i]):
                return
        # Nothing authored is lost or duplicated while bucketing.
        var counts := {"platforms": 0, "hazards": 0, "enemies": 0, "decor": 0}
        var floors: int = 0
        var bridges: int = 0
        for segment in segments:
            for bucket in counts:
                counts[bucket] += segment[bucket].size()
            for platform in segment["platforms"]:
                if platform["kind"] == "floor":
                    floors += 1
                elif platform["kind"] == "bridge":
                    bridges += 1
            # Every placement stays inside the stage span; gameplay
            # placements also stay inside the stage width.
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
        if not _check(counts["enemies"] == recipe["enemies"].size(), "Authored enemies lost at stage %d" % number):
            return
        if not _check(floors == gaps.size() + 1 and bridges == gaps.size(), "Floor or bridge count wrong at stage %d" % number):
            return
        if not _check(counts["decor"] > 0 and counts["hazards"] > 0, "Stage %d lost hazards or decor" % number):
            return
        # Exactly one checkpoint, on the segment that contains its z.
        var checkpoints: int = 0
        for segment in segments:
            var checkpoint: Dictionary = segment["checkpoint"]
            if not checkpoint.is_empty():
                checkpoints += 1
                var at: Vector3 = checkpoint["position"]
                if not _check(at.z >= float(segment["z_start"]) and at.z < float(segment["z_end"]), "Checkpoint in wrong segment at stage %d" % number):
                    return
        if not _check(checkpoints == 1, "Checkpoint count wrong at stage %d" % number):
            return
        # Harder modes add the same extra enemies as StageGenerator.build().
        var hard: Array = SegmentBuilderScript.build_segments(number, 4242, 2)
        var hard_enemies: int = 0
        for segment in hard:
            hard_enemies += segment["enemies"].size()
        if not _check(hard_enemies == recipe["enemies"].size() + 2, "Difficulty enemies wrong at stage %d" % number):
            return
    # A #9-length stage splits into 25 m segments end to end.
    var long_segments: Array = SegmentBuilderScript.build_segments(1, 7, 0, 750.0)
    if not _check(long_segments.size() == 30, "Long stage segment count wrong"):
        return
    if not _check(is_equal_approx(float(long_segments[29]["z_end"]), start_z + 750.0), "Long stage does not end at its length"):
        return
    # Scatter rule (2026-12-29): on a long build the tail past the
    # authored arc is filled procedurally — extra bridged gaps (so
    # floors == bridges + 1 with more bridges than the recipe lists),
    # a checkpoint lattice, and scattered enemies beyond z = 60,
    # while every authored enemy survives at its authored position.
    var long_floors := 0
    var long_bridges := 0
    var long_checkpoints := 0
    var long_foe_keys := {}
    var scattered_foes := 0
    for segment in long_segments:
        for platform in segment["platforms"]:
            if platform["kind"] == "floor":
                long_floors += 1
            elif platform["kind"] == "bridge":
                long_bridges += 1
        if not segment["checkpoint"].is_empty():
            long_checkpoints += 1
        for entry in segment["enemies"]:
            long_foe_keys["%s@%s" % [entry["kind"], entry["position"]]] = true
            if float(entry["position"].z) > 60.0:
                scattered_foes += 1
    if not _check(long_bridges > 0 and long_floors == long_bridges + 1, "Long stage gap/bridge rule broken"):
        return
    if not _check(long_checkpoints == 4, "Long stage checkpoint lattice wrong: %d" % long_checkpoints):
        return
    if not _check(scattered_foes > 0, "Long stage tail has no scattered enemies"):
        return
    for entry in StageGenerator.STAGES[0]["enemies"]:
        var key := "%s@%s" % [str(entry[0]), Vector3(float(entry[1]), 1.1, float(entry[2]))]
        if not _check(long_foe_keys.has(key), "Long stage lost an authored enemy"):
            return
    # The scatter is gameplay, not dressing: a different run seed
    # must leave every gameplay placement untouched.
    var redressed: Array = SegmentBuilderScript.build_segments(1, 999, 0, 750.0)
    if not _check(_gameplay_fingerprint(long_segments) == _gameplay_fingerprint(redressed), "Run seed moved gameplay on a long stage"):
        return
    # Seeded determinism: same seed, same layout; different seed, different dressing.
    var first := _fingerprint(SegmentBuilderScript.build_segments(3, 777, 1))
    var again := _fingerprint(SegmentBuilderScript.build_segments(3, 777, 1))
    if not _check(first == again, "Same seed produced different segments"):
        return
    var other := _fingerprint(SegmentBuilderScript.build_segments(3, 778, 1))
    if not _check(first != other, "Different seeds produced identical segments"):
        return
    print("PASS: segment builder counts, bounds, checkpoint, difficulty extras, long-stage split and seeded determinism for 15 stages")
    quit(0)

func _fingerprint(segments: Array) -> String:
    var text := ""
    for segment in segments:
        text += "%d:%s-%s|" % [segment["index"], segment["z_start"], segment["z_end"]]
        for bucket in ["platforms", "hazards", "enemies", "decor"]:
            for entry in segment[bucket]:
                text += "%s@%s#%s;" % [entry["kind"], entry["position"], entry.get("size", Vector3.ZERO)]
        var checkpoint: Dictionary = segment["checkpoint"]
        if not checkpoint.is_empty():
            text += "checkpoint@%s;" % checkpoint["position"]
    return text

# Gameplay-only fingerprint (no decor): the run seed may re-dress a
# stage but must never move a platform, hazard, enemy or checkpoint.
func _gameplay_fingerprint(segments: Array) -> String:
    var text := ""
    for segment in segments:
        for bucket in ["platforms", "hazards", "enemies"]:
            for entry in segment[bucket]:
                text += "%s@%s#%s;" % [entry["kind"], entry["position"], entry.get("size", Vector3.ZERO)]
        var checkpoint: Dictionary = segment["checkpoint"]
        if not checkpoint.is_empty():
            text += "checkpoint@%s;" % checkpoint["position"]
    return text
