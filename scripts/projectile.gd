extends Node3D

var direction := Vector3.FORWARD
var speed := 9.0
var damage := 10
var lifetime := 4.0
var owner_rid: RID
static var _skin: StandardMaterial3D
static var _ball: SphereMesh

func _ready() -> void:
    add_to_group("projectiles")
    var visual := MeshInstance3D.new()
    visual.mesh = ball()
    visual.material_override = skin()
    add_child(visual)

# Kept between shots: once the last user of a material is gone the engine drops
# its shader, and the next shot would stutter while it is built again.
static func skin() -> StandardMaterial3D:
    if _skin == null:
        _skin = StandardMaterial3D.new()
        _skin.albedo_color = Color("#72e6ff")
        _skin.emission_enabled = true
        _skin.emission = Color("#32a7d9")
    return _skin

static func ball() -> SphereMesh:
    if _ball == null:
        _ball = SphereMesh.new()
        _ball.radius = 0.18
        _ball.height = 0.36
    return _ball

func _physics_process(delta: float) -> void:
    if get_parent().get("side_view") == true:
        position.x = 0.0
        direction.x = 0.0
        direction = direction.normalized()
    lifetime -= delta
    if lifetime <= 0.0:
        queue_free()
        return
    var destination := global_position + direction * speed * delta
    var query := PhysicsRayQueryParameters3D.create(global_position, destination)
    query.exclude = [owner_rid]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var target: Object = hit["collider"]
        if target is Node and target.is_in_group("player"):
            target.call("take_damage", damage)
        queue_free()
        return
    global_position = destination
