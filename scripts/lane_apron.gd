class_name LaneApron
extends Node3D

# Lane apron for the long stages (#9): the streamed floor slabs are
# the whole world today — a 18-22 m wide ribbon whose edges end in
# mid-air, with the biome dressing sitting on the ribbon itself.
# Levi's note on the stage 2 preview: both edges float, nothing on
# either side. This layer beds the lane into a landscape:
#
# - Skirt: from each floor slab's edge a textured slope runs outward
#   and down (7 m out, 3 m drop, plus a short vertical lip), wearing
#   the stage's own ground material — same diffuse/normal pair, same
#   recipe tint, same world-triplanar repeat as the floor slabs, so
#   the apron reads as the floor's own terrain continuing.
# - Side decor: a denser cadence (~8 m) of the stage's own decor
#   models (SegmentInstancer BIOME_MODELS / MODEL_FILES, rock_v2 on
#   the rock stages, edge pieces near the rim) stands on the slope,
#   deterministically placed from the stage seed. Tall pieces sit
#   further out and lower on the slope, so the side-view silhouette
#   stays clean; slots keep clear of checkpoint lines and of the
#   authored SignaturePlacements anchors.
#
# Purely visual: no collision anywhere, the playable 6 m lane and
# the segment physics are untouched. The layer streams in its own
# rhythm, mirroring the SegmentStreamer window (centre segment plus
# a one-segment wider margin), one chunk node per segment; chunk
# content is a pure function of (stage, seed, segment index), so a
# chunk rebuilt after backtracking is identical. Stage 1 never gets
# this layer: build_long_stage() is long-path only, and stage 1
# stays on its authored SideStageOne terrain.

const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")
const StageLayoutsScript = preload("res://scripts/stage_layouts.gd")
const SegmentInstancerScript = preload("res://scripts/segment_instancer.gd")
const WorldScenery = preload("res://scripts/world_scenery.gd")

const MODELS_ROOT := "res://assets/models/"
const MATERIALS_ROOT := "res://assets/materials/"
const SKIRT_RUN := 7.0 # metres outward from the floor edge
const SKIRT_DROP := 3.0 # metres down over the run
const SKIRT_LIP := 2.2 # vertical drop below the slope foot
const SKIRT_INSET := 0.05 # top edge tucks this far onto the slab
const SKIRT_LIFT := 0.02 # ... and this far above it (no seam gap)
const WINDOW_SEGMENTS := 3 # streamer keeps +/-2; one wider margin
const SLOTS_PER_SEGMENT := 3 # per side: ~8.3 m cadence
const SLOT_SKIP := 0.15 # deterministic gaps in the cadence
const TALL_HEIGHT := 3.2 # pieces taller than this sit further out
const CHECKPOINT_CLEAR := 3.5
const SIGNATURE_CLEAR := 7.0

static var _prefabs: Dictionary = {}
static var _aabbs: Dictionary = {}

var _number := 0
var _seed := 0
var _host: Node3D = null
var _player: Node3D = null
var _segment_count := 0
var _floors: Array = [] # {z0, z1, half} per floor slab
var _checkpoints: Array = []
var _blockers: Array = [] # {x, z} of signature anchors
var _pool: Array = [] # {file, height}
var _material: Material = null
var _live: Dictionary = {} # segment index -> chunk Node3D
var _centre := -1


static func build(game: Node3D, number: int, seed_value: int = 0) -> Node3D:
    if number <= 1:
        return null
    var apron := LaneApron.new()
    apron.name = "LaneApron"
    game.add_child(apron)
    apron._setup(game, number, seed_value)
    return apron


func _setup(game: Node3D, number: int, seed_value: int) -> void:
    _number = number
    _seed = seed_value
    _host = game
    _player = game.get_node_or_null("Player") as Node3D
    var segments: Array = StageLayoutsScript.build_segments(number)
    _segment_count = segments.size()
    for segment in segments:
        for entry in segment["platforms"]:
            if str(entry["kind"]) == "floor":
                var size: Vector3 = entry["size"]
                var at: Vector3 = entry["position"]
                _floors.append({
                    "z0": at.z - size.z * 0.5,
                    "z1": at.z + size.z * 0.5,
                    "half": size.x * 0.5,
                })
        var checkpoint: Dictionary = segment["checkpoint"]
        if not checkpoint.is_empty():
            _checkpoints.append(float(checkpoint["position"].z))
    var signature_root := game.get_node_or_null("SignaturePlacements")
    if signature_root != null:
        for child in signature_root.get_children():
            var placed := child as Node3D
            if placed != null:
                _blockers.append({"x": placed.position.x, "z": placed.position.z})
    _material = _ground_material(number)
    _build_pool(number)
    _centre = -1
    _update_window(_player.global_position.z if _player != null else SegmentBuilderScript.STAGE_START_Z + 10.0)


