class_name SegmentBuilder
extends RefCounted

# Runtime segment builder for the #9 generator rebuild.
#
# Pure data: turns a StageGenerator STAGES recipe into a deterministic,
# seeded list of 25 m segments describing where platforms, hazards,
# enemies and scenery go. It never creates nodes and never changes the
# existing build() behaviour; game.gd keeps using StageGenerator.build()
# until the streaming integration lands.
#
# Gameplay placements in the authored arc (floors, bridges, layout
# solids/hazards, authored and difficulty enemies, checkpoint, goal
# gate) mirror stage_generator.gd exactly and do not depend on the
# seed. Beyond the authored arc (z >= SCATTER_START_Z) a procedural
# scatter fills the long tail: extra floor gaps with moving bridges,
# hurdle solids, enemies and hazards drawn from the stage's own
# recipe/layout kinds, and a checkpoint lattice. The scatter plan is
# derived from a fixed per-stage seed (never the run seed, never the
# difficulty), so the gameplay layout of a stage is identical on every
# run and difficulty; the run seed only varies scenery: lateral/forward
# jitter and a variant index per scenery item, so the same seed always
# reproduces the same stage dressing.

const StageGenerator = preload("res://scripts/stage_generator.gd")

const SEGMENT_LENGTH := 25.0
# The span StageGenerator.build() currently fills: z from -15 to 45.
const STAGE_START_Z := -15.0
const STAGE_END_Z := 45.0
const CHECKPOINT_Z := 16.0
const GOAL_Z := 40.0

# Procedural tail scatter (see header). SCATTER_START_Z sits one
# segment past the goal gate so the authored arc, gate included,
# stays byte-identical to the short build.
const SCATTER_START_Z := 60.0
const SCATTER_SEED := 20299
const SCATTER_SEED_STRIDE := 331
# One checkpoint every ~175 m of stage, none inside the last 30 m.
const CHECKPOINT_SPACING := 175.0
# No procedural gap inside the last 40 m: the finish approach is solid.
const FINISH_CLEARANCE := 40.0

const HAZARD_PERIODS := [4.5, 3.6, 2.8]
const BRIDGE_TRAVELS := [1.0, 2.1, 3.0]
const BRIDGE_PERIODS := [5.0, 4.2, 3.4]
const BRIDGE_WIDTHS := [5.0, 4.4, 3.8]

# Mirrors the hazard calls in StageGenerator._layout: [kind, x, z, phase].
# "ice" entries are the stage 4 surface patches (Area3D, not a Hazard node).
const LAYOUT_HAZARDS := {
    1: [["spikes", 0.0, 32.0, 0.0]],
    2: [["spikes", -2.0, 21.0, 0.0], ["saw", 0.0, 35.0, 0.0]],
    3: [["spikes", 5.0, 1.5, 0.0], ["spikes", -5.0, 9.5, 0.7], ["spikes", 5.0, 25.5, 1.4], ["spikes", -5.0, 33.5, 2.1]],
    4: [["ice", 0.0, -1.0, 0.0], ["ice", 0.0, 20.0, 0.0], ["ice", 0.0, 34.0, 0.0], ["saw", 0.0, 35.0, 1.0]],
    5: [["fire", -3.5, -1.0, 0.0], ["fire", 3.5, 7.0, 0.7], ["fire", -3.5, 21.0, 1.4], ["fire", 3.5, 34.0, 2.1]],
    6: [["saw", 0.0, -1.0, 0.0], ["saw", 0.0, 21.0, 1.2], ["saw", 0.0, 35.0, 2.4]],
    7: [["spikes", -4.0, 20.0, 0.0], ["spikes", 4.0, 35.0, 1.4]],
    8: [["saw", 0.0, 20.0, 0.0]],
    9: [["fire", -3.0, 2.0, 0.0], ["saw", 0.0, 21.0, 0.7], ["spikes", 3.0, 34.0, 1.2]],
    10: [["fire", -3.5, 9.0, 0.0], ["fire", 3.5, 9.0, 1.6], ["saw", 0.0, 25.0, 0.0], ["spikes", 4.5, 32.0, 1.0]],
    11: [["fire", -3.5, 9.0, 0.0], ["spikes", 3.5, 25.0, 1.0]],
    12: [["saw", 0.0, 9.0, 0.0], ["spikes", -3.5, 25.0, 1.0]],
    13: [["spikes", -3.5, 9.0, 0.0], ["saw", 0.0, 25.0, 1.0]],
    14: [["spikes", 3.5, 9.0, 0.0], ["fire", -3.5, 25.0, 1.0]],
    15: [["fire", 3.5, 9.0, 0.0], ["saw", 0.0, 25.0, 1.0]],
}

