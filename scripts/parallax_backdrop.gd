class_name ParallaxBackdrop
extends Node3D

# Five-layer parallax backdrops for every stage (Astra kit,
# art/KIT_MATRIX.md "Oldalnézeti parallax"). The kit ships pre-rendered
# 1280x720 WebP layers per stage under assets/backgrounds/parallax/:
#
#   01_sky.webp        factor 0.00  opaque, full sky
#   02_far.webp        factor 0.07  distant vista
#   03_middle.webp     factor 0.19  landmark buildings
#   04_near.webp       factor 0.43  near backdrop behind the lane
#   05_foreground.webp factor 1.12  foreground strip, bottom fifth only
#
# The actors and the physical course sit between 04 and 05. Layer edge
# columns match, so tiles repeat horizontally (never vertically); one
# tile spans 15.644 m on stage 1 and 21.333 m on stages 2-10 — exactly
# the side camera's visible width, with the painted ground line at 75%
# of the image height, where the side camera holds the floor at rest.
#
# Two node sets share the same five textures (loaded once):
# - SideLayers: YZ quads behind the lane (+X, increasing distance per
#   layer) plus the foreground strip in front of it (-X). They live on
#   render layer 3, which only the side camera's cull mask includes,
#   and scroll against the camera: each layer group is re-based every
#   frame to cam_z - fposmod(cam_z * factor, tile_width) - tile_width,
#   so a painted feature drifts at exactly its matrix factor relative
#   to the world while three tiles always cover the view. 15 quads.
# - HorizonLayers: the three distant layers (sky/far/middle) as large
#   XY cards far ahead of the third-person camera, on render layer 2,
#   which only the third-person cull mask includes. They follow the
#   camera rigidly (at infinity, 0% relative motion) and leave the 3D
#   WorldScenery in front of them untouched, as the matrix prescribes
#   for the outside view. 3 quads.
#
# All materials are unshaded, nothing casts shadows, and the per-frame
# cost is a handful of position writes — mobile-safe. Stage 1 uses its
# own kit (tile 15.644 m, view height 8.8 m); per the matrix, its old
# SideBackdrop panorama is switched off by StageGenerator when this
# layer is built (the node stays in the tree).

const LAYER_FILES := ["01_sky.webp", "02_far.webp", "03_middle.webp", "04_near.webp", "05_foreground.webp"]
const LAYER_NAMES := ["01Sky", "02Far", "03Middle", "04Near", "05Foreground"]
const LAYER_FACTORS := [0.0, 0.07, 0.19, 0.43, 1.12]
const SIDE_X := [46.0, 34.0, 24.0, 15.0, -14.0]
const SIDE_RENDER_LAYER := 4 # Render layer 3: side-view cull mask only.
const HORIZON_RENDER_LAYER := 2 # Render layer 2: third-person cull mask only.
# Horizon cards for sky / far / middle: [distance, width, height].
const HORIZON_CARDS := [[260.0, 760.0, 340.0], [225.0, 640.0, 280.0], [190.0, 540.0, 230.0]]

var _rig: Node3D = null
var _tile_width := 21.333
var _side_layers: Array = []
var _horizon: Node3D = null
# Stage one only: the camera tilts and follows hills, so the layers do too.
const CameraRig = preload("res://scripts/camera_rig.gd")
const SideStageOne = preload("res://scripts/side_stage_one.gd")
const Upright = preload("res://scripts/side_upright.gd")
const COURSE_DROPS := [0.0, 0.03, 0.08, 0.16, 0.0]
# Cooler and dimmer behind the painted walkway, so the route reads first; the
# near layer also sits lower, or its wall would look like more floor.
const COURSE_TINTS := [Color.WHITE, Color(0.96,0.98,1.0), Color(0.86,0.91,0.97), Color(0.58,0.68,0.80), Color.WHITE]
const COURSE_SINK := [0.0, 0.0, 0.0, 0.9, 0.0]
const COURSE_LOWEST := -1.4667 + CameraRig.COURSE_FLOOR_CENTER
# Stage one shuffles its backdrop with the course: every moving layer is one
# long strip that walks to and fro over the painting. It may only turn at these
# image columns (tree, summit or stone centres), where the mirrored half still
# reads as one object, or carry on across the matching left and right edges.
# Per layer: columns to turn at walking right, then walking left.
const COURSE_TURNS := [[],
    [[178, 540, 985], [178, 540, 985]],
    [[261, 421, 515, 842], [371, 754, 842]],
    [[344, 547, 944], [344, 547, 944]],
    []]
