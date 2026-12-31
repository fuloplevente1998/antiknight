extends RefCounted
# Puts a defender on the road: a modelled one or a painted one, by its kind.
const Enemy = preload("res://scripts/enemy.gd")
const Painted = preload("res://scripts/painted_foe.gd")

static func add(game: Node3D, kind: String, at: Vector3) -> CharacterBody3D:
    var painted: bool = Painted.knows(kind)
    var enemy: CharacterBody3D = Painted.new() if painted else Enemy.new()
    enemy.archetype = kind
    enemy.name = "%s_%d" % [kind.capitalize(), int(at.z)]
    enemy.position = at
    var collision := CollisionShape3D.new()
    if painted:
        collision.shape = Painted.body(kind)
    else:
        var shape := CapsuleShape3D.new()
        shape.height = 1.8
        shape.radius = 0.55
        collision.shape = shape
    enemy.add_child(collision)
    game.add_child(enemy)
    return enemy
