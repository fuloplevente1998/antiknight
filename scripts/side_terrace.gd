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
    Paint.run(root, first[0]-APRON, first[0], first[2], first[2], false, false)
    Paint.run(root, last[1], last[1]+APRON, last[3], last[3], false, false)
    for i in range(terrain.size()):
        var part: Array = terrain[i]
        Paint.run(root, part[0], part[1], part[2], part[3], i > 0 and terrain[i-1][1] < part[0], i+1 < terrain.size() and terrain[i+1][0] > part[1])
        if i > 0 and terrain[i-1][1] < part[0]:
            Paint.pit(root, terrain[i-1][1], part[0], minf(terrain[i-1][3], part[2]))
