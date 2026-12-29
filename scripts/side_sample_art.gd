extends RefCounted
# Side-view dressing of stage one: flat painted cut-outs from the backdrop.
# Everything stands behind the route (+X) or hangs on the walkway face (-X);
# nothing adds collision.
const Paint = preload("res://scripts/side_paint.gd")
# [picture, z, height in metres, flipped]. Kept two metres from jump edges.
const PROPS := [
    ["pot",-12.2,1.45,false], ["cypress_a",-9.0,3.7,false], ["cypress_b",-6.6,2.7,false], ["crate",-0.6,0.72,false], ["pot",1.4,1.45,true],
    ["cypress_b",5.0,2.9,true], ["cypress_a",11.0,3.4,true], ["pot",15.4,1.4,false], ["cypress_a",20.6,3.9,false], ["cypress_b",22.6,2.7,false],
    ["crate",27.4,0.72,true], ["cypress_a",33.0,3.6,false], ["cypress_b",37.0,2.8,true], ["pot",42.2,1.45,false], ["crate",46.4,0.72,false],
    ["pot",56.0,1.45,true], ["cypress_a",58.6,3.9,true], ["cypress_b",64.0,2.8,false], ["cypress_a",67.0,3.5,false],
    ["pot",70.8,1.45,false], ["crate",75.4,0.72,true], ["cypress_a",80.0,3.8,false], ["cypress_b",82.4,2.7,true], ["pot",87.4,1.45,false], ["crate",90.6,0.72,false],
    ["pot",102.2,1.45,true], ["cypress_b",105.4,2.8,false], ["crate",110.0,0.72,false], ["cypress_a",115.0,3.8,true], ["cypress_b",120.0,2.8,false],
    ["pot",126.2,1.45,false], ["crate",129.0,0.72,false], ["crate",130.4,0.72,true], ["cypress_a",134.4,3.7,false],
    ["pot",142.6,1.45,true], ["cypress_a",146.0,3.7,true], ["cypress_b",151.0,2.8,false], ["cypress_a",157.0,3.9,false], ["cypress_b",161.0,2.7,true],
    ["pot",166.0,1.45,false], ["crate",171.4,0.72,false], ["cypress_a",183.4,3.8,false], ["pot",188.0,1.45,true], ["crate",190.4,0.72,true],
    ["cypress_b",193.0,2.8,false], ["pot",206.8,1.45,false], ["cypress_a",209.4,3.8,true], ["crate",212.4,0.72,false], ["cypress_b",217.6,2.8,true], ["pot",223.6,1.45,false]
]
# Greenery hanging over the walkway edge [picture, z, flipped].
const FACE := [
    ["ivy_c",-11.0,false], ["ivy_b",-5.4,false], ["ivy_a",3.0,false], ["ivy_b",14.6,true], ["ivy_c",20.0,false], ["ivy_a",27.2,true],
    ["ivy_a",43.4,false], ["ivy_b",55.0,false], ["ivy_a",59.0,true], ["ivy_c",73.6,true], ["ivy_b",87.0,false], ["ivy_a",91.6,false],
    ["ivy_b",101.8,true], ["ivy_c",107.0,false], ["ivy_a",126.0,false], ["ivy_b",131.0,true], ["ivy_a",144.2,true], ["ivy_c",168.6,false],
    ["ivy_b",187.4,false], ["ivy_a",192.6,true], ["ivy_c",209.4,true], ["ivy_b",215.2,false], ["ivy_a",221.4,false]
]

static func build(game: Node3D) -> void:
    var root := Node3D.new()
    root.name = "SideArtSample"
    game.add_child(root)
    for item in PROPS:
        # Rooted slightly behind the cap stones, so no cut edge shows.
        var x := 1.9 if item[0] in ["pot","crate"] else 3.4
        Paint.card(root, item[0], Vector3(x, game.side_ground_height(item[1])-0.04, item[1]), item[2], item[3])
    for item in FACE:
        # Same scale as the painted stones: 164 image pixels per metre.
        var height: float = Paint.material(item[0]).albedo_texture.get_height()/164.0
        Paint.card(root, item[0], Vector3(Paint.FACE_X-0.06, game.side_ground_height(item[1])+0.1-height, item[1]), height, item[2])
    game.set_meta("side_art_sample", true)