const COURSE_IMAGE := 1280
const COURSE_SKY_TRIM := 6.0/1280.0
const COURSE_SHORTEST := 340 # Image pixels before the strip may turn again.
const COURSE_CAMERA := 40.0 # How far past both ends of the course the strips reach.
const COURSE_MARGIN := 16.0 # Half a very wide phone screen, and some.
# Extra pictures of stage one: castle gates before the middle layer, and
# flowers along the bottom edge of the screen, well below the walkway.
const COURSE_ART := "res://assets/backgrounds/side_stage01/%s.webp"
const GATE_SIZE := Vector2(13.8, 5.0)
const GATE_FOOT := -2.6
const GATE_COLUMN := 585.0 # The park between the painted towers: never tower before tower.
const GATE_APART := 26.0
const BORDER_SIZE := Vector2(7.6, 1.48)
const BORDER_TOP := -3.65
var _course := false
var _earth: MeshInstance3D

static func build(game: Node3D, number: int) -> Node3D:
    var backdrop := ParallaxBackdrop.new()
    backdrop.name = "ParallaxBackdrop"
    game.add_child(backdrop)
    backdrop._setup(number)
    return backdrop

func _setup(number: int) -> void:
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Follows the camera every frame.
    var stage_dir := "res://assets/backgrounds/parallax/stage%02d" % number
    _course = number == 1
    _tile_width = 15.644 if number == 1 else 21.333
    var view_height := 8.8 if number == 1 else 12.0
    var center_y := 0.0 if number == 1 else 3.0
    var textures: Array = []
    for file_name in LAYER_FILES:
        var path := "%s/%s" % [stage_dir, file_name]
        textures.append(load(path) as Texture2D if ResourceLoader.exists(path) else null)
    # Side courses 2-10 bring their own painted places (side_world_backdrop.gd).
    var host := get_parent()
    if number == 1 or not host.has_method("on_side_course") or not host.on_side_course():
        _build_side_layers(textures, view_height, center_y)
    if not _course: # Its 3D view has a backdrop of its own.
        _build_horizon_layers(textures)

func _layer_material(texture: Texture2D, transparent: bool) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = texture
    if transparent:
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    return mat

func _build_side_layers(textures: Array, view_height: float, center_y: float) -> void:
    var root := Node3D.new()
    root.name = "SideLayers"
    add_child(root)
    for i in range(LAYER_FILES.size()):
        if textures[i] == null:
            continue
        var group := Node3D.new()
        group.name = "SideLayer%s" % LAYER_NAMES[i]
        root.add_child(group)
        if _course and not COURSE_TURNS[i].is_empty():
            group.add_child(_course_strip(i, textures[i], view_height))
            if i == 2:
                _course_gates(group)
            _side_layers.append({"group": group, "factor": LAYER_FACTORS[i], "x": SIDE_X[i], "drop": COURSE_DROPS[i], "sink": COURSE_SINK[i], "strip": true})
            continue
        # The approved stage-one look has no foreground strip over the course.
        group.visible = not (_course and i == 4)
        var mesh := QuadMesh.new()
        mesh.size = Vector2(_tile_width, view_height)
        var mat := _layer_material(textures[i], i > 0)
        if _course:
            mat.albedo_color = COURSE_TINTS[i]
            mat.texture_repeat = false # No bottom row bleeding into the top edge.
            if i == 0: # The sky's outermost columns are a shade too bright.
                mat.uv1_scale.x = 1.0-2.0*COURSE_SKY_TRIM
                mat.uv1_offset.x = COURSE_SKY_TRIM
        for k in range(3):
            var tile := MeshInstance3D.new()
            tile.name = "ParallaxSide%s" % LAYER_NAMES[i]
            tile.mesh = mesh
            tile.material_override = mat
            tile.position = Vector3(SIDE_X[i], center_y, (float(k) + 0.5) * _tile_width)
            tile.rotation.y = -PI * 0.5
            if _course and i == 0 and k != 1:
                tile.scale.x = -1.0 # Mirrored neighbours hide the sky seam.
            if _course and i == 0:
                tile.scale.y = 1.06 # Always reaches past the top edge.
            tile.layers = SIDE_RENDER_LAYER
            tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            group.add_child(tile)
        _side_layers.append({"group": group, "factor": LAYER_FACTORS[i], "x": SIDE_X[i], "drop": COURSE_DROPS[i], "sink": COURSE_SINK[i]})
    if _course:
        _course_border(root)

