extends SceneTree
# Bakes the cape colours the lilies pay for, from the hero's own colour map:
#   godot --headless --path <copy> --script res://tools/build_capes.gd
# 1: black, 2: black with a gold hem. The first cape is the map as it is.

const MAP := "res://assets/models/hero_knight_hero_color.png"
const OUT := "res://assets/models/hero_cape_%d.png"
const CAPE := AABB(Vector3(-0.6, 0.3, 0.12), Vector3(1.2, 1.3, 0.45)) # Model space, rest pose.
const HEM := 0.075
const BIN := 0.05

func _init() -> void:
    var model: Node = load("res://assets/models/hero_knight.glb").instantiate()
    var mesh: Mesh = model.find_child("KnightRuntime", true, false).mesh
    var arrays := mesh.surface_get_arrays(0)
    var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var source := Image.load_from_file(MAP)
    source.convert(Image.FORMAT_RGB8)
    var side := source.get_width()
    var cape := []
    var low := {} # The lowest point of the cape in each upright strip...
    var wide := {} # ...and how far it reaches at each height.
    for face in range(0, faces.size(), 3):
        var middle := (uvs[faces[face]]+uvs[faces[face+1]]+uvs[faces[face+2]])/3.0
        if not _red(source.get_pixelv(Vector2i((middle*side).clamp(Vector2.ZERO, Vector2.ONE*(side-1))))):
            continue
        if not [0, 1, 2].all(func(corner): return CAPE.has_point(spots[faces[face+corner]])):
            continue
        cape.append(face)
    cape = _largest(cape, faces, spots)
    for face: int in cape:
        for corner in range(3):
            var spot := spots[faces[face+corner]]
            var strip := roundi(spot.x/BIN)
            var row := roundi(spot.y/BIN)
            low[strip] = minf(low.get(strip, 9.0), spot.y)
            wide[row] = maxf(wide.get(row, 0.0), absf(spot.x))
    var hem := {}
    for face: int in cape:
        var a := uvs[faces[face]]*side
        var b := uvs[faces[face+1]]*side
        var c := uvs[faces[face+2]]*side
        var box := Rect2(a, Vector2.ZERO).expand(b).expand(c).grow(1.5)
        for y in range(maxi(0, int(box.position.y)), mini(side, ceili(box.end.y))):
            for x in range(maxi(0, int(box.position.x)), mini(side, ceili(box.end.x))):
                var at := Geometry2D.get_closest_point_to_segment(Vector2(x+0.5, y+0.5), a, b)
                var pixel := Vector2(x+0.5, y+0.5)
                if not Geometry2D.point_is_inside_triangle(pixel, a, b, c):
                    for other: Vector2 in [Geometry2D.get_closest_point_to_segment(pixel, b, c), Geometry2D.get_closest_point_to_segment(pixel, c, a)]:
                        at = other if pixel.distance_to(other) < pixel.distance_to(at) else at
                    if pixel.distance_to(at) > 1.5:
                        continue
                    pixel = at
                var area := (b-a).cross(c-a)
                if absf(area) < 0.0001:
                    continue
                var v := (pixel-a).cross(c-a)/area
                var w := (b-a).cross(pixel-a)/area
                var spot := spots[faces[face]]*(1.0-v-w)+spots[faces[face+1]]*v+spots[faces[face+2]]*w
                if spot.y < _between(low, spot.x)+HEM or absf(spot.x) > _between(wide, spot.y)-HEM*0.7:
                    hem[Vector2i(x, y)] = true
    print("cape faces %d, hem texels %d" % [cape.size(), hem.size()])
    for style in [1, 2]:
        var map: Image = source.duplicate()
        for y in range(side):
            for x in range(side):
                var tint := source.get_pixel(x, y)
                if style == 2 and hem.has(Vector2i(x, y)):
                    var shine := clampf(tint.r*1.35, 0.35, 1.05)
                    map.set_pixel(x, y, Color(0.86*shine, 0.62*shine, 0.2*shine))
                elif _red(tint):
                    var light := tint.r*0.22
                    map.set_pixel(x, y, Color(light*0.95, light*0.9, light*1.12))
        map.save_png(OUT % style)
    model.free()
    quit()

# The value between two neighbouring strips, so the hem runs without steps.
static func _between(strips: Dictionary, at: float) -> float:
    var step := floori(at/BIN)
    var near: float = strips.get(step, strips.get(step+1, 0.0))
    return lerpf(near, strips.get(step+1, near), at/BIN-step)

# The faces hanging together in the biggest piece: the cloth, not the ribbons.
static func _largest(cape: Array, faces: PackedInt32Array, spots: PackedVector3Array) -> Array:
    var owner := {}
    var pieces := []
    for face: int in cape:
        var touched := {}
        var corners := [0, 1, 2].map(func(corner): return spots[faces[face+corner]].snappedf(0.0005))
        for spot in corners:
            if owner.has(spot):
                touched[owner[spot]] = true
        var piece: int = pieces.size() if touched.is_empty() else touched.keys()[0]
        if touched.is_empty():
            pieces.append([[], []])
        for other: int in touched:
            if other != piece:
                for spot in pieces[other][1]:
                    owner[spot] = piece
                pieces[piece][0].append_array(pieces[other][0])
                pieces[piece][1].append_array(pieces[other][1])
                pieces[other] = [[], []]
        pieces[piece][0].append(face)
        for spot in corners:
            owner[spot] = piece
            pieces[piece][1].append(spot)
    pieces.sort_custom(func(a, b): return a[0].size() > b[0].size())
    return pieces[0][0]

static func _red(tint: Color) -> bool:
    return tint.r > 0.12 and tint.g < tint.r*0.5 and tint.b < tint.r*0.6
