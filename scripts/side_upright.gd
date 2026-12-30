extends RefCounted
# A tall phone shows far more above and below the side route than the painted
# strips cover: here the sky grows with the screen and earth fills the foot.
const LAYER := 4 # Side camera only.
const WIDTH := 16.0 # Metres; an upright screen shows 10.4.
const DEPTH := 14.0
const VEIL := 0.75 # The flowers' lower part sinks into the earth.

# How much taller than lying down the sky must be.
static func growth(rig: Node3D) -> float:
    return maxf(1.0, rig.side_size()*0.74/8.8)

static func earth(parent: Node3D, texture: Texture2D, x: float) -> MeshInstance3D:
    var card := MeshInstance3D.new()
    card.name = "UprightEarth"
    var quad := QuadMesh.new()
    quad.size = Vector2(WIDTH, DEPTH)
    quad.center_offset = Vector3(0, -DEPTH*0.5, 0) # Hangs from its upper edge.
    card.mesh = quad
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://assets/materials/upright_earth.gdshader")
    mat.set_shader_parameter("ground", texture)
    mat.set_shader_parameter("veil", VEIL/DEPTH)
    mat.render_priority = 2
    card.material_override = mat
    card.rotation.y = -PI*0.5
    card.position.x = x
    card.layers = LAYER
    card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(card)
    return card

# `foot`: world height of the flowers' lower edge.
static func follow(card: MeshInstance3D, rig: Node3D, foot: float, at_z: float) -> void:
    card.visible = rig.upright() > 0.0
    if card.visible:
        card.global_position = Vector3(card.global_position.x, foot+VEIL, at_z)
        card.material_override.set_shader_parameter("travel", at_z*1.12)
