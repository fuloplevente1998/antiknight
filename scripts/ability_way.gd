extends "res://scripts/secrets.gd"
# What only a learned ability reaches: a shelf over the upper way (double
# jump), a second one across a long drop (dash) and a barred hollow (break).
# None of it is counted among the secrets, so no star waits on an ability.

const HIGH := 2.6 # Over the platform below; one jump carries 2.1.
const HIGHER := 1.4 # The far shelf over the near one: past a double jump from below.
const SHELF := 2.8
const DROP := 11.6 # Two jumps carry 11.2 at that rise at the very best (3D), a dash 3.4 more.
const KEEP := 16.0 # The end of the stage is the captain's.

var shelves := [] # [z0, z1, top, ability]
var _told := []

static func lay(host: Node3D, course: Dictionary, height_at: Callable, end: float) -> Node3D:
    var root: Node3D = new()
    root.name = "AbilityWay"
    root.game = host
    Art.use(host.stage_number)
    host.add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([course.get("seed", 0), end, "abilities"])
    var z: float = root._spot(course, end*rng.randf_range(0.38, 0.48))
    if z < end-KEEP:
        root._bars(z, height_at)
    root._shelves(end)
    host.player.attack_performed.connect(root._on_attack)
    return root

func _crowded(course: Dictionary, z: float) -> bool:
    var others: Node3D = game.get_node_or_null("Secrets")
    return super(course, z) or (others != null and others.spots.any(func(spot): return absf(spot["z"]-z) < APART))

func _shelves(end: float) -> void:
    var way: Node3D = game.upper_way
    var near := []
    var far := []
    for part: Array in way.parts:
        if part[3] != "walk" or part[1]-part[0] < SHELF+0.6 or part[1] > end-KEEP:
            continue
        var top: float = part[2]+HIGH
        # Nothing else up there may lead onto it, nor lie in its way.
        if way.parts.any(func(other): return other != part and other[2] > part[2]+0.6 and other[1] > part[0]-5.0 and other[0] < part[1]+5.0):
            continue
        near.append(part)
        var z: float = part[1]+DROP
        if z+SHELF < end-KEEP and not way.parts.any(func(other): return other[2] > part[2]+0.3 and other[1] > z-7.0 and other[0] < z+SHELF+7.0):
            far.append(part)
    if near.is_empty():
        return
    var from: Array = far[far.size()/2] if not far.is_empty() else near[near.size()/2]
    shelves.append([from[1]-SHELF, from[1], from[2]+HIGH, "double"])
    if not far.is_empty():
        shelves.append([from[1]+DROP, from[1]+DROP+SHELF, from[2]+HIGH+HIGHER, "dash"])
    game.get_node("SideScene3D")._terrace(shelves, way.parts)
    way.parts = way.parts.duplicate()
    for shelf: Array in shelves:
        way.add_part([shelf[0], shelf[1], shelf[2], "hidden"])
        way.draw_part(self, shelf[0], shelf[1], shelf[2], "walk")
        var item: Area3D = Pickup.new()
        item.kind = "power" if shelf[3] == "double" else "heal"
        item.name = "%sPrize" % shelf[3].capitalize()
        item.secret = true
        item.upper = true
        item.position = Vector3(0, shelf[2]+Pickup.FLOAT, (shelf[0]+shelf[1])*0.5)
        way.add_item(item)

# Seen from the side a barred hollow in the wall, from behind a barred cell.
func _bars(z: float, height_at: Callable) -> void:
    var spot := {"kind":"break", "slot":1, "z":z, "y":float(height_at.call(z)), "open":false}
    spots.append(spot)
    var root := Node3D.new()
    root.name = "Bars"
    root.position = Vector3(0, spot["y"], z)
    add_child(root)
    spot["root"] = root
    _panel(root, Vector3(2.42,-0.05,0), WALL, Color(0.74,0.74,0.76))
    _panel(root, Vector3(2.38,-0.05,0), WALL*Vector2(0.72,0.8), Color(0.12,0.085,0.06), false)
    var land: float = game.get_node("SideScene3D").land_at(z)-spot["y"]
    spot["shut"] = [Art.side(root, "grate", Vector3(2.3,-0.05,0), 2.25), Art.scene(root, "grate", Vector3(CELL-0.9,land-0.05,0), 2.2)]
    var rubble := Node3D.new()
    root.add_child(rubble)
    Art.side(rubble, "rubble", Vector3(2.0,-0.1,0), 0.75)
    Art.scene(rubble, "rubble", Vector3(CELL-0.9,land-0.08,0), 0.75)
    rubble.visible = false
    spot["rubble"] = rubble
    var item: Area3D = Pickup.new()
    item.kind = "shield"
    item.name = "BreakPrize"
    item.secret = true
    item.position = Vector3(CELL-0.9, spot["y"]+land+Pickup.FLOAT, z+0.5)
    game.add_child(item)
    item.set_deferred("monitoring", false)
    for card: Sprite3D in [item._icon, item._halo]:
        card.layers = Art.SCENE
    spot["prize"] = item

func _on_attack() -> void:
    if game.ended:
        return
    var at: Vector3 = game.player.global_position
    for spot: Dictionary in spots:
        if spot["open"] or absf(at.z-spot["z"]) > REACH or absf(at.y-spot["y"]) > 2.6 or (not game.side_view and at.x < 0.4):
            continue
        if game.player.can_break:
            open(spot)
        else:
            _tell("break")

func open(spot: Dictionary) -> void:
    spot["open"] = true
    for card: Node3D in spot["shut"]:
        card.visible = false
    spot["rubble"].visible = true
    Sound.play("hit_3", -1.0, 0.6)
    if game.side_view:
        # Seen from the side it comes out of the wall right there.
        spot["prize"].position = Vector3(2.2, spot["y"]+Pickup.FLOAT, spot["z"])
    _bring(spot["prize"], Vector3(0, spot["y"]+Pickup.FLOAT, spot["z"]+1.8), 0.25)

func _tell(ability: String) -> void:
    if ability in _told:
        return
    _told.append(ability)
    game._pulse_status(tr({"double":"IDE DUPLA UGRÁS KELL", "dash":"IDE VÁGTA KELL", "leap":"DUPLA UGRÁS, MAJD VÁGTA!", "break":"IDE PAJZSTÖRÉS KELL"}[ability]), 1.6)

func _physics_process(_delta: float) -> void:
    if game.ended or shelves.is_empty() or not game.upper_way.hero_up():
        return
    var hero: CharacterBody3D = game.player
    var near: Array = shelves[0]
    if not hero.can_double and hero.global_position.z > near[0]-1.0 and hero.global_position.z < near[1]+0.5:
        _tell("double")
    elif shelves.size() > 1 and hero.global_position.y > near[2] and hero.global_position.z > near[0] and hero.global_position.z < near[1]:
        # The far shelf stands at the edge of the picture.
        _tell("leap" if hero.can_dash else "dash")