func _process(_delta: float) -> void:
    if _segment_count == 0:
        return
    if _player == null and _host != null:
        _player = _host.get_node_or_null("Player") as Node3D
    if _player != null:
        _update_window(_player.global_position.z)


func _update_window(player_z: float) -> void:
    var centre := clampi(
        int(floor((player_z - SegmentBuilderScript.STAGE_START_Z) / SegmentBuilderScript.SEGMENT_LENGTH)),
        0, _segment_count - 1)
    if centre == _centre:
        return
    _centre = centre
    var wanted: Dictionary = {}
    for i in range(maxi(0, centre - WINDOW_SEGMENTS), mini(_segment_count - 1, centre + WINDOW_SEGMENTS) + 1):
        wanted[i] = true
        if not _live.has(i):
            _spawn_chunk(i)
    var stale: Array = []
    for key in _live.keys():
        if not wanted.has(key):
            stale.append(key)
    for key in stale:
        var chunk := _live[key] as Node3D
        _live.erase(key)
        if is_instance_valid(chunk):
            chunk.queue_free()


func _spawn_chunk(index: int) -> void:
    var chunk := Node3D.new()
    chunk.name = "ApronChunk%d" % index
    add_child(chunk)
    _live[index] = chunk
    var z0 := SegmentBuilderScript.STAGE_START_Z + index * SegmentBuilderScript.SEGMENT_LENGTH
    var z1 := z0 + SegmentBuilderScript.SEGMENT_LENGTH
    var skirt := _skirt_mesh(z0, z1)
    if skirt != null:
        chunk.add_child(skirt)
    _place_decor(chunk, index, z0)
    # Same render-layer treatment the other long-stage dressing
    # layers get (visible to both cameras, backdrop stays clean).
    WorldScenery.set_render_layer(chunk, 3)


# One mesh per chunk holding every skirt strip: for each floor slab
# overlapping the chunk's z range, both sides get a slope quad from
# the slab edge down and out, plus a vertical lip at the foot.
func _skirt_mesh(z0: float, z1: float) -> MeshInstance3D:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var repeat := _texture_repeat()
    var quads := 0
    for floor_entry in _floors:
        var za := maxf(z0, float(floor_entry["z0"]))
        var zb := minf(z1, float(floor_entry["z1"]))
        if zb - za < 0.5:
            continue
        var half := float(floor_entry["half"])
        for side in [-1.0, 1.0]:
            _skirt_side(tool, side, half, za, zb, repeat)
            quads += 1
    if quads == 0:
        return null
    tool.generate_normals()
    var instance := MeshInstance3D.new()
    instance.name = "ApronSkirt"
    instance.mesh = tool.commit()
    instance.material_override = _material
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return instance


