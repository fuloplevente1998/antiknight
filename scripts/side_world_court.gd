extends RefCounted
# What frames the route in the 3D view of every world: walled beds beside the
# flagged walkway, and behind them a long wall with banners, vines and trees.
const PAVING := 4.4 # Metres of one repeat of the flagstones.
const BLOCKS := 0.55 # The painted masonry is laid this much smaller.
const WALL_X := 8.4 # Face of the long wall towards the route.
const THICK := 0.9
const BAY := 8.0 # From pier to pier.
const PIER := 0.55 # Half width of a pier.
const MERLON := Vector2(0.95, 0.62) # Width and height of one tooth.
const CLOTH := Color(0.82,0.8,0.84) # The sun on the wall would bleach the banners.
const VIEW := 60.0 # The wall goes on this far behind the finish.
# Paler pictures of the first stage: masonry, the wall of a bed and a slab.
const PALE := {"wall":"rampart", "caps":"bed", "slab":"ledge"}
# bed: height of the walled beds over the walkway; flags, gain: colour of the
# flagstones; tall: height of the long wall; teeth: whether it has battlements;
# banner and vine: what hangs on it; drape: what hangs over the beds; trees:
# [picture, height, width per height] in front of it, their share and tint.
const LOOKS := {
    1: {"bed":0.86, "flags":Color(1.0,0.93,0.8), "gain":0.8, "tall":4.3, "teeth":true, "banner":["banner",2.9,0.54], "vine":["ivy_b",2.1,2.19], "drape":["ivy_b",0.86,2.19],
        "trees":[["cypress_a",5.6,0.31],["cypress_b",5.0,0.4]], "share":0.86, "tint":Color(0.8,0.92,0.95)},
    2: {"bed":0.8, "flags":Color(1.0,0.94,0.82), "gain":0.82, "tall":3.4, "teeth":false, "banner":["fuggo_rozsa_1",2.5,1.33], "vine":["fuggo_rozsa_2",1.9,2.08], "drape":["fuggo_rozsa_2",0.8,2.08],
        "trees":[["ciprus",5.4,0.265]], "share":0.8, "tint":Color(0.9,0.96,0.96)},
    3: {"bed":0.8, "flags":Color(1.0,0.97,0.9), "gain":1.75, "tall":2.6, "teeth":true, "banner":["fuggo_borostyan",2.0,1.45], "vine":["fuggo_borostyan",1.7,1.45], "drape":["fuggo_borostyan",0.8,1.45],
        "trees":[["fenyo_1",5.0,0.89],["fenyo_2",4.6,0.47]], "share":0.6, "tint":Color(0.92,0.96,1.0)},
    4: {"bed":0.8, "flags":Color(0.72,0.86,1.0), "gain":0.86, "tall":4.2, "teeth":true, "banner":["kek_zaszlo",2.9,0.41], "vine":["jegcsapok",1.6,2.07], "drape":["jegcsapok",0.5,2.07],
        "trees":[["fenyo_1",4.8,0.66],["fenyo_2",4.4,0.44]], "share":0.6, "tint":Color(0.95,0.98,1.0)},
    5: {"bed":0.8, "flags":Color(0.92,1.0,1.0), "gain":1.35, "tall":4.6, "teeth":false, "banner":["rudzaszlo",2.9,0.52], "vine":["lancok",2.4,0.81], "drape":[],
        "trees":[["kohotorony",5.0,0.62]], "share":0.16, "tint":Color(0.95,0.95,0.95)},
    6: {"bed":0.8, "flags":Color(1.0,0.86,0.62), "gain":0.8, "tall":2.0, "teeth":false, "banner":["fuggo_szolo",1.5,2.25], "vine":["fuggo_szolo",1.3,2.25], "drape":["fuggo_szolo",0.8,2.25],
        "trees":[["almafa",4.4,0.85]], "share":0.5, "tint":Color(0.92,0.96,0.92)},
    7: {"bed":0.8, "flags":Color(1.0,0.97,1.0), "gain":0.72, "tall":5.2, "teeth":false, "banner":["rudzaszlo",3.0,0.47], "vine":["fuggo_pokhalo",2.1,1.77], "drape":[],
        "trees":[["oszlop",4.8,0.53]], "share":0.3, "tint":Color(0.95,0.95,0.95)},
    8: {"bed":0.8, "flags":Color(1.0,0.97,0.96), "gain":1.4, "tall":3.6, "teeth":true, "banner":["rongyos_cimer",2.7,0.37], "vine":["fuggo_lancok",1.9,2.09], "drape":["fuggo_lancok",0.8,2.09],
        "trees":[["fenyo",4.8,0.52],["szaraz_fa_1",4.6,0.6]], "share":0.5, "tint":Color(0.95,0.95,0.95)},
    9: {"bed":0.8, "flags":Color(1.0,0.93,0.68), "gain":1.3, "tall":2.8, "teeth":true, "banner":["rudzaszlo",2.4,0.46], "vine":["fuggo_moha",1.7,1.9], "drape":["fuggo_moha",0.8,1.9],
        "trees":[["fenyo_1",5.6,0.6],["fenyo_2",5.0,0.73]], "share":0.75, "tint":Color(0.95,0.95,0.95)},
    10: {"bed":0.86, "flags":Color(1.0,0.88,0.7), "gain":0.82, "tall":4.4, "teeth":true, "banner":["zaszlo_hosszu",3.1,0.49], "vine":["fuggo_viragok",2.0,1.75], "drape":["fuggo_viragok",0.86,1.75],
        "trees":[["ciprus",5.6,0.29]], "share":0.7, "tint":Color(0.88,0.95,0.96)},
    11: {"bed":0.8, "flags":Color(0.9,0.92,1.0), "gain":0.95, "tall":4.2, "teeth":false, "banner":["kotelhalo",2.4,0.61], "vine":["kotelhalo",2.0,0.61],
        "drape":[], "trees":[["vitorla",5.0,0.68]], "share":0.4, "tint":Color(0.8,0.86,0.95)},
    12: {"bed":0.9, "flags":Color(1.05,0.98,0.86), "gain":0.95, "tall":4.4, "teeth":true, "banner":["szonyegek",2.2,1.20], "vine":["szonyegek",1.8,1.20],
        "drape":[], "trees":[["palma",6.0,0.68]], "share":0.7, "tint":Color(1.0,0.95,0.85)},
    13: {"bed":0.8, "flags":Color(0.85,0.88,1.1), "gain":0.95, "tall":4.0, "teeth":false, "banner":["cseppko",2.4,0.62], "vine":["cseppko",1.8,0.62],
        "drape":[], "trees":[["kobalvany",4.6,0.69]], "share":0.35, "tint":Color(0.7,0.75,1.1)},
    14: {"bed":0.8, "flags":Color(0.85,0.95,0.8), "gain":0.95, "tall":4.0, "teeth":false, "banner":["gyokerek",2.0,2.19], "vine":["gyokerek",1.8,2.19],
        "drape":[], "trees":[["fuzfa",6.2,0.83]], "share":0.7, "tint":Color(0.72,0.82,0.7)},
    15: {"bed":0.95, "flags":Color(1.0,0.98,1.0), "gain":0.9, "tall":4.2, "teeth":true, "banner":["rozsafal",2.6,0.91], "vine":["rozsafal",2.2,0.91],
        "drape":[], "trees":[["ciprus",5.8,0.32]], "share":0.7, "tint":Color(0.95,1.0,1.0)},
}

