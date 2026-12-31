extends RefCounted
# A tall phone shows far more above and below the side route than the painted
# strips cover: here the sky grows with the screen and earth fills the foot.
const LAYER := 4 # Side camera only.
const WIDTH := 16.0 # Metres; an upright screen shows 9.4.
const DEPTH := 14.0
const VEIL := 0.75 # The flowers' lower part sinks into the earth.
# The soil under each land, and how far it hides the brown of the common picture.
const LANDS := {2:Color(0.92,0.74,0.5,0.4), 3:Color(0.86,0.8,0.7,0.6), 4:Color(0.7,0.82,1.0,0.8), 5:Color(0.8,0.5,0.42,0.7),
    7:Color(0.72,0.72,0.8,0.75), 8:Color(0.62,0.62,0.86,0.8), 9:Color(0.62,0.72,0.56,0.7), 10:Color(0.95,0.86,0.76,0.6),
    11:Color(0.62,0.7,0.78,0.75), 12:Color(1.35,0.98,0.6,0.9), 13:Color(0.52,0.58,1.1,0.9), 14:Color(0.56,0.66,0.42,0.75), 15:Color(1.15,1.08,1.05,0.85)}

# How much taller than lying down the sky must be.
static func growth(rig: Node3D) -> float:
    return maxf(1.0, rig.side_size()*0.84/8.8)

static func earth(parent: Node3D, texture: Texture2D, x: float, number := 1) -> MeshInstance3D:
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
    mat.set_shader_parameter("land", LANDS.get(number, Color(1, 1, 1, 0)))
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
