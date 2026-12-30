extends AnimatableBody3D

@export var travel: float = 3.0
@export var period: float = 3.2
var along := false # Swings along the course instead of across it.
var phase := 0.0
var origin: Vector3
var elapsed := 0.0

func _ready() -> void:
    add_to_group("moving_platforms")
    origin = position
    sync_to_physics = true

func _physics_process(delta: float) -> void:
    elapsed += delta
    var swing := sin(elapsed * TAU / period + phase) * travel
    var target := origin + (Vector3(0, 0, swing) if along else Vector3(swing, 0, 0))
    if get_parent().get("side_view") == true:
        target.x = 0.0
    # Assign once: a body synced to physics reads back its old place until the
    # next step, so a second write would cancel the first.
    position = target