# `scene` is the SideScene3D; its queues take the pictures.
static func build(scene: Node3D, course: Dictionary, look: Dictionary) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = course["seed"]*7+1
    var end: float = course["terrain"][-1][1]+VIEW
    var chunks := {}
    for side: float in [-1.0, 1.0]:
        var from := -36.0
        for gap: Vector2 in course["gaps"]+[Vector2(end, end)]:
            _run(scene, chunks, look, side, from, gap.x-2.6, rng)
            from = gap.y+2.6
        if not look["drape"].is_empty():
            _drape(scene, look["drape"], side, end-VIEW+30.0, rng)
    for key: int in chunks:
        var mesh: MeshInstance3D = scene._mesh(scene, chunks[key], scene.stone(), "SceneRampart%d" % key)
        mesh.visibility_range_end = 262.0

# One length of wall between two gaps, bay by bay.
static func _run(scene: Node3D, chunks: Dictionary, look: Dictionary, side: float, from: float, to: float, rng: RandomNumberGenerator) -> void:
    if to-from < 2.0:
        return
    var count := maxi(1, roundi((to-from)/BAY))
    var bay := (to-from)/count
    var tall: float = look["tall"]
    for i in range(count+1):
        var z := from+bay*i
        var key := int(floor(z/64.0))
        if not chunks.has(key):
            chunks[key] = scene._tool()
        var tool: SurfaceTool = chunks[key]
        var low := 1e6
        var high := -1e6
        for k in range(5):
            var ground: float = scene.land_at(clampf(z+bay*0.25*k, from, to))
            low = minf(low, ground)
            high = maxf(high, ground)
        _box(scene, tool, side, WALL_X-0.35, WALL_X+THICK, z-PIER, z+PIER, high+tall+1.0, low-0.6, 2)
        _box(scene, tool, side, WALL_X-0.47, WALL_X+THICK, z-PIER-0.12, z+PIER+0.12, high+tall+1.2, high+tall+0.95)
        if i == count:
            break
        var top := high+tall
        _box(scene, tool, side, WALL_X, WALL_X+THICK, z+PIER, z+bay-PIER, top, low-0.6, 1)
        _box(scene, tool, side, WALL_X-0.12, WALL_X, z+PIER, z+bay-PIER, top-0.05, top-0.28, 1)
        var teeth := maxi(1, int((bay-PIER*2.0)/(MERLON.x*2.1))) if look["teeth"] else 0
        for t in range(teeth):
            var at := z+PIER+(bay-PIER*2.0)*(t+0.5)/teeth
            _box(scene, tool, side, WALL_X-0.02, WALL_X+THICK*0.5, at-MERLON.x*0.5, at+MERLON.x*0.5, top+MERLON.y, top)
        var middle := z+bay*0.5
        var face := side*(WALL_X-0.06)
        var banner: Array = look["banner"]
        var vine: Array = look["vine"]
        if i % 2 == 0:
            _hang(scene, banner[0], Vector3(face, top-0.4, middle), Vector2(banner[2], 1.0)*banner[1], false, CLOTH)
            var part := rng.randf_range(0.6, 0.8)
            _hang(scene, vine[0], Vector3(face, top+0.06, middle+bay*0.31), Vector2(vine[2], 1.0)*vine[1]*part, rng.randf() < 0.5)
        else:
            _hang(scene, vine[0], Vector3(face, top+0.08, middle-bay*0.12), Vector2(vine[2], 1.0)*vine[1], rng.randf() < 0.5)
        for spot: float in [0.22, 0.78]:
            var at := z+bay*(spot+rng.randf_range(-0.06, 0.06))
            var tree: Array = look["trees"][rng.randi() % look["trees"].size()]
            if rng.randf() < look["share"] and not scene._over_gap(at):
                var height: float = tree[1]*rng.randf_range(0.82, 1.16)
                var place := Vector3(side*(WALL_X-rng.randf_range(1.1, 1.7)), scene.land_at(at)-0.05, at)
                scene._stand(tree[0], place, Vector2(height*tree[2], height), rng.randf() < 0.5, look["tint"])
                scene._shade(place, 2.0, 1.6)