func _skirt_side(tool: SurfaceTool, side: float, half: float, za: float, zb: float, repeat: float) -> void:
    var inner := side * (half - SKIRT_INSET)
    var outer := side * (half + SKIRT_RUN)
    var a := Vector3(inner, SKIRT_LIFT, za)
    var b := Vector3(inner, SKIRT_LIFT, zb)
    var c := Vector3(outer, -SKIRT_DROP, za)
    var d := Vector3(outer, -SKIRT_DROP, zb)
    var e := Vector3(outer, -SKIRT_DROP - SKIRT_LIP, za)
    var f := Vector3(outer, -SKIRT_DROP - SKIRT_LIP, zb)
    # UVs are a fallback only: the ground material samples with
    # world triplanar UVs, exactly like the floor slabs.
    var slope_v := sqrt(SKIRT_RUN * SKIRT_RUN + SKIRT_DROP * SKIRT_DROP) / repeat
    var lip_v := slope_v + SKIRT_LIP / repeat
    var ua := za / repeat
    var ub := zb / repeat
    if side > 0.0:
        _tri(tool, a, b, c, Vector2(ua, 0.0), Vector2(ub, 0.0), Vector2(ua, slope_v))
        _tri(tool, b, d, c, Vector2(ub, 0.0), Vector2(ub, slope_v), Vector2(ua, slope_v))
        _tri(tool, c, d, f, Vector2(ua, slope_v), Vector2(ub, slope_v), Vector2(ub, lip_v))
        _tri(tool, c, f, e, Vector2(ua, slope_v), Vector2(ub, lip_v), Vector2(ua, lip_v))
    else:
        _tri(tool, a, c, b, Vector2(ua, 0.0), Vector2(ua, slope_v), Vector2(ub, 0.0))
        _tri(tool, b, c, d, Vector2(ub, 0.0), Vector2(ua, slope_v), Vector2(ub, slope_v))
        _tri(tool, c, f, d, Vector2(ua, slope_v), Vector2(ub, lip_v), Vector2(ub, slope_v))
        _tri(tool, c, e, f, Vector2(ua, slope_v), Vector2(ua, lip_v), Vector2(ub, lip_v))


func _tri(tool: SurfaceTool, p1: Vector3, p2: Vector3, p3: Vector3, t1: Vector2, t2: Vector2, t3: Vector2) -> void:
    tool.set_uv(t1)
    tool.add_vertex(p1)
    tool.set_uv(t2)
    tool.add_vertex(p2)
    tool.set_uv(t3)
    tool.add_vertex(p3)


func _place_decor(chunk: Node3D, index: int, z0: float) -> void:
    if _pool.is_empty():
        return
    for side_i in range(2):
        var side := -1.0 if side_i == 0 else 1.0
        for slot in range(SLOTS_PER_SEGMENT):
            var key := index * 2 + side_i
            if _hash01(key, slot, 1) < SLOT_SKIP:
                continue
            var z := z0 + (slot + 0.5) * (SegmentBuilderScript.SEGMENT_LENGTH / SLOTS_PER_SEGMENT) \
                + (_hash01(key, slot, 2) - 0.5) * 3.0
            var half := _floor_half_at(z)
            if half <= 0.0:
                continue
            if not _clear_of(z, side):
                continue
            var pick: Dictionary = _pool[int(_hash01(key, slot, 3) * _pool.size()) % _pool.size()]
            var node := _model(str(pick["file"]))
            if node == null:
                continue
            var out := 4.2 + 1.8 * _hash01(key, slot, 4) if float(pick["height"]) > TALL_HEIGHT \
                else 1.0 + 2.8 * _hash01(key, slot, 4)
            node.name = "ApronDecor_%s" % str(pick["file"]).get_basename()
            node.position = Vector3(side * (half + out), -SKIRT_DROP * (out / SKIRT_RUN) - 0.12, z)
            node.rotation.y = side * PI * 0.5 + (_hash01(key, slot, 5) - 0.5) * 1.0
            node.scale = Vector3.ONE * (0.85 + 0.35 * _hash01(key, slot, 6))
            chunk.add_child(node)


func _clear_of(z: float, side: float) -> bool:
    for cp in _checkpoints:
        if absf(z - float(cp)) < CHECKPOINT_CLEAR:
            return false
    for blocker in _blockers:
        var bx := float(blocker["x"])
        if signf(bx) == side and absf(z - float(blocker["z"])) < SIGNATURE_CLEAR:
            return false
    return true


func _floor_half_at(z: float) -> float:
    for floor_entry in _floors:
        if z >= float(floor_entry["z0"]) - 0.5 and z <= float(floor_entry["z1"]) + 0.5:
            return float(floor_entry["half"])
    return 0.0


