# For the tests that are about the road and not about its captain: beats every
# captain of the stage through his own rules, phase by phase, so the gate lifts.
static func now(tree: SceneTree) -> void:
    for captain in tree.get_nodes_in_group("captains"):
        while not captain.dead:
            captain.state = "rest" # A roar takes no harm.
            captain.take_damage(100000)