# Mirrors the _solid calls in StageGenerator._layout:
# [name, size x/y/z, position x/y/z].
const LAYOUT_SOLIDS := {
    1: [
        ["CourtyardHurdle0", 10.0, 0.65, 1.0, -2.0, 0.325, 0.0],
        ["CourtyardHurdle1", 10.0, 0.9, 1.0, 2.0, 0.45, 12.0],
        ["CourtyardHurdle2", 10.0, 1.15, 1.0, -2.0, 0.575, 24.0],
    ],
    2: [["BridgeBarricade", 8.0, 1.1, 1.2, -2.0, 0.55, 2.0]],
    3: [
        ["Hedge0", 12.0, 2.7, 1.0, -2.5, 1.35, -1.0],
        ["Hedge1", 12.0, 2.7, 1.0, 2.5, 1.35, 7.0],
        ["Hedge2", 12.0, 2.7, 1.0, -2.5, 1.35, 23.0],
        ["Hedge3", 12.0, 2.7, 1.0, 2.5, 1.35, 31.0],
    ],
    4: [
        ["IcePillar", 1.2, 2.2, 1.3, -4.0, 1.1, 5.0],
        ["IcePillar", 1.2, 2.2, 1.3, 0.0, 1.1, 23.0],
        ["IcePillar", 1.2, 2.2, 1.3, 4.0, 1.1, 5.0],
    ],
    5: [
        ["FurnaceCover1", 2.2, 2.4, 2.2, 0.0, 1.2, 4.0],
        ["FurnaceCover2", 2.2, 2.4, 2.2, -1.0, 1.2, 23.0],
    ],
    6: [["MillHurdle", 11.0, 0.8, 1.0, 2.0, 0.4, 4.0]],
    7: [
        ["TowerStep0_0", 14.0, 0.65, 1.65, 0.0, 0.325, 2.0],
        ["TowerStep0_1", 14.0, 1.3, 1.65, 0.0, 0.65, 3.65],
        ["TowerStep0_2", 14.0, 1.95, 1.65, 0.0, 0.975, 5.3],
        ["TowerStep0_3", 14.0, 1.95, 1.65, 0.0, 0.975, 6.95],
        ["TowerStep0_4", 14.0, 1.3, 1.65, 0.0, 0.65, 8.6],
        ["TowerStep0_5", 14.0, 0.65, 1.65, 0.0, 0.325, 10.25],
        ["TowerStep1_0", 14.0, 0.65, 1.65, 0.0, 0.325, 23.0],
        ["TowerStep1_1", 14.0, 1.3, 1.65, 0.0, 0.65, 24.65],
        ["TowerStep1_2", 14.0, 1.95, 1.65, 0.0, 0.975, 26.3],
        ["TowerStep1_3", 14.0, 1.95, 1.65, 0.0, 0.975, 27.95],
        ["TowerStep1_4", 14.0, 1.3, 1.65, 0.0, 0.65, 29.6],
        ["TowerStep1_5", 14.0, 0.65, 1.65, 0.0, 0.325, 31.25],
    ],
    8: [["ChainApproach", 7.0, 0.8, 1.0, -2.0, 0.4, -3.0]],
    9: [
        ["TwilightWall1", 10.0, 2.5, 1.0, -3.0, 1.25, 5.0],
        ["TwilightWall2", 10.0, 2.5, 1.0, 3.0, 1.25, 31.0],
    ],
    10: [
        ["ArenaCover", 1.5, 2.5, 1.5, -6.5, 1.25, 6.0],
        ["ArenaCover", 1.5, 2.5, 1.5, -6.5, 1.25, 23.0],
        ["ArenaCover", 1.5, 2.5, 1.5, -6.5, 1.25, 34.0],
        ["ArenaCover", 1.5, 2.5, 1.5, 6.5, 1.25, 6.0],
        ["ArenaCover", 1.5, 2.5, 1.5, 6.5, 1.25, 23.0],
        ["ArenaCover", 1.5, 2.5, 1.5, 6.5, 1.25, 34.0],
    ],
}