func _course_reach(factor: float) -> Vector2:
    var course_end: float = get_parent().get_meta("side_course")["end"]
    return Vector2(-COURSE_CAMERA*factor-COURSE_MARGIN, (course_end+COURSE_CAMERA)*factor+COURSE_MARGIN)

# Every run of a layer's strip as [from and to column, from and to metre].
func _course_run_places(layer: int) -> Array:
    var reach := _course_reach(LAYER_FACTORS[layer])
    var at := reach.x
    var places := []
    for run: Vector2 in course_runs(SideStageOne.course_seed+layer, COURSE_TURNS[layer], (reach.y-reach.x)/_tile_width*COURSE_IMAGE):
        var next := at+absf(run.y-run.x)/COURSE_IMAGE*_tile_width
        places.append([run, Vector2(at, next)])
        at = next
    return places

func _course_card(group: Node3D, title: String, texture: Texture2D, size: Vector2, at: Vector3, tint: Color) -> MeshInstance3D:
    var card := MeshInstance3D.new()
    card.name = title
    card.mesh = QuadMesh.new()
    card.mesh.size = size
    var mat := _layer_material(texture, true)
    mat.albedo_color = tint
    mat.texture_repeat = false
    card.material_override = mat
    card.position = at
    card.rotation.y = -PI*0.5
    card.layers = SIDE_RENDER_LAYER
    card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    group.add_child(card, true)
    return card

func _course_gates(group: Node3D) -> void:
    var last := -INF
    for run: Array in _course_run_places(2):
        var share: float = (GATE_COLUMN-run[0].x)/(run[0].y-run[0].x)
        var z := lerpf(run[1].x, run[1].y, share)
        if share > 0.0 and share < 1.0 and z-last >= GATE_APART:
            _course_card(group, "CourseGate", load(COURSE_ART % "mid_c"), GATE_SIZE, Vector3(SIDE_X[2]-0.5, GATE_FOOT+GATE_SIZE.y*0.5, z), COURSE_TINTS[2])
            last = z

func _course_border(root: Node3D) -> void:
    var group := Node3D.new()
    group.name = "CourseBorder"
    root.add_child(group)
    var reach := _course_reach(LAYER_FACTORS[4])
    var size := Vector2(reach.y-reach.x, BORDER_SIZE.y)
    var card := _course_card(group, "CourseFlowers", load(COURSE_ART % "border"), size, Vector3(SIDE_X[4], BORDER_TOP-size.y*0.5, (reach.x+reach.y)*0.5), Color.WHITE)
    card.material_override.texture_repeat = true
    card.material_override.uv1_scale = Vector3(size.x/BORDER_SIZE.x, 0.98, 1)
    card.material_override.uv1_offset.y = 0.01
    _earth = Upright.earth(self, preload("res://assets/backgrounds/side_common/ground_earth.webp"), SIDE_X[4]-0.5)
    _side_layers.append({"group": group, "factor": LAYER_FACTORS[4], "x": SIDE_X[4], "drop": 0.0, "sink": 0.0, "strip": true})

