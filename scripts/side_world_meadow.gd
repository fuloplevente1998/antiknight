extends RefCounted
# The living grass of the painted 3D view: a single mesh that wraps around the
# camera (painted_meadow.gdshader), dense near the hero and thinner far off.
const SHADER := preload("res://assets/materials/painted_meadow.gdshader")
const STEP := 0.5 # Metres between two heights of the land.
# Tufts, metres until they repeat, width of one, nearest and furthest from the middle.
const BANDS := [[620, 15.0, Vector2(0.4,0.8), Vector2(2.95,6.2)], [760, 44.0, Vector2(0.7,1.3), Vector2(3.1,8.1)]]
# How thick each ground grows and how tall.
const GROWTH := {"grass": [1.0, 1.0], "earth": [0.5, 0.8], "snow": [0.35, 0.8]}

# `most`: triangles that the scene still has to spare.
static func build(scene: Node3D, land: Array, tufts: Array, most: int) -> MeshInstance3D:
    var rng := RandomNumberGenerator.new()
    rng.seed = 4711
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var grown: Array = GROWTH[land[0]]
    var wanted := 0.0
    for band: Array in BANDS:
        wanted += band[0]*grown[0]*2.0
    var share := clampf(most/wanted, 0.25, 1.0)
    for band: Array in BANDS:
        for i in range(int(band[0]*grown[0]*share)):
            var wide: float = rng.randf_range(band[2].x, band[2].y)
            var tall: float = wide*rng.randf_range(0.55, 0.9)*grown[1]
            var x: float = rng.randf_range(band[3].x+wide*0.3, band[3].y)*(1.0 if i % 2 else -1.0)
            var root := Vector3(x, band[1], rng.randf()*band[1])
            var kind := rng.randi_range(0, 1)*2+(1 if rng.randf() < 0.12 else 0)
            var tint: float = tufts[1]*rng.randf_range(0.8, 1.12)
            var chance := rng.randf()
            var turned := rng.randf() < 0.5
            for pick in [[-1,0],[1,0],[1,1],[-1,0],[1,1],[-1,1]]:
                tool.set_color(Color(tint*0.5, tint*0.5, tint*0.5, chance))
                tool.set_uv(Vector2((kind+(0.01 if (pick[0] < 0) != turned else 0.99))*0.25, 0.995-0.99*pick[1]))
                tool.set_uv2(Vector2(pick[0]*wide*0.5, pick[1]*tall))
                tool.add_vertex(root)
    var mesh: MeshInstance3D = scene._mesh(scene, tool, _skin(scene, land, tufts), "SceneMeadow")
    mesh.custom_aabb = AABB(Vector3(-20,-60,-100), Vector3(40,160,scene._course["terrain"][-1][1]+400.0))
    return mesh

static func _skin(scene: Node3D, land: Array, tufts: Array) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = SHADER
    var common := "res://assets/backgrounds/side_common/"
    mat.set_shader_parameter("paint", load(common+tufts[0]+".webp"))
    mat.set_shader_parameter("cover", load(common+"ground_cover.webp"))
    var from := -40.0
    var count := int((scene._course["terrain"][-1][1]+160.0-from)/STEP)
    var lay := Image.create(count, 1, false, Image.FORMAT_RGH)
    for i in range(count):
        var z := from+(i+0.5)*STEP
        lay.set_pixel(i, 0, Color(scene.land_at(z), 0.0 if scene._over_gap(z) else 1.0, 0.0))
    mat.set_shader_parameter("lay", ImageTexture.create_from_image(lay))
    mat.set_shader_parameter("from", from)
    mat.set_shader_parameter("metres", count*STEP)
    mat.set_shader_parameter("wash", land[1])
    mat.set_shader_parameter("dry", land[6])
    mat.set_shader_parameter("gain", land[2]*2.0) # The tints are stored at half their strength.
    mat.set_shader_parameter("bare", land[5])
    mat.set_shader_parameter("soil_size", scene.SOIL_SIZE)
    mat.set_shader_parameter("edge", scene.PATH)
    scene.Daylight.apply(mat, scene.Paint.stage, scene._air)
    return mat
