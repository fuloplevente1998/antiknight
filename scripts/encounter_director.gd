class_name EncounterDirector
extends RefCounted

# Encounter director for the #9 generator rebuild.
#
# Takes the SegmentBuilder segment list of a long stage and rescales
# enemy and hazard counts per stage third: the opening third stays
# readable, the middle third matches the authored density, the final
# third is the densest. Platforms, decor and the checkpoint field are
# never touched, so authored key elements (checkpoint, goal gate,
# bridges, floors) can never be filtered out by this pass.
#
# Entries flagged "pinned" (the captain and the difficulty additions
# mirrors from StageGenerator.build()) are key elements too: they are
# always kept, and the multipliers scale only the authored pool around
# them. That keeps the directed totals exactly +1/+2 over the base
# difficulty, matching the encounter growth of the short build path.
#
# Scaling is deterministic: one seeded RNG per segment decides which
# entries drop and where scale-up duplicates land, always iterating in
# list order, so the same stage seed reproduces the same encounters.

const ENEMY_MULTIPLIERS := [0.6, 1.0, 1.4]
const HAZARD_MULTIPLIERS := [0.7, 1.0, 1.3]
const START_END := 0.30
const MIDDLE_END := 0.75


static func third_for(segment_index: int, segment_count: int) -> int:
    if segment_count <= 0:
        return 1
    var fraction := (float(segment_index) + 0.5) / float(segment_count)
    if fraction < START_END:
        return 0
    if fraction < MIDDLE_END:
        return 1
    return 2


static func enemy_multiplier(third: int) -> float:
    return ENEMY_MULTIPLIERS[clampi(third, 0, 2)]


static func hazard_multiplier(third: int) -> float:
    return HAZARD_MULTIPLIERS[clampi(third, 0, 2)]


static func apply(segments: Array, seed_value: int) -> Array:
    var directed: Array = []
    var count := segments.size()
    for i in range(count):
        var segment: Dictionary = segments[i].duplicate(true)
        var third := third_for(i, count)
        var rng := RandomNumberGenerator.new()
        rng.seed = seed_value + i * 31337
        segment["enemies"] = _scaled(segment["enemies"], ENEMY_MULTIPLIERS[third], rng, segment)
        segment["hazards"] = _scaled(segment["hazards"], HAZARD_MULTIPLIERS[third], rng, segment)
        directed.append(segment)
    return directed


static func _scaled(entries: Array, multiplier: float, rng: RandomNumberGenerator, segment: Dictionary) -> Array:
    # Indices of the scalable authored pool; "pinned" entries are key
    # elements and always survive.
    var pool: Array = []
    for i in range(entries.size()):
        if not bool(entries[i].get("pinned", false)):
            pool.append(i)
    if pool.is_empty():
        return entries
    var target := clampi(int(round(float(pool.size()) * multiplier)), 0, pool.size() * 2)
    var keep: Dictionary = {}
    if target >= pool.size():
        for i in pool:
            keep[i] = true
    else:
        # Seeded shuffle decides the drops; kept entries stay in their
        # authored relative order.
        var order: Array = pool.duplicate()
        for j in range(order.size() - 1, 0, -1):
            var k := rng.randi_range(0, j)
            var swap = order[j]
            order[j] = order[k]
            order[k] = swap
        for i in order.slice(0, target):
            keep[i] = true
    var result: Array = []
    for i in range(entries.size()):
        if bool(entries[i].get("pinned", false)) or keep.has(i):
            result.append(entries[i])
    # Scale up: cycle the authored pool and land each duplicate at a
    # seeded offset inside the same segment, so encounters grow without
    # inventing new kinds or positions outside the authored area.
    if target > pool.size():
        var z_min := float(segment["z_start"]) + 0.5
        var z_max := float(segment["z_end"]) - 0.5
        for j in range(target - pool.size()):
            var copy: Dictionary = entries[pool[j % pool.size()]].duplicate(true)
            var at: Vector3 = copy["position"]
            at.x += rng.randf_range(-1.2, 1.2)
            at.z = clampf(at.z + rng.randf_range(-2.0, 2.0), z_min, z_max)
            copy["position"] = at
            result.append(copy)
    return result
