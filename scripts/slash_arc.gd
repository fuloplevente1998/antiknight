extends RefCounted
# The visible reach of a blow: a bright arc sweeps through the air the sword
# covers. Also makes the dust under running feet. Plain meshes, no textures.
const TIME := 0.3
const STEPS := 16
static var _blade: ArrayMesh
static var _puff: GradientTexture2D

# `side`: the arc stands upright for the 2D camera, lies slanted for the 3D one.
static func swing(hero: Node3D, reach: float, side: bool, strong: bool) -> MeshInstance3D:
    var old := hero.get_node_or_null("SlashArc")
    if old:
        old.free()
    var arc := MeshInstance3D.new()
    arc.name = "SlashArc"
    arc.mesh = _mesh()
    arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var mat := skin(strong)
    arc.material_override = mat
    arc.scale = Vector3.ONE*reach*0.8
    arc.position = Vector3(0, 0.2, 0.15)
    # The mesh lies flat and starts at +X; that end rolls up for the overhead
    # chop. The cut across is mirrored to the sword hand (-X) and slanted.
    if side:
        arc.basis = (Basis(Vector3.BACK, PI*0.5)*Basis(Vector3.UP, 0.42)).scaled(arc.scale)
    else:
        arc.basis = (Basis(Vector3.RIGHT, -0.42)*Basis(Vector3.BACK, -0.46)).scaled_local(arc.scale*Vector3(-1, 1, 1))
    hero.add_child(arc)
    var tween := arc.create_tween()
    tween.tween_method(func(at: float): mat.set_shader_parameter("sweep", at), 0.0, 1.0, TIME)
    tween.tween_callback(arc.queue_free)
    return arc

static func skin(strong: bool) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://assets/materials/slash_arc.gdshader")
    mat.set_shader_parameter("tint", Color(1.0,0.62,0.25) if strong else Color(1.0,0.93,0.76))
    mat.set_shader_parameter("sweep", 0.0)
    return mat

# A flat comma around the hero, from the sword side over the front (+Z),
# widest and farthest out where the blow lands.
static func _mesh() -> ArrayMesh:
    if _blade == null:
        var tool := SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in range(STEPS):
            for pick in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
                var along: float = (i+pick[0])/float(STEPS)
                var turn := lerpf(1.8, -0.85, along)
                var out := lerpf(0.6, 1.0, smoothstep(0.0, 0.65, along))
                var far := out if pick[1] else out*0.6
                tool.set_uv(Vector2(along, pick[1]))
                tool.add_vertex(Vector3(sin(turn), 0, cos(turn))*far)
        _blade = tool.commit()
    return _blade

static func dust(hero: Node3D) -> CPUParticles3D:
    if _puff == null:
        var fade := Gradient.new()
        fade.set_color(0, Color(1,1,1,0.55))
        fade.set_color(1, Color(1,1,1,0))
        _puff = GradientTexture2D.new()
        _puff.gradient = fade
        _puff.fill = GradientTexture2D.FILL_RADIAL
        _puff.fill_from = Vector2(0.5,0.5)
        _puff.fill_to = Vector2(0.5,0.02)
        _puff.width = 32
        _puff.height = 32
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    mat.vertex_color_use_as_albedo = true
    mat.albedo_texture = _puff
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE*0.34
    quad.material = mat
    var cloud := CPUParticles3D.new()
    cloud.name = "StepDust"
    cloud.mesh = quad
    cloud.amount = 9
    cloud.lifetime = 0.55
    cloud.local_coords = false
    cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    cloud.emission_box_extents = Vector3(0.16,0.02,0.1)
    cloud.direction = Vector3(0,1,-0.6)
    cloud.spread = 35.0
    cloud.gravity = Vector3(0,0.2,0)
    cloud.initial_velocity_min = 0.3
    cloud.initial_velocity_max = 0.8
    var grow := Curve.new()
    grow.add_point(Vector2(0,0.45))
    grow.add_point(Vector2(1,1.3))
    cloud.scale_amount_curve = grow
    var ramp := Gradient.new()
    ramp.set_color(0, Color(0.86,0.8,0.7,0.75))
    ramp.set_color(1, Color(0.86,0.8,0.7,0.0))
    cloud.color_ramp = ramp
    cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    cloud.position = Vector3(0,-0.9,-0.15)
    cloud.emitting = false
    hero.add_child(cloud)
    return cloud
