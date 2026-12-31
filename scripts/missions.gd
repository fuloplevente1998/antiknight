extends Node
# Three lasting tasks on every stage: an easy, a middling and a hard one, all of
# them possible on easy. A task counts when the goal is reached, is saved once
# (progress.gd "missions") and earns points for the smithy. The node watches one
# run; a restart throws it away, and the daily course has none.

const Progress = preload("res://scripts/progress.gd")

# [kind, amount] per stage, from the easiest.
const TABLE := {
    1: [["dry", 0], ["guards", 0], ["unhurt", 0]],
    2: [["secret", 1], ["upper", 0], ["lilies", 0]],
    3: [["arena", 0], ["row", 6], ["secret", 2]],
    4: [["trapless", 0], ["captain", 25], ["row", 10]],
    5: [["arena", 0], ["guards", 0], ["row", 10]],
    6: [["secret", 1], ["captain", 25], ["lilies", 0]],
    7: [["dry", 0], ["upper", 0], ["secret", 2]],
    8: [["trapless", 0], ["fast", 0], ["unhurt", 0]],
    9: [["arena", 0], ["guards", 0], ["row", 10]],
    10: [["secret", 1], ["captain", 50], ["unhurt", 0]],
    11: [["secret", 1], ["captain", 45], ["row", 12]],
    12: [["trapless", 0], ["upper", 0], ["guards", 0]],
    13: [["lilies", 0], ["arena", 0], ["row", 12]],
    14: [["secret", 2], ["captain", 45], ["trapless", 0]],
    15: [["guards", 0], ["captain", 50], ["unhurt", 0]],
}
const UPPER_SHARE := 0.5 # Of the platforms of the second route.

var game: Node3D
var row := 0 # The longest row of blows so far.
var hurt := false
var fell := false # Into a pit, water or lava (set by game.gd).
var lilies := {} # Slots touched on this run, the shades of earlier ones too.
var platforms := {} # Indexes of the upper platforms stood on.
var fight := 0.0 # Seconds since a captain took notice.
var caught := false # The arena's trap has struck a captain.
var won := false # Every captain is down.
var _fighting := false
var _shades: Array[Area3D] = [] # Lilies taken on earlier runs.

static func text(number: int, index: int) -> String:
    var task: Array = TABLE[number][index]
    var amount: int = task[1]
    match task[0]:
        "dry": return _say("Ne ess szakadékba vagy vízbe")
        "guards": return _say("Győzd le az összes őrt")
        "unhurt": return _say("Érj célba sebzés nélkül")
        "secret": return _say("Találj meg egy titkot") if amount == 1 else _say("Találj meg %d titkot egy futásban") % amount
        "upper": return _say("Járd be a felső út felét")
        "lilies": return _say("Érintsd meg mind a liliomot egy futásban")
        "arena": return _say("Csapd meg a kapitányt a tér csapdájával")
        "row": return _say("Érj el %d találatos ütéssort") % amount
        "captain": return (_say("Győzd le a kapitányokat %d mp alatt") if number == 10 else _say("Győzd le a kapitányt %d mp alatt")) % amount
        "trapless": return _say("Ne sebezzen meg csapda")
        "fast": return _say("Érj célba az időcélon belül")
    return ""

static func _say(key: String) -> String:
    return str(TranslationServer.translate(key))

static func add(host: Node3D) -> Node:
    var root: Node = load("res://scripts/missions.gd").new()
    root.name = "Missions"
    root.game = host
    host.add_child(root)
    host.player.hit_landed.connect(root._on_hit) # After the score has counted it.
    host.player.damage_taken.connect(root._on_damage)
    host.player.keepsake_found.connect(root._on_keepsake)
    for item: Area3D in host.get_tree().get_nodes_in_group("keepsakes"):
        if item.had and item.kind == "lily":
            root._shades.append(item)
    return root

func _on_hit() -> void:
    row = maxi(row, game.score.hits)

