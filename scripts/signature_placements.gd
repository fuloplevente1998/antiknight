class_name SignaturePlacements
extends RefCounted

# Authored signature-centerpiece layer for the long stages (#9).
#
# The Astra biome kits (art/KIT_MATRIX.md) ship monumental pieces —
# rotunda, eagle, windmill, guardians, kings, citadel, trebuchet,
# waterfall — that have no slot in the segment-decor cadence: the
# instancer only dresses the side band segment by segment. This layer
# is their authored placement, in the WorldScenery pattern: it runs
# once per stage from StageGenerator.build_long_stage(), beside the
# streamer, and the nodes stay for the whole run.
#
# Placement rules:
# - Anchors sit at the stage's characteristic points: roughly the
#   first third, the second third, and the finish approach before
#   the goal (king pair), with the citadel as the backdrop behind
#   the finish line.
# - Pieces stand beside the playable lane (x beyond the lane edge
#   plus a per-piece clearance), never on it, and carry no collision:
#   they are pure scenery, exactly like WorldScenery dressing.
# - Anchor z positions are nudged clear of the builder's gap centres
#   (moving-bridge slots) and checkpoint lines, reusing the same
#   segment data the streamer builds from, so a statue never lands
#   in a pit or on a checkpoint strip. Paired pieces share one
#   anchor group so the pair always shifts together.
# - Models follow ASSET_CONTRACT: ground-centre pivot (base at
#   y = 0), forward is -Z. "lane" yaw turns the front toward the
#   lane; "player" yaw keeps the front on -Z, facing the approaching
#   player (guardian statues, the citadel facade).
#
# The stage 10 waterfall lives here now: it used to instance into
# the segment gate_crown slot at z = 43, hidden behind the gate
# facade. As a signature anchor at the second-third point, beside
# the lane with its water face toward the approaching player, it is
# visible in play; its Water surface keeps the shared scrolling
# material from SegmentInstancer.

const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")
const StageLayoutsScript = preload("res://scripts/stage_layouts.gd")
const SegmentInstancerScript = preload("res://scripts/segment_instancer.gd")
const WorldScenery = preload("res://scripts/world_scenery.gd")

const MODELS_ROOT := "res://assets/models/"
const GAP_MARGIN := 9.0
const CHECKPOINT_MARGIN := 7.0
const SHIFT_STEPS := [0.0, 14.0, -14.0, 28.0, -28.0, 42.0, -42.0]

static var _prefabs: Dictionary = {}

# Per stage: list of anchors. Fields:
#   id    - model file base name (assets/models/<id>.glb)
#   group - anchors sharing a group share one cleared z position
#   side  - +1 east / -1 west of the lane, 0 centred
#   x_off - lane edge to model centre distance (m)
#   yaw   - "lane" (front toward the lane) or "player" (front on -Z)
#   y     - base height (default 0; the eagle sits on its crag)
#   frac  - anchor position as a fraction of the stage length, or
#   z_end - metres before (negative) / past (positive) the stage end
const PLACEMENTS := {
    2: [
        {"id": "stage2_rotunda", "group": "s2a", "frac": 0.33, "side": 1.0, "x_off": 3.6, "yaw": "lane"},
        {"id": "stage2_fountain", "group": "s2b", "frac": 0.66, "side": -1.0, "x_off": 2.6, "yaw": "lane"},
    ],
    3: [
        {"id": "stage3_crag", "group": "s3a", "frac": 0.40, "side": 1.0, "x_off": 3.2, "yaw": "lane"},
        {"id": "stage3_eagle", "group": "s3a", "frac": 0.40, "side": 1.0, "x_off": 3.2, "yaw": "lane", "y": 5.3},
    ],
    6: [
        {"id": "stage6_windmill", "group": "s6a", "frac": 0.50, "side": -1.0, "x_off": 4.6, "yaw": "lane"},
        {"id": "stage6_farmhouse", "group": "s6b", "frac": 0.70, "side": 1.0, "x_off": 3.4, "yaw": "lane"},
    ],
    9: [
        {"id": "stage9_watchtower", "group": "s9a", "frac": 0.33, "side": 1.0, "x_off": 3.0, "yaw": "lane"},
        {"id": "stage9_guardian", "group": "s9b", "frac": 0.68, "side": 1.0, "x_off": 1.7, "yaw": "player"},
        {"id": "stage9_guardian", "group": "s9b", "frac": 0.68, "side": -1.0, "x_off": 1.7, "yaw": "player"},
    ],
    10: [
        {"id": "stage10_trebuchet", "group": "s10a", "frac": 0.33, "side": 1.0, "x_off": 3.6, "yaw": "lane"},
        {"id": "stage10_waterfall", "group": "s10b", "frac": 0.62, "side": -1.0, "x_off": 1.6, "yaw": "player"},
        {"id": "stage10_lion", "group": "s10c", "frac": 0.80, "side": 1.0, "x_off": 1.5, "yaw": "player"},
        {"id": "stage10_lion", "group": "s10c", "frac": 0.80, "side": -1.0, "x_off": 1.5, "yaw": "player"},
        {"id": "stage10_king", "group": "s10d", "z_end": -38.0, "side": 1.0, "x_off": 2.4, "yaw": "player"},
        {"id": "stage10_king", "group": "s10d", "z_end": -38.0, "side": -1.0, "x_off": 2.4, "yaw": "player"},
        {"id": "stage10_citadel", "group": "s10e", "z_end": 6.5, "side": 0.0, "x_off": 0.0, "yaw": "player"},
    ],
}


