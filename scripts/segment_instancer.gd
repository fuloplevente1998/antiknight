class_name SegmentInstancer
extends RefCounted

# Turns one directed segment dictionary (SegmentBuilder output after
# the EncounterDirector pass) into live nodes under a given parent,
# mirroring how StageGenerator.build() constructs the short stages:
# StaticBody3D solids via Art, moving bridges via moving_platform.gd,
# hazards via stage_hazard.gd, enemies via enemy.gd, and the checkpoint
# as an Area3D wired to the game's callback.
#
# Decor is the graphics drop-in point: when the ASSET_CONTRACT model
# file for a decor kind exists under res://assets/models/, that model
# is instanced; until Astra ships it, a procedural placeholder in the
# StageGenerator._scenery style stands in. Models dropped into
# assets/models/ later take their place with no code change.
#
# Every created node carries the segment index as metadata so the
# SegmentStreamer can free exactly one segment's nodes.

const Art = preload("res://scripts/art.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const Hazard = preload("res://scripts/stage_hazard.gd")
const MovingPlatform = preload("res://scripts/moving_platform.gd")
# Recipes are reached through SegmentBuilder's preload chain on
# purpose: preloading stage_generator.gd here would close a cyclic
# preload loop (stage_generator -> streamer -> instancer -> generator).
const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")

# Decor kind -> candidate ASSET_CONTRACT model files; the entry's
# variant index picks between them.
const MODEL_FILES := {
    "tree": ["oak_tree.glb", "pine_tree.glb"],
    "tower": ["castle_tower.glb"],
}
const MODELS_ROOT := "res://assets/models/"

# Biome kits (art/KIT_MATRIX.md): stage number -> decor kind ->
# candidate model files from that stage's own kit. Where a stage/kind
# pair is listed here it wins over the global MODEL_FILES; where the
# kit has no fitting piece for a decor slot, the global table and then
# the placeholder still apply. Only side-dressing sized pieces are in
# the cadence table: signature centerpieces (rotunda, windmill,
# citadel, kings, trebuchet) have no segment-decor slot and stay with
# the authored scenery layer. The stage 10 gate_crown slot is the one
# exception: it instances the citadel waterfall (see _waterfall_node).
const BIOME_MODELS := {
    2: {"tower": ["stage2_urn.glb", "stage2_statue.glb", "stage2_hedge.glb"]},
    3: {"tree": ["oak_tree.glb", "pine_tree.glb", "stage3_crag.glb"]},
    4: {"ice_crystal": ["stage4_ice_block.glb", "kit_snow.glb", "stage4_ice_block.glb"]},
    5: {"furnace_column": ["stage5_crucible.glb", "stage5_furnace.glb", "kit_fissures.glb"]},
    6: {"mill_block": ["stage6_wheat.glb", "stage6_sunflowers.glb", "stage6_cart.glb"]},
    7: {"tower": ["stage7_ossuary.glb", "stage7_candles.glb", "stage7_reliquary.glb"]},
    8: {"tower": ["stage8_ravine.glb", "stage8_ledge.glb", "stage8_broken_span.glb"]},
    9: {"tower": ["stage9_ruin.glb", "stage9_palisade.glb", "stage9_snag.glb"]},
    10: {"tower": ["stage10_lion.glb", "stage10_royal_standard.glb", "castle_tower.glb"]},
}

# Citadel waterfall (KIT_MATRIX, stage 10): the Water surface texture
# repeats vertically; scrolling UV1 offset Y from 0 to -1 over 2.4 s
# gives the specified ~2.5 m/s fall. One shared material instance
# keeps every waterfall in phase, as the matrix prescribes.
const WATERFALL_FILE := "stage10_waterfall.glb"
const WATERFALL_PERIOD := 2.4
static var _water_material: StandardMaterial3D = null

var _game: Node3D
var _stage_number := 1
var _stone: Material
var _trim: Material


func _init(game: Node3D = null, stage_number: int = 1) -> void:
    _game = game
    _stage_number = stage_number
    var recipe: Dictionary = SegmentBuilderScript.StageGenerator.STAGES[stage_number - 1]
    _stone = Art.material(recipe["color"])
    _stone.roughness = 0.95
    _trim = Art.material(Color("#dbbd7f"), 0.3)


func build_segment(parent: Node3D, segment: Dictionary) -> Array:
    var created: Array = []
    var index := int(segment["index"])
    for entry in segment["platforms"]:
        _adopt(parent, _platform_node(entry), index, created)
    for entry in segment["hazards"]:
        _adopt(parent, _hazard_node(entry), index, created)
    for entry in segment["enemies"]:
        _adopt(parent, _enemy_node(entry), index, created)
    for entry in segment["decor"]:
        _adopt(parent, _decor_node(entry), index, created)
    var checkpoint: Dictionary = segment["checkpoint"]
    if not checkpoint.is_empty():
        _adopt(parent, _checkpoint_node(checkpoint), index, created)
    return created


# Builds a single entry of the given bucket under the parent. The
# SegmentStreamer uses this for stage-persistent entries (floors)
# that are not tied to one segment's lifetime.
func build_entry(parent: Node3D, bucket: String, entry: Dictionary, segment_index: int) -> Node3D:
    var created: Array = []
    match bucket:
        "platforms":
            _adopt(parent, _platform_node(entry), segment_index, created)
        "hazards":
            _adopt(parent, _hazard_node(entry), segment_index, created)
        "enemies":
            _adopt(parent, _enemy_node(entry), segment_index, created)
        "decor":
            _adopt(parent, _decor_node(entry), segment_index, created)
        "checkpoint":
            _adopt(parent, _checkpoint_node(entry), segment_index, created)
    return created[0] if not created.is_empty() else null


func _adopt(parent: Node3D, node: Node3D, segment_index: int, created: Array) -> void:
    if node == null:
        return
    node.set_meta("segment_index", segment_index)
    parent.add_child(node)
    created.append(node)


func _platform_node(entry: Dictionary) -> Node3D:
    var kind := str(entry["kind"])
    if kind == "bridge":
        var bridge = MovingPlatform.new()
        bridge.name = str(entry["name"])
        bridge.position = entry["position"]
        bridge.travel = float(entry["travel"])
        bridge.period = float(entry["period"])
        var dimensions: Vector3 = entry["size"]
        Art.box(bridge, dimensions, Vector3.ZERO, _trim)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        bridge.add_child(collision)
        return bridge
    var material: Material = _trim if kind == "solid" else _stone
    return _solid_node(str(entry["name"]), entry["size"], entry["position"], material)


func _solid_node(node_name: String, dimensions: Vector3, at: Vector3, material: Material) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = at
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    Art.box(body, dimensions, Vector3.ZERO, material)
    return body


func _hazard_node(entry: Dictionary) -> Node3D:
    var kind := str(entry["kind"])
    if kind == "ice":
        return _ice_node(entry)
    var hazard = Hazard.new()
    hazard.name = "%s_%d_%d" % [kind, int(entry["position"].x), int(entry["position"].z)]
    hazard.kind = kind
    hazard.position = entry["position"]
    hazard.phase = float(entry.get("phase", 0.0))
    hazard.period = float(entry.get("period", 3.6))
    hazard.damage = _hazard_damage(20)
    if entry.has("size"):
        hazard.dimensions = entry["size"]
    if kind == "saw":
        hazard.travel = float(entry.get("travel", 0.0))
    return hazard


func _ice_node(entry: Dictionary) -> Area3D:
    var area := Area3D.new()
    area.name = "IcePatch%d" % int(entry["position"].z)
    area.position = entry["position"]
    var dimensions: Vector3 = entry["size"]
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    area.add_child(collision)
    var material := Art.material(Color("#d0f0f3"), 0.3)
    material.roughness = 0.12
    Art.box(area, Vector3(dimensions.x, 0.04, dimensions.z), Vector3(0, -0.22, 0), material)
    area.body_entered.connect(func(body: Node3D):
        if body.is_in_group("player"):
            body.set("surface_acceleration", 0.22)
    )
    area.body_exited.connect(func(body: Node3D):
        if body.is_in_group("player"):
            body.set("surface_acceleration", 1.0)
    )
    return area


func _enemy_node(entry: Dictionary) -> Node3D:
    var kind := str(entry["kind"])
    var enemy = EnemyScript.new()
    enemy.archetype = kind
    enemy.position = entry["position"]
    enemy.name = "Captain" if kind == "captain" else kind.capitalize()
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.55
    shape.height = 1.8
    collision.shape = shape
    enemy.add_child(collision)
    return enemy


func _checkpoint_node(entry: Dictionary) -> Area3D:
    var area := Area3D.new()
    var at: Vector3 = entry["position"]
    # Long stages carry a checkpoint lattice, so streamed checkpoints
    # follow the side_stage_one naming: the authored one keeps the
    # plain name, the rest are z-suffixed. Each binds its own spawn
    # position, like side_stage_one does; without the bind the game
    # would fall back to the z=16 default for every checkpoint.
    area.name = "Checkpoint" if is_equal_approx(at.z, SegmentBuilderScript.CHECKPOINT_Z) else "Checkpoint%d" % int(at.z)
    area.position = at
    var dimensions: Vector3 = entry["size"]
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    area.add_child(collision)
    var material := Art.material(Color("#65ddcb"))
    material.emission_enabled = true
    material.emission = Color("#299b87")
    Art.box(area, Vector3(dimensions.x, 0.05, 0.35), Vector3(0, -0.95, 0), material)
    if _game != null and _game.has_method("_on_checkpoint_entered"):
        area.body_entered.connect(Callable(_game, "_on_checkpoint_entered").bind(Vector3(at.x, 1.1, at.z)))
    return area


func _decor_node(entry: Dictionary) -> Node3D:
    var kind := str(entry["kind"])
    if _stage_number == 10 and kind == "gate_crown":
        var fall := _waterfall_node(entry)
        if fall != null:
            return fall
    var model := _model_instance(kind, int(entry.get("variant", 0)))
    if model != null:
        model.name = "Decor_%s" % kind
        model.position = entry["position"]
        return model
    return _decor_placeholder(entry)


func _model_instance(kind: String, variant: int) -> Node3D:
    var candidates: Array = []
    var biome: Dictionary = BIOME_MODELS.get(_stage_number, {})
    if biome.has(kind):
        candidates = biome[kind]
    else:
        candidates = MODEL_FILES.get(kind, [])
    if candidates.is_empty():
        return null
    var path := MODELS_ROOT + str(candidates[variant % candidates.size()])
    if not ResourceLoader.exists(path):
        return null
    var scene := load(path) as PackedScene
    if scene == null:
        return null
    var node := scene.instantiate() as Node3D
    if node != null:
        node.set_meta("model_path", path)
    return node


# The stage 10 crown slot becomes the citadel waterfall: the model is
# 6 m tall with its base at Y=0, the crown entry floats at the gate
# lintel height, so the instance is lowered until its base reaches
# the ground plane. Its Water surface is rebound to the one shared
# scrolling material; the StoneTrim foam surface stays untouched.
func _waterfall_node(entry: Dictionary) -> Node3D:
    var path := MODELS_ROOT + WATERFALL_FILE
    if not ResourceLoader.exists(path):
        return null
    var scene := load(path) as PackedScene
    if scene == null:
        return null
    var node := scene.instantiate() as Node3D
    if node == null:
        return null
    node.name = "Decor_gate_crown"
    node.set_meta("model_path", path)
    var at: Vector3 = entry["position"]
    node.position = Vector3(at.x, 0.0, at.z)
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := mesh_node as MeshInstance3D
        for surface in range(mesh_instance.mesh.get_surface_count()):
            var material := mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D
            if material != null and material.resource_name == "Water":
                if _water_material == null:
                    _water_material = material.duplicate() as StandardMaterial3D
                mesh_instance.set_surface_override_material(surface, _water_material)
    return node


# Advances the shared waterfall scroll from absolute time, so the
# streamer can call it every physics frame at no bookkeeping cost.
static func update_waterfall() -> void:
    if _water_material == null:
        return
    var seconds := Time.get_ticks_msec() / 1000.0
    _water_material.uv1_offset.y = -fmod(seconds / WATERFALL_PERIOD, 1.0)


func _decor_placeholder(entry: Dictionary) -> Node3D:
    var root := Node3D.new()
    root.name = "Decor_%s" % str(entry["kind"])
    root.position = entry["position"]
    match str(entry["kind"]):
        "tree":
            Art.cylinder(root, 0.22, 3, Vector3.UP * 1.5, _trim)
            Art.cylinder(root, 1.6, 3, Vector3.UP * 3.5, Art.material(Color("#376c52")), true)
        "ice_crystal":
            Art.cylinder(root, 1.0, 4.5, Vector3.UP * 2, Art.material(Color("#b0e0f0")), true)
        "furnace_column":
            Art.cylinder(root, 1.0, 5.5, Vector3.UP * 2.7, _stone)
            Art.cylinder(root, 1.1, 0.4, Vector3.UP * 5.5, Art.material(Color("#eb8b3c")))
        "mill_block":
            Art.box(root, Vector3(2.6, 2.5, 2.6), Vector3.UP * 1.25, _trim)
        "tower":
            Art.cylinder(root, 0.7, 3.5 + _stage_number * 0.15, Vector3.UP * 1.75, _stone)
            Art.box(root, Vector3(1.7, 0.25, 1.7), Vector3.UP * 3.6, _trim)
        "gate_post", "gate_lintel", "gate_crown":
            var material: Material = _stone if entry["kind"] == "gate_post" else _trim
            Art.box(root, entry["size"], Vector3.ZERO, material)
        _:
            Art.box(root, entry.get("size", Vector3(1, 1, 1)), Vector3.ZERO, _stone)
    return root


func _hazard_damage(amount: int) -> int:
    if _game != null and _game.has_method("_hazard_damage"):
        return int(_game.call("_hazard_damage", amount))
    return amount