func _on_damage(amount: int, _blocked: bool) -> void:
    hurt = hurt or amount > 0

func _on_keepsake(kind: String, slot: int) -> void:
    if kind == "lily":
        lilies[slot] = true

# A lily of an earlier run cannot be taken again; passing through it counts.
func _watch_shades() -> void:
    var hero: CharacterBody3D = game.player
    for item: Area3D in _shades:
        if not hero.dead and item.overlaps_body(hero) and not (item.upper and hero.global_position.y < item.global_position.y-0.7):
            lilies[item.slot] = true

func _physics_process(delta: float) -> void:
    if game.ended:
        return
    _watch_shades()
    _watch_captains(delta)
    var way: Node3D = game.upper_way
    var hero: CharacterBody3D = game.player
    if way == null or not hero.is_on_floor() or not way.hero_up():
        return
    for index in range(way.parts.size()):
        var part: Array = way.parts[index]
        if _counts(part) and absf(part[2]-way.standing_top) < 0.05 and hero.global_position.z > part[0]-0.8 and hero.global_position.z < part[1]+0.8:
            platforms[index] = true

func _watch_captains(delta: float) -> void:
    var captains := get_tree().get_nodes_in_group("captains")
    var gate: Node3D = game.find_child("CaptainGate", true, false)
    if gate != null and gate.arena != null:
        for foe in gate.arena.struck:
            caught = caught or (is_instance_valid(foe) and foe.is_in_group("captains"))
    if won:
        return
    _fighting = _fighting or captains.any(func(captain) -> bool: return captain.aware or captain.hp < captain.max_hp)
    if not captains.is_empty() and captains.all(func(captain) -> bool: return captain.dead):
        won = true
    elif _fighting:
        fight += delta

static func _counts(part: Array) -> bool:
    return part[3] != "step" and part[3] != "hidden"

# How many platforms make half of the second route.
func upper_needed() -> int:
    if game.upper_way == null:
        return 0
    return ceili(game.upper_way.parts.filter(_counts).size()*UPPER_SHARE)

func _secrets_open() -> int:
    var secrets: Node = game.get_node_or_null("Secrets")
    return 0 if secrets == null else secrets.spots.filter(func(spot) -> bool: return spot["open"]).size()

# The tasks this run has met, as a bit mask; asked at the goal.
func met() -> int:
    _watch_captains(0.0)
    var mask := 0
    for index in range(3):
        var task: Array = TABLE[game.stage_number][index]
        if _met(task[0], task[1]):
            mask |= 1 << index
    return mask

func _met(kind: String, amount: int) -> bool:
    match kind:
        "dry": return not fell
        "unhurt": return not hurt
        "guards": return game.enemies_defeated >= game.enemies_total
        "secret": return _secrets_open() >= amount
        "upper": return upper_needed() > 0 and platforms.size() >= upper_needed()
        "lilies": return lilies.size() >= Progress.lily_count(game.difficulty_index)
        "arena": return caught
        "row": return row >= amount
        "captain": return won and fight <= amount
        "trapless": return game.player.trap_hits == 0
        "fast": return game.run_time <= Progress.par_time(game.stage_number, game.difficulty_index)+0.001
    return false

# A small box, ticked once the task is done.
class Tick extends Control:
    var done := false

    func _init(value := false, side := 24.0) -> void:
        done = value
        size = Vector2.ONE*side
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var box := Rect2(Vector2.ONE*2.0, size-Vector2.ONE*4.0)
        draw_rect(box, Color("#22301f") if done else Color("#191315"))
        draw_rect(box, Color("#a9e08a") if done else Color("#c9a45a"), false, 2.0)
        if done:
            var mark := PackedVector2Array([size*Vector2(0.24, 0.52), size*Vector2(0.43, 0.72), size*Vector2(0.8, 0.26)])
            draw_polyline(mark, Color("#d5f5bb"), maxf(2.5, size.x*0.13), true)
