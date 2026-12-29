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
    "edge_border": ["edge_border.glb"],
    "edge_grass": ["edge_grass.glb"],
    "edge_rubble": ["edge_rubble.glb"],
}
const MODELS_ROOT := "res://assets/models/"

# Ground textures (art/KIT_MATRIX.md, polish kit 3B): stage number ->
# [texture base name under assets/materials/, one full repeat in
# metres]. The floor material samples them with world triplanar UVs
# at 1/repeat scale, so neighbouring floor slabs share one phase
# (common origin at the world origin), exactly as the matrix
# prescribes. Stage 1 never reaches this table: it stays on the
# authored build() path with its pavestone floor.
const GROUND_TEXTURES := {
    2: ["ground_garden", 3.0],
    3: ["ground_cliff", 4.0],
    4: ["ground_ice", 5.0],
    5: ["ground_slag", 3.0],
    6: ["ground_mill", 4.0],
    7: ["ground_catacomb", 4.0],
    8: ["ground_gorge", 5.0],
    9: ["ground_forest", 2.5],
    10: ["ground_marble", 4.0],
}
const MATERIALS_ROOT := "res://assets/materials/"

# Render-12 roughness pass (docs/RENDER-12.md): one roughness value
# per biome ground, so the PBR specular (and with it the Fresnel
# sheen at grazing angles) reads differently per world — polished
# ice and citadel marble shine, garden earth and forest floor stay
# matte. A uniform value per material: no extra texture, no cost.
const GROUND_ROUGHNESS := {
    2: 0.95, # garden earth
    3: 0.9, # cliff stone
    4: 0.35, # ice
    5: 0.9, # slag
    6: 0.95, # mill earth
    7: 0.85, # catacomb stone
    8: 0.9, # gorge stone
    9: 1.0, # forest floor
    10: 0.45, # polished marble
}

# Rock v2 kit (KIT_MATRIX polish): the rocks are the dressing of the
# cliff and the gorge; on stages 3, 8 and 9 every third side-dressing
# slot instances a rock_v2 variant instead of the biome piece, mixed
# in deterministically from the slot's z and variant.
const ROCK_V2_FILES := ["rock_v2_cluster.glb", "rock_v2_ridge.glb", "rock_v2_slab.glb", "rock_v2_spire.glb"]
const ROCK_DECOR_STAGES := [3, 8, 9]

# Barricade v2 (KIT_MATRIX polish): 10.2 x 1.0 x 1.2 m native size.
# Solids that play the barricade/hurdle role instance it as their
# visual shell, scaled onto the unchanged tested collider.
const BARRICADE_V2_FILE := "barricade_v2.glb"
const BARRICADE_V2_SIZE := Vector3(10.2, 1.0, 1.2)

# Biome kits (art/KIT_MATRIX.md): stage number -> decor kind ->
# candidate model files from that stage's own kit. Where a stage/kind
# pair is listed here it wins over the global MODEL_FILES; where the
# kit has no fitting piece for a decor slot, the global table and then
# the placeholder still apply. Only side-dressing sized pieces are in
# the cadence table: signature centerpieces (rotunda, windmill,
# citadel, kings, trebuchet, waterfall) have no segment-decor slot;
# they are placed by the authored SignaturePlacements layer, which
# reaches the waterfall through make_waterfall() below.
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
var _ground: Material


func _init(game: Node3D = null, stage_number: int = 1) -> void:
    _game = game
    _stage_number = stage_number
    var recipe: Dictionary = SegmentBuilderScript.StageGenerator.STAGES[stage_number - 1]
    _stone = Art.material(recipe["color"])
    _stone.roughness = 0.95
    _trim = Art.material(Color("#dbbd7f"), 0.3)
    _ground = _make_ground_material(stage_number, recipe)