static func stage_length(number: int, length: float = -1.0) -> float:
    if length > 0.0:
        return length
    var recipe: Dictionary = StageGenerator.STAGES[number - 1]
    if recipe.has("length"):
        return float(recipe["length"])
    return STAGE_END_Z - STAGE_START_Z


static func segment_count(number: int, length: float = -1.0) -> int:
    return int(ceil(stage_length(number, length) / SEGMENT_LENGTH))


static func build_segments(number: int, seed_value: int = 0, difficulty: int = 0, length: float = -1.0) -> Array:
    var recipe: Dictionary = StageGenerator.STAGES[number - 1]
    var stage_width: float = float(recipe["width"])
    var level: int = clampi(difficulty, 0, 2)
    var total_length: float = stage_length(number, length)
    var end_z: float = STAGE_START_Z + total_length
    var count: int = segment_count(number, length)

    var segments: Array = []
    for i in range(count):
        segments.append({
            "index": i,
            "z_start": STAGE_START_Z + i * SEGMENT_LENGTH,
            "z_end": minf(STAGE_START_Z + (i + 1) * SEGMENT_LENGTH, end_z),
            "platforms": [],
            "hazards": [],
            "enemies": [],
            "decor": [],
            "checkpoint": {},
        })

    var plan := _scatter_plan(number, recipe, level, end_z, count)
    for entry in _platforms(recipe, number, level, end_z, plan["gaps"]):
        _place(segments, entry)
    for entry in _hazards(number, level, stage_width):
        _place(segments, entry)
    for entry in plan["hazards"]:
        _place(segments, entry)
    for entry in _enemies(recipe, number, level):
        _place(segments, entry)
    for entry in plan["enemies"]:
        _place(segments, entry)
    for entry in plan["solids"]:
        _place(segments, entry)
    for entry in _decor(recipe, number, seed_value, end_z):
        _place(segments, entry)
    for entry in _edge_decor(number, stage_width, seed_value, end_z):
        _place(segments, entry)

    for cp_z in plan["checkpoints"]:
        var checkpoint := {
            "kind": "checkpoint",
            "position": Vector3(0, 1.0, float(cp_z)),
            "size": Vector3(stage_width - 1.0, 3, 2),
        }
        segments[_segment_index(float(cp_z), count)]["checkpoint"] = checkpoint
    return segments


static func _segment_index(z: float, count: int) -> int:
    return clampi(int(floor((z - STAGE_START_Z) / SEGMENT_LENGTH)), 0, count - 1)


static func _place(segments: Array, entry: Dictionary) -> void:
    var bucket: String = "decor"
    match str(entry["kind"]):
        "floor", "bridge", "solid":
            bucket = "platforms"
        "spikes", "saw", "fire", "ice":
            bucket = "hazards"
        "guard", "scout", "brute", "archer", "captain":
            bucket = "enemies"
    var position: Vector3 = entry["position"]
    segments[_segment_index(position.z, segments.size())][bucket].append(entry)


