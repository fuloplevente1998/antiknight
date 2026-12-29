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
# Gameplay placements (floors, bridges, layout solids/hazards, authored
# and difficulty enemies, checkpoint, goal gate) mirror stage_generator.gd
# exactly and do not depend on the seed. The seed only varies scenery:
# lateral/forward jitter and a variant index per scenery item, so the
# same seed always reproduces the same stage dressing.

const StageGenerator = preload("res://scripts/stage_generator.gd")

const SEGMENT_LENGTH := 25.0
# The span StageGenerator.build() currently fills: z from -15 to 45.
const STAGE_START_Z := -15.0
const STAGE_END_Z := 45.0
const CHECKPOINT_Z := 16.0
const GOAL_Z := 40.0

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

    for entry in _platforms(recipe, number, level, end_z):
        _place(segments, entry)
    for entry in _hazards(number, level, stage_width):
        _place(segments, entry)
    for entry in _enemies(recipe, number, level):
        _place(segments, entry)
    for entry in _decor(recipe, number, seed_value):
        _place(segments, entry)

    var checkpoint := {
        "kind": "checkpoint",
        "position": Vector3(0, 1.0, CHECKPOINT_Z),
        "size": Vector3(stage_width - 1.0, 3, 2),
    }
    segments[_segment_index(CHECKPOINT_Z, count)]["checkpoint"] = checkpoint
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


static func _platforms(recipe: Dictionary, number: int, difficulty: int, end_z: float) -> Array:
    var stage_width: float = float(recipe["width"])
    var platforms: Array = []
    var gaps: Array = recipe["gaps"]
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


static func _decor(recipe: Dictionary, number: int, seed_value: int) -> Array:
    var stage_width: float = float(recipe["width"])
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var decor: Array = []
    var kind: String = _scenery_kind(number)
    var outer: float = stage_width * 0.5 + 2.5
    # Same side/z walk as StageGenerator._scenery; the seed jitters each
    # item and picks its variant, always in this fixed order.
    for side in [-1.0, 1.0]:
        for z in range(-9, 40, 8):
            decor.append({
                "kind": kind,
                "position": Vector3(side * outer + rng.randf_range(-0.6, 0.6), 0, float(z) + rng.randf_range(-1.5, 1.5)),
                "variant": rng.randi_range(0, 2),
            })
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
