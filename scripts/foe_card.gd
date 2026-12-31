extends RefCounted
# The pictures of the painted foes: one atlas and one material for each kind,
# kept for good so that no fight has to build a shader or load a picture twice.
const FoeArt = preload("res://scripts/foe_art.gd")
const SHADER := preload("res://assets/materials/foe_card.gdshader")
static var _skins := {}
static var _quad: QuadMesh

static func skin(kind: String) -> ShaderMaterial:
    if kind not in _skins:
        var mat := ShaderMaterial.new()
        mat.shader = SHADER
        mat.set_shader_parameter("atlas", load("res://assets/foes/%s.webp" % kind))
        _skins[kind] = mat
    return _skins[kind]

static func make(kind: String) -> MeshInstance3D:
    if _quad == null:
        _quad = QuadMesh.new()
        _quad.size = Vector2.ONE
        _quad.subdivide_width = 7
        _quad.subdivide_depth = 9
        _quad.center_offset = Vector3(0, 0.5, 0)
    var card := MeshInstance3D.new()
    card.name = "FoeCard"
    card.mesh = _quad
    card.material_override = skin(kind)
    card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    card.top_level = true
    show_pose(card, kind, 0)
    return card

static func show_pose(card: MeshInstance3D, kind: String, index: int) -> void:
    var art: Dictionary = FoeArt.ART[kind]
    var pose: Array = art["poses"][index]
    var size: Vector2 = art["size"]
    card.set_instance_shader_parameter("region", Vector4(pose[0]/size.x, pose[1]/size.y, pose[2]/size.x, pose[3]/size.y))

# Which way a card has to turn to face this camera without leaning back.
static func upright(camera: Camera3D) -> Basis:
    var to_eye := camera.global_basis.z
    to_eye.y = 0.0
    to_eye = to_eye.normalized() if to_eye.length() > 0.01 else Vector3.BACK
    return Basis(Vector3.UP.cross(to_eye), Vector3.UP, to_eye)

# Puts the card with the weight of its picture over `foot`. `scale`: metres for
# one pixel. `lean` turns it around its foot, `stretch` squeezes it. `high`:
# 0 stands it on the foot, 1 hangs its middle there.
static func place(card: MeshInstance3D, kind: String, index: int, foot: Vector3, stand: Basis, scale: float, mirrored := false, stretch := Vector2.ONE, high := 0.0) -> void:
    var pose: Array = FoeArt.ART[kind]["poses"][index]
    var wide: float = pose[2]*scale*stretch.x
    var tall: float = pose[3]*scale*stretch.y
    var weight: float = 1.0-pose[4] if mirrored else pose[4]
    var at: Vector3 = foot+stand.x*(0.5-weight)*wide-stand.y*(1.0-pose[5])*tall*high
    card.global_transform = Transform3D(stand.scaled_local(Vector3(wide, tall, 1.0)), at)
    card.set_instance_shader_parameter("mirrored", 1.0 if mirrored else 0.0)

# A burst from the atlas of the shots that grows and crumbles where it is.
static func burst(game: Node, what: String, at: Vector3, width: float, time := 0.45, high := 0.0, mirrored := false) -> void:
    var camera := game.get_viewport().get_camera_3d()
    if camera == null:
        return
    var index := FoeArt.SHOTS.find(what)
    var card := make("shots")
    game.add_child(card)
    show_pose(card, "shots", index)
    var scale: float = width/FoeArt.ART["shots"]["poses"][index][2]
    var grow := func(done: float) -> void:
        place(card, "shots", index, at, upright(camera), scale*lerpf(0.55, 1.0, sqrt(done)), mirrored, Vector2.ONE, high)
        card.set_instance_shader_parameter("fade", clampf(2.0-done*2.0, 0.0, 1.0))
    grow.call(0.0)
    var tween := card.create_tween()
    tween.tween_method(grow, 0.0, 1.0, time)
    tween.tween_callback(card.queue_free)