static func _platforms(recipe: Dictionary, number: int, difficulty: int, end_z: float, gaps: Array) -> Array:
    var stage_width: float = float(recipe["width"])
    var platforms: Array = []
    var start: float = STAGE_START_Z
    var index: int = 0
    for gap in gaps:
        var gap_z: float = float(gap)
        _floor(platforms, index, stage_width, start, gap_z - 2.0)
        platforms.append({
            "kind": "bridge",
            "name": "MovingBridge%d" % int(gap_z),
            "position": Vector3(0, -0.07, gap_z),
            "size": Vector3(BRIDGE_WIDTHS[difficulty], 0.32, 2.5),
            "travel": BRIDGE_TRAVELS[difficulty] + (0.2 if number == 8 else 0.0),
            "period": BRIDGE_PERIODS[difficulty],
        })
        start = gap_z + 2.0
        index += 1
    _floor(platforms, index, stage_width, start, end_z)
    for row in LAYOUT_SOLIDS.get(number, []):
        platforms.append({
            "kind": "solid",
            "name": str(row[0]),
            "size": Vector3(row[1], row[2], row[3]),
            "position": Vector3(row[4], row[5], row[6]),
        })
    return platforms


static func _floor(platforms: Array, index: int, stage_width: float, from_z: float, to_z: float) -> void:
    var size_z: float = to_z - from_z
    if size_z <= 0.0:
        return
    platforms.append({
        "kind": "floor",
        "name": "GeneratedFloor%d" % index,
        "size": Vector3(stage_width, 1, size_z),
        "position": Vector3(0, -0.5, (from_z + to_z) * 0.5),
    })


# Checkpoint lattice: the authored checkpoint at CHECKPOINT_Z, then
# one every CHECKPOINT_SPACING metres, stopping before the finish.
static func _checkpoint_positions(end_z: float) -> Array:
    var positions: Array = [CHECKPOINT_Z]
    var z := CHECKPOINT_Z + CHECKPOINT_SPACING
    while z < end_z - 30.0:
        positions.append(z)
        z += CHECKPOINT_SPACING
    return positions


static func _scatter_clear(z: float, gaps: Array, checkpoints: Array, gap_margin: float, cp_margin: float) -> bool:
    for gap in gaps:
        if absf(z - float(gap)) < gap_margin:
            return false
    for cp in checkpoints:
        if absf(z - float(cp)) < cp_margin:
            return false
    return true


