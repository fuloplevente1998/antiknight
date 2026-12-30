extends RefCounted
# Lays the painted face of the stage-1 walkway over the simple collision
# bodies. The 3D view has its own skin (side_world_scene3d.gd).
const Paint = preload("res://scripts/side_paint.gd")
const APRON := 16.0 # Painted walkway past both ends, out to the screen edge.

static func build(game: Node3D, terrain: Array) -> void:
    var root := Node3D.new()
    root.name = "SideTerrace"
    game.add_child(root)
    var first: Array = terrain[0]
    var last: Array = terrain[-1]
    var parts := [[first[0]-APRON, first[0], first[2], first[2]]]+terrain+[[last[1], last[1]+APRON, last[3], last[3]]]
    for i in range(parts.size()):
        Paint.run(root, parts, i)
        if i > 0 and parts[i-1][1] < parts[i][0]:
            Paint.pit(root, parts[i-1][1], parts[i][0], minf(parts[i-1][3], parts[i][2]))
