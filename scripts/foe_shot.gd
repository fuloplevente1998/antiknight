extends Node3D
# What the painted foes send off: a stone or a trap in an arc, a dart straight
# ahead, and a wave that runs along the ground and can be jumped.
const Card = preload("res://scripts/foe_card.gd")
const FoeArt = preload("res://scripts/foe_art.gd")
const GRAVITY := 12.0
const WAVE_SPEED := 6.5
const TRAP_ARMS := 0.55 # Seconds on the ground before the jaws can close,
const TRAP_LIES := 6.0 # and until they rust away.
# picture, width in metres
const LOOKS := {"stone":["stone",0.62], "trap":["trap_open",1.0], "dart":["shard",0.8], "wave":["dust",1.7]}

var kind := "stone"
var damage := 10
var slow := 0.0
var velocity := Vector3.ZERO
var reach := 6.0 # How far a wave runs.
var owner_rid: RID
var player: CharacterBody3D
var landed := 0.0
var shut := false
var _life := 0.0
var _card: MeshInstance3D
var _scale := 1.0
var _index := 0

# Sent from `foe`; `target`: the place an arc comes down on.
static func send(foe: CharacterBody3D, what: String, from: Vector3, target: Vector3) -> Node3D:
    var shot := new()
    shot.kind = what
    shot.damage = foe.damage
    shot.owner_rid = foe.get_rid()
    shot.player = foe.player
    foe.get_parent().add_child(shot)
    shot.global_position = from
    var way := target-from
    match what:
        "dart":
            shot.velocity = way.normalized()*9.5
        "wave":
            shot.velocity = Vector3(way.x, 0, way.z).normalized()*WAVE_SPEED
        _:
            var time := clampf(Vector2(way.x, way.z).length()/7.0, 0.55, 1.25)
            shot.velocity = Vector3(way.x/time, way.y/time+GRAVITY*time*0.5, way.z/time)
    return shot

func _ready() -> void:
    add_to_group("projectiles")
    _index = FoeArt.SHOTS.find(LOOKS[kind][0])
    _scale = LOOKS[kind][1]/FoeArt.ART["shots"]["poses"][_index][2]
    _card = Card.make("shots")
    add_child(_card)
    Card.show_pose(_card, "shots", _index)

func _physics_process(delta: float) -> void:
    _life += delta
    if _life > 9.0 or not is_instance_valid(player):
        queue_free()
        return
    if get_parent().get("side_view") == true:
        global_position.x = 0.0
        velocity.x = 0.0
    if kind == "wave":
        _roll(delta)
    elif landed > 0.0 or shut:
        _lie(delta)
    else:
        _fly(delta)

func _ray(from: Vector3, to: Vector3) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [owner_rid]
    return get_world_3d().direct_space_state.intersect_ray(query)

func _fly(delta: float) -> void:
    if kind != "dart":
        velocity.y -= GRAVITY*delta
    var next := global_position+velocity*delta
    var hit := _ray(global_position, next)
    if hit.is_empty():
        global_position = next
        return
    if hit["collider"] == player:
        _strike()
        queue_free()
    elif kind == "trap" and hit["normal"].y > 0.6 and not hit["collider"] is CharacterBody3D:
        global_position = hit["position"]
        landed = 0.001
    else:
        if kind == "stone":
            Card.burst(get_parent(), "dust", hit["position"], 1.3)
        queue_free()

func _lie(delta: float) -> void:
    landed += delta
    if shut:
        if landed > 0.7:
            queue_free()
        return
    var off := player.global_position-global_position
    if landed > TRAP_ARMS and absf(off.z) < 0.6 and absf(off.x) < 0.7 and off.y > 0.0 and off.y < 1.35:
        shut = true
        landed = 0.0
        _index = FoeArt.SHOTS.find("trap")
        Card.show_pose(_card, "shots", _index)
        _strike()
    elif landed > TRAP_LIES:
        queue_free()

func _roll(delta: float) -> void:
    var next := global_position+velocity*delta
    reach -= velocity.length()*delta
    var ground := _ray(next+Vector3.UP*0.9, next-Vector3.UP*0.9)
    if reach <= 0.0 or ground.is_empty():
        queue_free()
        return
    if ground["collider"] != player:
        next.y = ground["position"].y
    global_position = next
    var off := player.global_position-next
    if absf(off.z) < 0.6 and absf(off.x) < 1.1 and off.y < 1.5 and off.y > -0.4:
        _strike()
        queue_free()

func _strike() -> void:
    player.take_damage(damage)
    if slow > 0.0 and not player.blocking:
        player.slow(slow)

func _process(_delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return
    var stand := Card.upright(camera)
    var right := velocity.dot(stand.x) > 0.0
    var size := _scale
    if kind == "wave":
        size *= clampf(reach*0.5, 0.4, 1.0)*(1.0+sin(_life*22.0)*0.06)
    elif landed == 0.0 and not shut:
        if kind == "dart":
            stand = stand*Basis(Vector3.BACK, atan2(velocity.y, absf(velocity.dot(stand.x))+0.01)*(1.0 if right else -1.0))
        else:
            stand = stand*Basis(Vector3.BACK, _life*(-7.0 if right else 7.0))
    var hanging := 0.0 if kind == "wave" or landed > 0.0 or shut else 1.0
    Card.place(_card, "shots", _index, global_position, stand, size, right, Vector2.ONE, hanging)
    # Red-hot for a moment when the jaws are ready to close.
    _card.set_instance_shader_parameter("glow", 1.0 if kind == "trap" and landed > TRAP_ARMS and landed < TRAP_ARMS+0.3 else 0.0)
    _card.set_instance_shader_parameter("fade", clampf((TRAP_LIES-landed)*2.0, 0.0, 1.0) if kind == "trap" else 1.0)