# Vines hang over the little walls beside the walkway.
static func _drape(scene: Node3D, vine: Array, side: float, end: float, rng: RandomNumberGenerator) -> void:
    var z := -9.0+rng.randf_range(0.0, 3.0)
    while z < end:
        var tall: float = vine[1]*rng.randf_range(0.75, 1.0)
        var wide: float = tall*vine[2]*rng.randf_range(1.0, 1.25)
        var ground: float = scene.land_at(z)
        # Only where the bed runs level: over a step it would hang in the air.
        if absf(scene.land_at(z-wide*0.5)-ground) < 0.12 and absf(scene.land_at(z+wide*0.5)-ground) < 0.12 and not scene._over_gap(z-wide*0.5) and not scene._over_gap(z+wide*0.5):
            _hang(scene, vine[0], Vector3(side*(scene.PATH-0.04), ground+0.07, z), Vector2(wide, tall), rng.randf() < 0.5)
        z += wide*0.5+rng.randf_range(1.6, 4.6)

# A picture flat against a wall along the route; `at` is the middle of its upper edge.
static func _hang(scene: Node3D, id: String, at: Vector3, size: Vector2, flip: bool, tint := Color.WHITE) -> void:
    var key := [id, int(floor(at.z/scene.CHUNK))]
    if not scene._bins.has(key):
        scene._bins[key] = scene._tool()
    var tool: SurfaceTool = scene._bins[key]
    var half := size.x*0.5*(-1.0 if flip else 1.0)
    for pick in [[-1,0],[1,0],[1,1],[-1,0],[1,1],[-1,1]]:
        tool.set_color(tint)
        tool.set_uv(Vector2(0.004 if pick[0] < 0 else 0.996, 0.996*pick[1]+0.002))
        tool.set_uv2(Vector2.ZERO)
        tool.add_vertex(at+Vector3(0, -size.y*pick[1], half*pick[0]))

# A block of the wall: the face towards the route, the end that looks back to
# the start, and the top. Nobody sees its other sides; `hidden` names one more:
# 1 the end (a pier stands before it), 2 the top (a cap stone lies on it).
static func _box(scene: Node3D, tool: SurfaceTool, side: float, x0: float, x1: float, z0: float, z1: float, top: float, bottom: float, hidden := 0) -> void:
    var a := x0*side
    var b := x1*side
    for face: Array in [
        [Vector3(-side,0,0), 0.86, [[a,top,z0],[a,top,z1],[a,bottom,z1],[a,bottom,z0]]],
        [Vector3.FORWARD, 0.72, [[a,top,z0],[b,top,z0],[b,bottom,z0],[a,bottom,z0]]],
        [Vector3.UP, 1.0, [[a,top,z0],[a,top,z1],[b,top,z1],[b,top,z0]]]]:
        if (hidden == 1 and face[0].z != 0.0) or (hidden == 2 and face[0].y != 0.0):
            continue
        var corners := []
        for p: Array in face[2]:
            var uv := Vector2(p[2]/scene._along, -p[1]/scene._down)
            if absf(face[0].x) < 0.5:
                uv = Vector2(p[0]/scene._along, -p[1]/scene._down) if absf(face[0].y) < 0.5 else Vector2(p[2]/scene._along, p[0]/scene._down)
            corners.append([Vector3(p[0], p[1], p[2]), uv, face[1]*(0.8 if p[1] == bottom and top-bottom > 2.0 else 1.0), clampf((top-p[1])/8.0, 0.0, 1.0)])
        scene._quad(tool, corners, face[0])