# The long-stage floor material: the stage's own ground texture pair
# (diffuse + normal) from the polish kit, tinted toward the recipe
# colour the same way StageGenerator.build() tints its pavestone
# floor, so the biome palette survives under the texture. World
# triplanar UVs at 1/repeat keep one shared phase across slabs.
# Falls back to the plain recipe stone when a texture is missing.
func _make_ground_material(stage_number: int, recipe: Dictionary) -> Material:
    if not GROUND_TEXTURES.has(stage_number):
        return _stone
    var spec: Array = GROUND_TEXTURES[stage_number]
    var diffuse_path := MATERIALS_ROOT + str(spec[0]) + ".png"
    if not ResourceLoader.exists(diffuse_path):
        return _stone
    var material := StandardMaterial3D.new()
    material.albedo_texture = load(diffuse_path) as Texture2D
    material.albedo_color = Color.WHITE.lerp(recipe["color"], 0.2)
    var normal_path := MATERIALS_ROOT + str(spec[0]) + "_normal.png"
    if ResourceLoader.exists(normal_path):
        material.normal_enabled = true
        material.normal_texture = load(normal_path) as Texture2D
    material.roughness = float(GROUND_ROUGHNESS.get(stage_number, 0.95))
    material.uv1_triplanar = true
    material.uv1_world_triplanar = true
    material.uv1_scale = Vector3.ONE / float(spec[1])
    return material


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
        _add_moving_platform_visual(bridge, dimensions)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        bridge.add_child(collision)
        return bridge
    if kind == "floor":
        return _solid_node(str(entry["name"]), entry["size"], entry["position"], _ground)
    var material: Material = _trim if kind == "solid" else _stone
    var body := _solid_node(str(entry["name"]), entry["size"], entry["position"], material)
    if kind == "solid" and _is_barricade(str(entry["name"])):
        _add_barricade_visual(body, entry["size"])
    return body


# Gameplay-kit moving platform visual: the kit model is 3 x 0.40 x 2 m
# with its walking plane on top (Y = 0.40), so scaled to the bridge
# dimensions and dropped by half the thickness, its top face lands
# exactly on the collision box top. Falls back to the trim box.
func _add_moving_platform_visual(bridge: Node3D, dimensions: Vector3) -> void:
    var platform_visual := _instance_file("moving_platform.glb")
    if platform_visual == null:
        Art.box(bridge, dimensions, Vector3.ZERO, _trim)
        return
    platform_visual.name = "MovingPlatformVisual"
    platform_visual.scale = Vector3(dimensions.x / 3.0, dimensions.y / 0.4, dimensions.z / 2.0)
    platform_visual.position = Vector3(0, -dimensions.y * 0.5, 0)
    bridge.add_child(platform_visual)


# Barricade-role solids (authored *Barricade/*Hurdle blocks and the
# scatter hurdles) wear the barricade_v2 model as a visual shell.
# The collision box and the body stay exactly as built; only the
# plain box mesh is swapped for the model, scaled onto the collider.
func _is_barricade(node_name: String) -> bool:
    return node_name.contains("Barricade") or node_name.contains("Hurdle") \
        or node_name.begins_with("ScatterSolid")


func _add_barricade_visual(body: StaticBody3D, dimensions: Vector3) -> void:
    var path := MODELS_ROOT + BARRICADE_V2_FILE
    if not ResourceLoader.exists(path):
        return
    var scene := load(path) as PackedScene
    if scene == null:
        return
    var model := scene.instantiate() as Node3D
    if model == null:
        return
    for child in body.get_children():
        if child is MeshInstance3D:
            child.queue_free()
    model.name = "BarricadeV2Visual"
    model.set_meta("model_path", path)
    model.scale = Vector3(
        dimensions.x / BARRICADE_V2_SIZE.x,
        dimensions.y / BARRICADE_V2_SIZE.y,
        dimensions.z / BARRICADE_V2_SIZE.z)
    # The kit model's base sits at Y=0 (ASSET_CONTRACT pivot); the
    # body origin is the collider centre, so drop the shell by half
    # the collider height to stand it on the floor.
    model.position = Vector3(0, -dimensions.y * 0.5, 0)
    body.add_child(model)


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
    # Gameplay-kit flag instead of the flat glowing strip; it stands at
    # the right-hand edge of the checkpoint zone, base on the ground
    # (the area origin rides 1 m above it). The primitive strip stays
    # as fallback if the model is missing.
    var flag := _instance_file("checkpoint_flag.glb")
    if flag != null:
        flag.name = "CheckpointFlagVisual"
        flag.position = Vector3(dimensions.x * 0.5 - 0.8, -1.0, 0)
        area.add_child(flag)
        area.body_entered.connect(_on_checkpoint_body.bind(flag))
    else:
        var material := Art.material(Color("#65ddcb"))
        material.emission_enabled = true
        material.emission = Color("#299b87")
        Art.box(area, Vector3(dimensions.x, 0.05, 0.35), Vector3(0, -0.95, 0), material)
    if _game != null and _game.has_method("_on_checkpoint_entered"):
        area.body_entered.connect(Callable(_game, "_on_checkpoint_entered").bind(Vector3(at.x, 1.1, at.z)))
    return area