static func build(game: Node3D, number: int) -> Node3D:
    if not PLACEMENTS.has(number):
        return null
    var length := StageLayoutsScript.target_length(number)
    var end_z := SegmentBuilderScript.STAGE_START_Z + length
    var half := SegmentBuilderScript.StageGenerator.width(number) * 0.5
    var gaps := _gap_positions(number)
    var checkpoints := _checkpoint_positions(number)
    var root := Node3D.new()
    root.name = "SignaturePlacements"
    game.add_child(root)
    var group_z: Dictionary = {}
    for entry in PLACEMENTS[number]:
        _place(root, entry, half, end_z, length, gaps, checkpoints, group_z)
    # Same render-layer treatment _scenery gives its dressing on the
    # long stages, so the side camera backdrop stays clean.
    WorldScenery.set_render_layer(root, 3)
    return root


static func _place(root: Node3D, entry: Dictionary, half: float, end_z: float, length: float, gaps: Array, checkpoints: Array, group_z: Dictionary) -> void:
    var id := str(entry["id"])
    var node: Node3D = null
    if id == "stage10_waterfall":
        node = SegmentInstancerScript.make_waterfall()
    else:
        node = _model(id)
        if node != null:
            # Render-12: placed kit water (the stage 2 fountain basin)
            # gets the same sky-reflective finish as the waterfall.
            SegmentInstancerScript.polish_water_surfaces(node)
    if node == null:
        return
    var group := str(entry["group"])
    if not group_z.has(group):
        group_z[group] = _anchor_z(entry, end_z, length, gaps, checkpoints)
    var side := float(entry["side"])
    node.name = "Signature_%s%s" % [id, "_E" if side > 0.0 else ("_W" if side < 0.0 else "")]
    node.set_meta("signature_id", id)
    node.position = Vector3(
        side * (half + float(entry["x_off"])),
        float(entry.get("y", 0.0)),
        float(group_z[group]))
    node.rotation.y = side * PI * 0.5 if str(entry["yaw"]) == "lane" else 0.0
    root.add_child(node)


static func _model(id: String) -> Node3D:
    if not _prefabs.has(id):
        var path := MODELS_ROOT + id + ".glb"
        if not ResourceLoader.exists(path):
            return null
        _prefabs[id] = load(path) as PackedScene
    var packed := _prefabs[id] as PackedScene
    if packed == null:
        return null
    var node := packed.instantiate() as Node3D
    if node != null:
        node.set_meta("model_path", MODELS_ROOT + id + ".glb")
    return node


# Anchor z for one group: fraction of the stage length, or an offset
# from the stage end; then nudged clear of gap centres and
# checkpoint lines. The citadel anchor sits past the finish line by
# design and is exempt from clearing.
static func _anchor_z(entry: Dictionary, end_z: float, length: float, gaps: Array, checkpoints: Array) -> float:
    if entry.has("z_end"):
        var anchored := end_z + float(entry["z_end"])
        if float(entry["z_end"]) > 0.0:
            return anchored
        return _cleared(anchored, gaps, checkpoints)
    var z := SegmentBuilderScript.STAGE_START_Z + float(entry["frac"]) * length
    return _cleared(z, gaps, checkpoints)


static func _cleared(z: float, gaps: Array, checkpoints: Array) -> float:
    for offset in SHIFT_STEPS:
        var candidate := z + float(offset)
        var clear := true
        for gap in gaps:
            if absf(candidate - float(gap)) < GAP_MARGIN:
                clear = false
                break
        if clear:
            for cp in checkpoints:
                if absf(candidate - float(cp)) < CHECKPOINT_MARGIN:
                    clear = false
                    break
        if clear:
            return candidate
    return z


# Gap centres (moving-bridge slots) and checkpoint lines, read from
# the same segment data the streamer builds. Both depend only on
# the stage number and its length (the scatter plan runs on a fixed
# seed), so the default run values are the shipped ones.
static func _gap_positions(number: int) -> Array:
    var positions: Array = []
    for segment in StageLayoutsScript.build_segments(number):
        for entry in segment["platforms"]:
            if str(entry["kind"]) == "bridge":
                positions.append(float(entry["position"].z))
    return positions


static func _checkpoint_positions(number: int) -> Array:
    var positions: Array = []
    for segment in StageLayoutsScript.build_segments(number):
        var checkpoint: Dictionary = segment["checkpoint"]
        if not checkpoint.is_empty():
            positions.append(float(checkpoint["position"].z))
    return positions
