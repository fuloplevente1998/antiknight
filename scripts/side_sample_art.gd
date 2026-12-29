extends RefCounted
# Side-view dressing of stage one, built only from the modelled kit.
# Everything here is on the side-view layer and stands behind the route
# (+X) or hangs on the terrace face (-X); nothing adds collision.
const WorldScenery = preload("res://scripts/world_scenery.gd")
const FlameShader = preload("res://assets/materials/flame.gdshader")
static var flame_material: ShaderMaterial = null
const WALL_X := 4.2
const FACE_X := -2.68

# Rear walls [model, centre z]. Between them the painted distance stays open.
const WALLS := [
    ["ashlar",-13.0], ["arcade",-9.0], ["end",-6.0], ["arcade",5.0], ["end",8.0],
    ["end",15.0], ["arcade",18.0], ["ashlar",25.0], ["end",28.0],
    ["ashlar",43.5], ["end",46.5], ["end",55.0], ["arcade",58.0],
    ["arcade",74.0], ["end",71.0], ["end",87.0], ["ashlar",90.0],
    ["arcade",105.5], ["end",108.5],
    ["end",126.0], ["arcade",129.0], ["ashlar",143.0], ["end",146.0],
    ["ashlar",166.5], ["end",169.5],
    ["end",188.0], ["arcade",191.0], ["ashlar",205.0], ["end",208.0], ["arcade",217.0], ["end",220.0]
]
# Props [model, z, x, scale, yaw]. Kept two metres away from jump edges.
const PROPS := [
    ["stage1_brazier",-12.2,1.95,1.0,0.0], ["stage1_banner_v2",-9.0,2.0,1.0,0.35], ["stage1_flowerbed",-6.2,2.1,0.8,0.0],
    ["stage1_cypress",-3.6,3.5,0.72,0.4], ["stage1_laurel",-1.6,2.1,0.9,0.0], ["stage1_cypress",0.4,3.6,0.66,2.1],
    ["stage1_crate_v2",2.9,1.8,0.9,0.25], ["stage1_banner_v2",4.9,2.0,1.0,0.35], ["stage1_brazier",6.8,2.0,1.0,0.0],
    ["stage1_cypress",11.0,3.4,0.66,1.2],
    ["stage1_laurel",15.0,2.1,0.9,0.6], ["stage1_flowerbed",17.3,2.1,0.9,0.0], ["stage1_brazier",20.0,2.0,1.0,0.0],
    ["stage1_cypress",21.6,3.6,0.7,0.7], ["stage1_banner_v2",23.4,2.0,1.0,0.35], ["stage1_crate_v2",27.2,1.9,0.95,-0.2],
    ["stage1_cypress",31.0,3.5,0.62,0.1], ["stage1_cypress",35.0,3.7,0.74,2.0], ["stage1_laurel",37.0,2.2,0.85,0.0], ["stage1_cypress",39.2,3.4,0.6,3.0],
    ["stage1_flowerbed",41.9,2.1,0.75,0.0], ["stage1_brazier",46.2,2.0,1.0,0.0],
    ["stage1_banner_v2",56.0,2.0,1.0,0.35], ["stage1_barrel",58.2,2.0,0.9,0.0], ["stage1_flowerbed",59.8,2.2,0.7,0.0],
    ["stage1_cypress",63.0,3.5,0.7,0.8], ["stage1_laurel",65.0,2.2,0.9,0.0], ["stage1_cypress",67.2,3.6,0.6,2.2],
    ["stage1_brazier",70.0,2.0,1.0,0.0], ["stage1_banner_v2",75.8,2.0,1.0,0.35],
    ["stage1_cypress",79.0,3.5,0.72,0.3], ["stage1_cypress",83.0,3.6,0.6,1.5], ["stage1_flowerbed",85.6,2.1,0.8,0.0],
    ["stage1_brazier",88.4,2.0,1.0,0.0], ["stage1_laurel",91.4,2.1,0.9,0.0],
    ["stage1_banner_v2",102.0,2.0,1.0,0.35], ["stage1_flowerbed",106.0,2.1,0.85,0.0], ["stage1_brazier",110.8,2.0,1.0,0.0],
    ["stage1_cypress",114.0,3.5,0.7,0.5], ["stage1_cypress",118.4,3.6,0.6,1.7], ["stage1_laurel",120.6,2.2,0.9,0.0], ["stage1_cypress",122.6,3.4,0.68,2.6],
    ["stage1_banner_v2",126.8,2.0,1.0,0.35], ["stage1_barrel",128.8,2.0,0.9,0.0], ["stage1_crate_v2",130.0,1.9,0.9,0.2], ["stage1_brazier",133.0,2.0,1.0,0.0],
    ["stage1_flowerbed",143.2,2.1,0.8,0.0], ["stage1_banner_v2",145.8,2.0,1.0,0.35],
    ["stage1_cypress",150.0,3.5,0.7,0.9], ["stage1_cypress",154.4,3.7,0.6,1.9], ["stage1_laurel",157.0,2.2,0.9,0.0], ["stage1_cypress",160.0,3.5,0.74,0.2],
    ["stage1_brazier",165.4,2.0,1.0,0.0], ["stage1_flowerbed",171.4,2.1,0.8,0.0],
    ["stage1_cypress",183.0,3.5,0.7,0.4], ["stage1_banner_v2",188.6,2.0,1.0,0.35], ["stage1_barrel",190.8,2.0,0.9,0.0], ["stage1_brazier",193.0,2.0,1.0,0.0],
    ["stage1_flowerbed",196.8,2.2,0.8,0.0], ["stage1_cypress",200.0,3.7,0.78,1.4], ["stage1_flowerbed",206.6,2.1,0.9,0.0], ["stage1_crate_v2",208.6,1.9,0.9,0.3],
    ["stage1_banner_v2",211.0,2.0,1.0,0.35], ["stage1_laurel",213.4,2.1,0.9,0.0], ["stage1_brazier",216.4,2.0,1.0,0.0], ["stage1_brazier",223.4,2.0,1.0,0.0]
]
# Greenery hanging over the terrace face [model, z].
const FACE := [
    ["kit_ivy",-11.6], ["kit_roses",-7.0], ["kit_ivy",0.6], ["kit_roses",5.4], ["kit_ivy",15.4], ["kit_roses",20.8], ["kit_ivy",26.4],
    ["kit_roses",43.0], ["kit_ivy",46.8], ["kit_ivy",56.4], ["kit_roses",70.8], ["kit_ivy",75.2], ["kit_roses",88.6],
    ["kit_ivy",103.6], ["kit_roses",109.4], ["kit_ivy",126.6], ["kit_roses",131.8], ["kit_ivy",144.0], ["kit_ivy",166.6], ["kit_roses",171.0],
    ["kit_ivy",189.4], ["kit_roses",194.6], ["kit_ivy",207.6], ["kit_roses",213.0], ["kit_ivy",219.0]
]