# The floor material, rebuilt with the instancer's own mapping
# (SegmentInstancer._make_ground_material): the stage's ground
# texture pair from GROUND_TEXTURES, tinted toward the recipe
# colour, biome roughness, world triplanar at 1/repeat.
func _ground_material(number: int) -> Material:
    var recipe: Dictionary = SegmentBuilderScript.StageGenerator.STAGES[number - 1]
    if not SegmentInstancerScript.GROUND_TEXTURES.has(number):
        var stone := StandardMaterial3D.new()
        stone.albedo_color = recipe["color"]
        stone.roughness = 0.95
        return stone
    var spec: Array = SegmentInstancerScript.GROUND_TEXTURES[number]
    var diffuse_path := MATERIALS_ROOT + str(spec[0]) + ".png"
    if not ResourceLoader.exists(diffuse_path):
        var fallback := StandardMaterial3D.new()
        fallback.albedo_color = recipe["color"]
        fallback.roughness = 0.95
        return fallback
    var material := StandardMaterial3D.new()
    material.albedo_texture = load(diffuse_path) as Texture2D
    material.albedo_color = Color.WHITE.lerp(recipe["color"], 0.2)
    var normal_path := MATERIALS_ROOT + str(spec[0]) + "_normal.png"
    if ResourceLoader.exists(normal_path):
        material.normal_enabled = true
        material.normal_texture = load(normal_path) as Texture2D
    material.roughness = float(SegmentInstancerScript.GROUND_ROUGHNESS.get(number, 0.95))
    material.uv1_triplanar = true
    material.uv1_world_triplanar = true
    material.uv1_scale = Vector3.ONE / float(spec[1])
    return material


func _texture_repeat() -> float:
    if SegmentInstancerScript.GROUND_TEXTURES.has(_number):
        return float(SegmentInstancerScript.GROUND_TEXTURES[_number][1])
    return 4.0


# Decor pool: the stage's biome kit pieces plus the global decor
# models, with rock_v2 mixed in on the rock stages — the same
# sources the instancer dresses the lane from, measured once so
# tall pieces can be pushed down the slope.
func _build_pool(number: int) -> void:
    var files: Dictionary = {}
    var biome: Dictionary = SegmentInstancerScript.BIOME_MODELS.get(number, {})
    for kind in biome.keys():
        for file_name in biome[kind]:
            files[str(file_name)] = true
    for kind in SegmentInstancerScript.MODEL_FILES.keys():
        for file_name in SegmentInstancerScript.MODEL_FILES[kind]:
            files[str(file_name)] = true
    if number in SegmentInstancerScript.ROCK_DECOR_STAGES:
        for file_name in SegmentInstancerScript.ROCK_V2_FILES:
            files[str(file_name)] = true
    for file_name in files.keys():
        var node := _model(file_name)
        if node == null:
            continue
        var height := 1.0
        if _aabbs.has(file_name):
            height = (_aabbs[file_name] as AABB).size.y
        node.free()
        _pool.append({"file": file_name, "height": height})


func _model(file_name: String) -> Node3D:
    if not _prefabs.has(file_name):
        var path := MODELS_ROOT + file_name
        if not ResourceLoader.exists(path):
            return null
        var packed := load(path) as PackedScene
        if packed == null:
            return null
        _prefabs[file_name] = packed
        var probe := packed.instantiate() as Node3D
        if probe != null:
            _aabbs[file_name] = _node_aabb(probe, Transform3D.IDENTITY)
            probe.free()
    var node := (_prefabs[file_name] as PackedScene).instantiate() as Node3D
    if node != null:
        node.set_meta("model_path", MODELS_ROOT + file_name)
        node.set_meta("apron_decor", true)
    return node


func _node_aabb(node: Node, parent_xform: Transform3D) -> AABB:
    var result := AABB()
    var has := false
    var local := parent_xform
    if node is Node3D:
        local = parent_xform * (node as Node3D).transform
    if node is MeshInstance3D:
        var instance := node as MeshInstance3D
        if instance.mesh != null:
            result = local * instance.mesh.get_aabb()
            has = true
    for child in node.get_children():
        var child_box := _node_aabb(child, local)
        if child_box.size != Vector3.ZERO:
            if has:
                result = result.merge(child_box)
            else:
                result = child_box
                has = true
    return result


# Stateless deterministic hash -> [0, 1): chunk content must be a
# pure function of (stage, seed, chunk, slot), so a chunk rebuilt
# after backtracking matches the one that was freed.
func _hash01(key: int, slot: int, stream: int) -> float:
    var h := (_number * 374761393 + _seed * 668265263 + key * 2246822519 + slot * 3266489917 + stream * 668265263) & 0x7FFFFFFFFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return float(h & 0xFFFFFF) / float(0x1000000)