# Checkpoint activation visual: when the player crosses, the flag's
# Velvet surface swaps to the shared active material (KIT_MATRIX).
# The game's own _on_checkpoint_entered connection above is untouched.
func _on_checkpoint_body(body: Node3D, flag: Node3D) -> void:
    if body != null and body.is_in_group("player"):
        Art.set_checkpoint_flag_active(flag)


func _decor_node(entry: Dictionary) -> Node3D:
    var kind := str(entry["kind"])
    var model := _model_instance(kind, int(entry.get("variant", 0)), entry["position"])
    if model != null:
        model.name = "Decor_%s" % kind
        model.position = entry["position"]
        if kind.begins_with("edge"):
            # Edge pieces are authored long in X; turned a quarter
            # they run along the lane edge in Z. Grass and rubble
            # also take a small per-variant yaw, as the matrix
            # allows them rotated.
            model.rotation.y = PI * 0.5
            if kind != "edge_border":
                model.rotation.y += (int(entry.get("variant", 0)) - 1) * 0.18
        return model
    return _decor_placeholder(entry)


func _model_instance(kind: String, variant: int, at: Vector3) -> Node3D:
    # Rock v2 substitution (see ROCK_DECOR_STAGES): every third
    # side-dressing slot on the cliff/gorge/forest stages instances a
    # rock instead of the biome piece.
    if _stage_number in ROCK_DECOR_STAGES and not kind.begins_with("edge") \
            and not kind.begins_with("gate"):
        var slot := int(round(at.z / 8.0)) + variant
        if posmod(slot, 3) == 0:
            var rock := _instance_file(ROCK_V2_FILES[posmod(slot, ROCK_V2_FILES.size())])
            if rock != null:
                return rock
    var candidates: Array = []
    var biome: Dictionary = BIOME_MODELS.get(_stage_number, {})
    if biome.has(kind):
        candidates = biome[kind]
    else:
        candidates = MODEL_FILES.get(kind, [])
    if candidates.is_empty():
        return null
    return _instance_file(str(candidates[variant % candidates.size()]))


func _instance_file(file_name: String) -> Node3D:
    var path := MODELS_ROOT + file_name
    if not ResourceLoader.exists(path):
        return null
    var scene := load(path) as PackedScene
    if scene == null:
        return null
    var node := scene.instantiate() as Node3D
    if node != null:
        node.set_meta("model_path", path)
    return node


# The citadel waterfall, built for the SignaturePlacements layer:
# the model is 6 m tall with its base at Y=0, so the caller places
# the returned node with its base on the ground plane. Its Water
# surface is rebound to the one shared scrolling material; the
# StoneTrim foam surface stays untouched.
static func make_waterfall() -> Node3D:
    var path := MODELS_ROOT + WATERFALL_FILE
    if not ResourceLoader.exists(path):
        return null
    var scene := load(path) as PackedScene
    if scene == null:
        return null
    var node := scene.instantiate() as Node3D
    if node == null:
        return null
    node.set_meta("model_path", path)
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := mesh_node as MeshInstance3D
        for surface in range(mesh_instance.mesh.get_surface_count()):
            var material := mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D
            if material != null and material.resource_name == "Water":
                if _water_material == null:
                    _water_material = material.duplicate() as StandardMaterial3D
                    # Render-12 water fake (docs/RENDER-12.md): the
                    # Mobile renderer has no planar reflection pass,
                    # so the water reads the sky through its PBR
                    # specular instead — near-mirror roughness and a
                    # touch of metallic give the env reflection (and
                    # real Fresnel at grazing angles) for free.
                    _water_material.roughness = 0.08
                    _water_material.metallic = 0.05
                mesh_instance.set_surface_override_material(surface, _water_material)
    return node


# Still-water polish for placed kit models (stage 2 fountain): any
# surface whose baked material is named "Water" is rebound to one
# shared duplicate with the same near-mirror finish as the waterfall
# (render-12, docs/RENDER-12.md). No scroll — the surface is a basin,
# not a fall. The source material's colour/texture is preserved by
# duplicating the first Water material encountered.
static var _still_water_material: StandardMaterial3D = null

static func polish_water_surfaces(node: Node) -> void:
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := mesh_node as MeshInstance3D
        for surface in range(mesh_instance.mesh.get_surface_count()):
            var material := mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D
            if material != null and material.resource_name == "Water":
                if _still_water_material == null:
                    _still_water_material = material.duplicate() as StandardMaterial3D
                    _still_water_material.roughness = 0.08
                    _still_water_material.metallic = 0.05
                mesh_instance.set_surface_override_material(surface, _still_water_material)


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