static func build(game: Node3D) -> void:
    var root := Node3D.new()
    root.name = "SideArtSample"
    game.add_child(root)
    for item in WALLS:
        _place(game, root, "stage1_wall_"+str(item[0]), item[1], WALL_X, 1.0, 0.0, -0.05)
    for item in PROPS:
        var prop := _place(game, root, item[0], item[1], item[2], item[3], item[4], 0.0)
        if item[0] == "stage1_brazier" and prop:
            _fire(prop)
    for item in FACE:
        _place(game, root, item[0], item[1], FACE_X, 1.0, 0.0, -1.35 if item[0] == "kit_ivy" else -0.74)
    game.set_meta("side_art_sample", true)

static func _place(game: Node3D, root: Node3D, id: String, z: float, x: float, size: float, yaw: float, lift: float) -> Node3D:
    var at := Vector3(x, game.side_ground_height(z)+lift, z)
    var model := WorldScenery.place(root, id, at, Vector3.ONE*size, PI*0.5+yaw)
    if model:
        WorldScenery.set_render_layer(model, 4)
        WorldScenery.restore_colors(model)
    return model

static func _fire(brazier: Node3D) -> void:
    if flame_material == null:
        flame_material = ShaderMaterial.new()
        flame_material.shader = FlameShader
    for mesh: MeshInstance3D in brazier.find_children("*", "MeshInstance3D", true, false):
        for index in range(mesh.mesh.get_surface_count()):
            if mesh.mesh.surface_get_material(index).resource_name == "Ember":
                mesh.set_surface_override_material(index, flame_material)
    var light := OmniLight3D.new()
    light.name = "WarmFireLight"
    light.position.y = 2.7
    light.light_color = Color("#ffae5c")
    light.light_energy = 0.55
    light.omni_range = 4.5
    light.light_cull_mask = 5
    light.shadow_enabled = false
    brazier.add_child(light)