# The procedural tail plan: merged gap list (authored gaps first,
# then seeded procedural ones), hurdle solids, hazards and enemies
# for every segment past the authored arc. One fixed-seed RNG walks
# the whole plan in a fixed order (gaps, then segment by segment:
# solid, hazard, enemies), so the plan depends only on the stage
# number and its length. Difficulty is used solely for entry fields
# that never move anything (bridge size/period, hazard period),
# exactly like the authored entries. Scattered enemies/hazards are
# unpinned pool entries: the EncounterDirector scales them per third.
static func _scatter_plan(number: int, recipe: Dictionary, difficulty: int, end_z: float, count: int) -> Dictionary:
    var stage_width: float = float(recipe["width"])
    var half := stage_width * 0.5
    var rng := RandomNumberGenerator.new()
    rng.seed = SCATTER_SEED + number * SCATTER_SEED_STRIDE
    var checkpoints := _checkpoint_positions(end_z)
    # Gap walk: one floor gap every ~90-140 m, each crossed by a
    # moving bridge in _platforms, mirroring the authored gaps. A gap
    # never lands on a checkpoint line; the finish stays solid.
    var gaps: Array = []
    for gap in recipe["gaps"]:
        gaps.append(float(gap))
    var gap_z := SCATTER_START_Z + rng.randf_range(20.0, 50.0)
    while gap_z < end_z - FINISH_CLEARANCE:
        var placed := gap_z
        for cp in checkpoints:
            if absf(placed - float(cp)) < 8.0:
                placed += 12.0
        gaps.append(placed)
        gap_z = placed + rng.randf_range(90.0, 140.0)
    # Kind pools come from the stage itself: the recipe's enemy
    # archetypes and the stage's authored hazard kinds. The captain
    # is excluded: it is a unique pinned encounter, never scattered.
    var foe_kinds: Array = []
    for entry in recipe["enemies"]:
        if str(entry[0]) != "captain" and not foe_kinds.has(str(entry[0])):
            foe_kinds.append(str(entry[0]))
    var hazard_kinds: Array = []
    for row in LAYOUT_HAZARDS.get(number, []):
        if not hazard_kinds.has(str(row[0])):
            hazard_kinds.append(str(row[0]))
    var solids: Array = []
    var hazards: Array = []
    var enemies: Array = []
    for i in range(count):
        var z0 := STAGE_START_Z + i * SEGMENT_LENGTH
        if z0 < SCATTER_START_Z:
            continue
        if i == count - 1:
            # Finish guard: one foe from the stage's own roster
            # in front of the goal, nothing else in the last segment.
            enemies.append({
                "kind": str(foe_kinds[0]),
                "position": Vector3(0, 1.1, end_z - 12.0),
            })
            continue
        if rng.randf() < 0.55:
            var sz := z0 + rng.randf_range(8.0, 17.0)
            if _scatter_clear(sz, gaps, checkpoints, 5.0, 3.5):
                var height := rng.randf_range(0.65, 1.15)
                var side := 1.0 if rng.randf() < 0.5 else -1.0
                solids.append({
                    "kind": "solid",
                    "name": "ScatterSolid%d" % int(sz),
                    "size": Vector3(minf(stage_width * 0.55, 11.0), height, 1.0),
                    "position": Vector3(side * stage_width * rng.randf_range(0.05, 0.15), height * 0.5, sz),
                })
        if not hazard_kinds.is_empty() and rng.randf() < 0.65:
            var hz := z0 + rng.randf_range(4.0, 21.0)
            if _scatter_clear(hz, gaps, checkpoints, 4.5, 3.5):
                var kind := str(hazard_kinds[rng.randi_range(0, hazard_kinds.size() - 1)])
                var hx := 0.0
                if kind != "saw" and kind != "ice":
                    hx = rng.randf_range(-(half - 3.0), half - 3.0)
                hazards.append(_hazard(kind, hx, hz, rng.randf_range(0.0, 2.5), difficulty, stage_width))
        var foe_count := 1 + (1 if rng.randf() < 0.45 else 0)
        for f in range(foe_count):
            var ez := z0 + rng.randf_range(3.0, 22.0)
            if not _scatter_clear(ez, gaps, checkpoints, 4.5, 3.5):
                continue
            enemies.append({
                "kind": str(foe_kinds[rng.randi_range(0, foe_kinds.size() - 1)]),
                "position": Vector3(rng.randf_range(-(half - 2.0), half - 2.0), 1.1, ez),
            })
    return {"gaps": gaps, "solids": solids, "hazards": hazards, "enemies": enemies, "checkpoints": checkpoints}


static func _hazards(number: int, difficulty: int, stage_width: float) -> Array:
    var hazards: Array = []
    for row in LAYOUT_HAZARDS.get(number, []):
        hazards.append(_hazard(str(row[0]), float(row[1]), float(row[2]), float(row[3]), difficulty, stage_width))
    if difficulty == 2:
        var extra := _hazard("spikes", -4.5, 22.0, 0.8, difficulty, stage_width)
        extra["pinned"] = true
        hazards.append(extra)
    return hazards


static func _hazard(kind: String, x: float, z: float, phase: float, difficulty: int, stage_width: float) -> Dictionary:
    if kind == "ice":
        return {
            "kind": "ice",
            "position": Vector3(x, 0.25, z),
            "size": Vector3(13, 0.7, 4),
            "phase": phase,
        }
    var entry := {
        "kind": kind,
        "position": Vector3(x, 0.55 if kind != "fire" else 0.9, z),
        "phase": phase,
        "period": HAZARD_PERIODS[difficulty],
    }
    if kind == "saw":
        entry["size"] = Vector3(1.6, 1.0, 1.6)
        entry["travel"] = stage_width * 0.34
    elif kind == "fire":
        entry["size"] = Vector3(4.0, 1.8, 1.5)
    return entry


