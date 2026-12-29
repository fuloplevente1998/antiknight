class_name SegmentStreamer
extends Node3D

# Segment streaming for the #9 generator rebuild.
#
# setup() builds the full directed segment data for one long stage
# (StageLayouts -> SegmentBuilder -> EncounterDirector) once, then
# update(player_z) keeps only the segment the player is in and the
# WINDOW_SEGMENTS neighbours on either side instantiated; segments
# the player leaves are freed. Segment content is instantiated flat
# under the host (the game root), exactly like StageGenerator.build()
# places its nodes, so name- and group-based lookups in game.gd keep
# working on streamed content.
#
# Floor entries are the one exception to streaming: a single floor
# entry can span many segments (the closing floor runs to the end of
# the long stage), so floors are instantiated once at setup and stay
# for the whole run. Everything else rebuilds deterministically from
# the segment data when the player comes back.

const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")
const StageLayoutsScript = preload("res://scripts/stage_layouts.gd")
const EncounterDirectorScript = preload("res://scripts/encounter_director.gd")
const SegmentInstancerScript = preload("res://scripts/segment_instancer.gd")

const WINDOW_SEGMENTS := 2

var _segments: Array = []
var _instancer = null
var _host: Node3D = null
var _live: Dictionary = {}
var _persistent: Array = []
var _stage_number := 1


func setup(stage_number: int, seed_value: int, difficulty: int, game: Node3D = null) -> void:
    _stage_number = stage_number
    _host = game
    if _host == null:
        _host = get_parent() as Node3D
    if _host == null:
        _host = self
    clear()
    var raw: Array = StageLayoutsScript.build_segments(stage_number, seed_value, difficulty)
    var directed_seed: int = StageLayoutsScript.stage_seed(stage_number, seed_value)
    _segments = EncounterDirectorScript.apply(raw, directed_seed)
    _instancer = SegmentInstancerScript.new(game, stage_number)
    _extract_floors()


func update(player_z: float) -> void:
    if _segments.is_empty() or _instancer == null:
        return
    if _stage_number == 10:
        # Citadel waterfall UV scroll (KIT_MATRIX); no-op until a
        # waterfall instance has registered the shared material.
        SegmentInstancerScript.update_waterfall()
    var count := _segments.size()
    var center := clampi(
        int(floor((player_z - SegmentBuilderScript.STAGE_START_Z) / SegmentBuilderScript.SEGMENT_LENGTH)),
        0, count - 1)
    var wanted: Dictionary = {}
    for i in range(maxi(0, center - WINDOW_SEGMENTS), mini(count - 1, center + WINDOW_SEGMENTS) + 1):
        wanted[i] = true
        if not _live.has(i):
            _spawn(i)
    var stale: Array = []
    for key in _live.keys():
        if not wanted.has(key):
            stale.append(key)
    for key in stale:
        _despawn(key)


func clear() -> void:
    var indices: Array = _live.keys()
    for key in indices:
        _despawn(key)
    for node in _persistent:
        if is_instance_valid(node):
            node.queue_free()
    _persistent.clear()


func segment_count() -> int:
    return _segments.size()


func stage_end_z() -> float:
    return SegmentBuilderScript.STAGE_START_Z + StageLayoutsScript.target_length(_stage_number)


func live_segment_indices() -> Array:
    var indices: Array = _live.keys()
    indices.sort()
    return indices


func live_node_count() -> int:
    var total := 0
    for key in _live.keys():
        total += (_live[key] as Array).size()
    return total


func persistent_node_count() -> int:
    return _persistent.size()


func _extract_floors() -> void:
    for segment in _segments:
        var remaining: Array = []
        for entry in segment["platforms"]:
            if str(entry["kind"]) == "floor":
                var node = _instancer.build_entry(_host, "platforms", entry, int(segment["index"]))
                if node != null:
                    _persistent.append(node)
            else:
                remaining.append(entry)
        segment["platforms"] = remaining


func _spawn(index: int) -> void:
    _live[index] = _instancer.build_segment(_host, _segments[index])


func _despawn(index: int) -> void:
    var created: Array = _live[index]
    _live.erase(index)
    for node in created:
        if is_instance_valid(node):
            node.queue_free()
