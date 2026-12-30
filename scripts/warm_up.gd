extends Node3D
# Draws everything that would otherwise first appear in the middle of a fight
# (foes, their warning mark, shots, the sword's arc, dust, the glow of helpers)
# for a few frames at the start, as specks before the camera. The phone builds
# its drawing programs then, and not at the first blow, where it would stall.

const Art = preload("res://scripts/art.gd")
const Slash = preload("res://scripts/slash_arc.gd")
const Shot = preload("res://scripts/projectile.gd")
const Pickup = preload("res://scripts/pickup.gd")
const GimmickArt = preload("res://scripts/gimmick_art.gd")
const Secrets = preload("res://scripts/secrets.gd")
const FRAMES := 10
const SPECK := 0.01

var _left := FRAMES

# Once for each view of a stage: the two cameras draw with different programs.
static func run(game: Node3D) -> void:
    if game.warmed.has(game.side_view):
        return
    game.warmed[game.side_view] = true
    var camera := game.get_viewport().get_camera_3d()
    if camera == null:
        return
    var specks: Node3D = load("res://scripts/warm_up.gd").new()
    specks.name = "WarmUp"
    specks.position = Vector3(0, 0, -6)
    specks.scale = Vector3.ONE*SPECK
    camera.add_child(specks)
    specks._fill(game)

func _fill(game: Node3D) -> void:
    Art.cylinder(self, 0.18, 0.5, Vector3.ZERO, Art.material(Color("#ffb73d")), true)
    var shot := MeshInstance3D.new()
    shot.mesh = SphereMesh.new()
    shot.material_override = Shot.skin()
    add_child(shot)
    for mirrored: float in [1.0, -1.0]: # The cut across is a mirrored one.
        var arc := MeshInstance3D.new()
        arc.mesh = Slash._mesh()
        arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        arc.material_override = Slash.skin(false)
        arc.material_override.set_shader_parameter("sweep", 0.5)
        arc.scale.x = mirrored
        add_child(arc)
    var cloud := Slash.dust(self)
    cloud.position = Vector3.ZERO
    cloud.local_coords = true # Or the puffs ignore the scale of the specks.
    cloud.scale_amount_min = SPECK
    cloud.scale_amount_max = SPECK
    cloud.emitting = true
    for picture: Texture2D in [Pickup.GLOW, Pickup.ART["heal"]]:
        var card := Sprite3D.new()
        card.texture = picture
        card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        add_child(card)
    # The moving parts and the secrets, in whichever view the stage opens.
    for soft: bool in [true, false]:
        GimmickArt._node(self, "warm", QuadMesh.new(), GimmickArt.material("crumble", true, soft), 7)
    for painted: bool in [true, false]:
        var panel := MeshInstance3D.new()
        panel.mesh = QuadMesh.new()
        panel.material_override = Secrets.panel_skin(painted)
        add_child(panel)
    var kinds := []
    for foe in game.get_tree().get_nodes_in_group("enemies"):
        if foe.archetype not in kinds and foe.visual_root:
            kinds.append(foe.archetype)
            add_child(foe.visual_root.duplicate(0))

func _process(_delta: float) -> void:
    _left -= 1
    if _left < 0:
        queue_free()