func _course_strip(layer: int, texture: Texture2D, view_height: float) -> MeshInstance3D:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for run: Array in _course_run_places(layer):
        for corner: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
            tool.set_uv(Vector2(lerpf(run[0].x, run[0].y, corner.x)/COURSE_IMAGE, corner.y))
            tool.add_vertex(Vector3(SIDE_X[layer], (0.5-corner.y)*view_height, lerpf(run[1].x, run[1].y, corner.x)))
    var strip := MeshInstance3D.new()
    strip.name = "ParallaxSide%s" % LAYER_NAMES[layer]
    strip.mesh = tool.commit()
    var mat := _layer_material(texture, true)
    mat.albedo_color = COURSE_TINTS[layer]
    mat.texture_repeat = false
    strip.material_override = mat
    strip.layers = SIDE_RENDER_LAYER
    strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return strip

# The strip as [from column, to column] runs, at least `length` pixels in all.
static func course_runs(seed_value: int, turns: Array, length: float) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var runs := []
    var right := rng.randf() < 0.5
    var starts: Array = turns[1 if right else 0]
    var from := float(starts[rng.randi() % starts.size()])
    var covered := 0.0
    var turned := 0
    while covered < length:
        var stops := [float(COURSE_IMAGE) if right else 0.0]
        for turn: int in turns[0 if right else 1]:
            # Two turns at most before an edge, or it paces one spot.
            if turned < 2 and (turn-from)*(1.0 if right else -1.0) >= COURSE_SHORTEST:
                stops.append(float(turn))
        var to: float = stops[rng.randi() % stops.size()]
        runs.append(Vector2(from, to))
        covered += absf(to-from)
        if to == 0.0 or to == COURSE_IMAGE:
            from = COURSE_IMAGE-to # Straight on over the matching edge.
            turned = 0
        else:
            from = to
            right = not right
            turned += 1
    return runs

func _build_horizon_layers(textures: Array) -> void:
    _horizon = Node3D.new()
    _horizon.name = "HorizonLayers"
    add_child(_horizon)
    for i in range(HORIZON_CARDS.size()):
        if textures[i] == null:
            continue
        var card: Array = HORIZON_CARDS[i]
        var mesh := QuadMesh.new()
        mesh.size = Vector2(card[1], card[2])
        var tile := MeshInstance3D.new()
        tile.name = "ParallaxHorizon%s" % LAYER_NAMES[i]
        tile.mesh = mesh
        tile.material_override = _layer_material(textures[i], i > 0)
        # Painted ground line sits at 75% of the image: centre the card
        # a quarter height above the world floor so the line meets y=0.
        tile.position = Vector3(0, card[2] * 0.25, card[0])
        tile.rotation.y = PI
        tile.layers = HORIZON_RENDER_LAYER
        tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _horizon.add_child(tile)

func _process(_delta: float) -> void:
    if _rig == null or not is_instance_valid(_rig):
        var game := get_parent()
        if game == null:
            return
        _rig = game.get_node_or_null("Player/CameraPivot") as Node3D
        if _rig == null:
            return
    var cam_z := _rig.global_position.z
    for entry in _side_layers:
        var group := entry["group"] as Node3D
        if entry.has("strip"):
            group.position.z = cam_z * (1.0 - float(entry["factor"]))
        else:
            group.position.z = cam_z - fposmod(cam_z * float(entry["factor"]), _tile_width) - _tile_width
        if _course:
            var centre := _rig.global_position.y
            var drop := maxf(0.0, centre - COURSE_LOWEST) * float(entry["drop"])
            group.position.y = centre - float(entry["x"]) * tan(CameraRig.COURSE_TILT) - drop - float(entry["sink"])
            if float(entry["factor"]) == 0.0:
                var tall := Upright.growth(_rig)
                group.scale = Vector3(1, tall, tall)
                group.position.z = cam_z - _tile_width * 1.5 * tall
                group.position.y += (tall - 1.0) * 8.8 * 0.53
            elif float(entry["factor"]) == LAYER_FACTORS[4]:
                group.position.y -= _rig.side_sink()
    if _earth != null:
        var level := _rig.global_position.y - SIDE_X[4] * tan(CameraRig.COURSE_TILT)
        Upright.follow(_earth, _rig, level - _rig.side_sink() + BORDER_TOP - BORDER_SIZE.y, cam_z)
    if _horizon != null:
        _horizon.position = Vector3(_rig.global_position.x, 0, cam_z)