static func _enemies(recipe: Dictionary, number: int, difficulty: int) -> Array:
    var enemies: Array = []
    for entry in recipe["enemies"]:
        var placed := {
            "kind": str(entry[0]),
            "position": Vector3(float(entry[1]), 1.1, float(entry[2])),
        }
        # The captain is a mandatory encounter: the EncounterDirector
        # must never scale it away.
        if str(entry[0]) == "captain":
            placed["pinned"] = true
        enemies.append(placed)
    # Same difficulty extras as StageGenerator.build(). They carry the
    # "pinned" flag too: the EncounterDirector treats them as key
    # elements and never scales them away, so the directed enemy total
    # always grows by exactly +1/+2 over the base difficulty, like
    # build() does.
    if difficulty >= 1:
        enemies.append({
            "kind": "scout" if number < 5 else "archer",
            "position": Vector3(5, 1.1, -2),
            "pinned": true,
        })
    if difficulty == 2:
        enemies.append({
            "kind": "brute" if number >= 3 else "guard",
            "position": Vector3(-5, 1.1, 39),
            "pinned": true,
        })
    return enemies


static func _decor(recipe: Dictionary, number: int, seed_value: int, end_z: float) -> Array:
    var stage_width: float = float(recipe["width"])
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var decor: Array = []
    var kind: String = _scenery_kind(number)
    var outer: float = stage_width * 0.5 + 2.5
    # Same side/z walk as StageGenerator._scenery; the seed jitters each
    # item and picks its variant, always in this fixed order. The
    # cadence runs the full stage length: the first steps reproduce the
    # authored arc's items (and RNG consumption) exactly, the tail
    # continues the same 8 m rhythm to the stage end.
    for side in [-1.0, 1.0]:
        var z := -9.0
        while z < end_z - 2.0:
            decor.append({
                "kind": kind,
                "position": Vector3(side * outer + rng.randf_range(-0.6, 0.6), 0, z + rng.randf_range(-1.5, 1.5)),
                "variant": rng.randi_range(0, 2),
            })
            z += 8.0
    # The destination gate from _scenery: posts, lintel, stage 10 crown.
    for x in [-2.3, 2.3]:
        decor.append({
            "kind": "gate_post",
            "position": Vector3(x, 2.75, GOAL_Z),
            "size": Vector3(1, 5.5, 1.1),
            "variant": 0,
        })
    decor.append({
        "kind": "gate_lintel",
        "position": Vector3(0, 5.2, GOAL_Z),
        "size": Vector3(5.8, 0.65, 1.1),
        "variant": 0,
    })
    if number == 10:
        decor.append({
            "kind": "gate_crown",
            "position": Vector3(0, 2, 43),
            "size": Vector3(3, 4, 1),
            "variant": 0,
        })
    return decor


# Floor-edge dressing (polish kit 3B, art/KIT_MATRIX.md): a low
# piece riding each lane edge at a 4 m cadence — stone curb on the
# built-up stages, grass tufts on garden/mill/forest, rubble on
# cliff/forge/gorge. Its seed stream is separate from the decor
# walk above, so the authored dressing keeps its exact RNG
# consumption; the run seed still re-dresses the variants.
static func _edge_decor(number: int, stage_width: float, seed_value: int, end_z: float) -> Array:
    var kind := _edge_kind(number)
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value * 31 + 7919
    var entries: Array = []
    var x := stage_width * 0.5 + 0.3
    for side in [-1.0, 1.0]:
        var z := -13.0
        while z < end_z - 2.0:
            entries.append({
                "kind": kind,
                "position": Vector3(side * x, 0, z),
                "variant": rng.randi_range(0, 2),
                "size": _edge_size(kind),
            })
            z += 4.0
    return entries


static func _edge_kind(number: int) -> String:
    if number in [2, 6, 9]:
        return "edge_grass"
    if number in [3, 5, 8]:
        return "edge_rubble"
    return "edge_border"


# Placeholder footprint per edge kind, already turned to run along
# Z like the instanced models (width across the lane edge, height,
# length along the lane).
static func _edge_size(kind: String) -> Vector3:
    match kind:
        "edge_grass":
            return Vector3(0.58, 0.41, 1.0)
        "edge_rubble":
            return Vector3(0.65, 0.22, 2.0)
    return Vector3(0.53, 0.18, 2.0)


static func _scenery_kind(number: int) -> String:
    if number in [1, 3]:
        return "tree"
    if number == 4:
        return "ice_crystal"
    if number == 5:
        return "furnace_column"
    if number == 6:
        return "mill_block"
    return "tower"
