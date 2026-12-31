extends CharacterBody3D

signal hp_changed(value: int)
signal died
signal dashed
signal attack_performed
signal hit_landed # A blow that took health.
signal damage_taken(amount: int, blocked: bool)
signal boon_gained(kind: String)
signal keepsake_found(kind: String, slot: int) # A lily or a journal page.

@export var move_speed: float = 7.2
@export var acceleration: float = 24.0
@export var jump_velocity: float = 8.0
@export var max_hp: int = 100
@export var attack_damage: int = 30
@export var attack_range: float = 3.7
@export var attack_cooldown: float = 0.38

# The side view shows a narrow slice of the course, so the same hero runs
# slower there and jumps shorter and snappier: 2.1 m high, 4.7 m far
# (the widest gap without a ferry is 4 m).
# The 3D view of these courses shares the jump and runs a touch faster.
const SIDE_SPEED := 4.2
const COURSE_SPEED := 4.5
const AIR_JUMP := 0.9
const DASH_SPEED := 13.0
const DASH_TIME := 0.26
const DASH_WAIT := 1.1
const LEAP_CARRY := 1.2 # A leap carries further than the calm walk, for the 4 m gaps.
const SIDE_JUMP := 7.55
const SIDE_GRAVITY := 13.5
# After a hit the hero cannot be hurt for a moment, so a crowd never
# finishes him in one breath.
const GRACE := 0.75
const STRIKE_SPREAD := 0.35 # Everybody inside this frontal cone is struck.
# What the pickups give: seconds they last (hits for the shield).
const AURA := preload("res://assets/pickups/glow.webp")
const BOONS := {"heal": 40, "shield": 3, "power": 12.0, "haste": 10.0}
const POWER_FACTOR := 2.0
const HASTE_FACTOR := 1.25
const SLOW_FACTOR := 0.6 # Frost and venom, on the ground only: every gap can still be jumped.
var surface_acceleration := 1.0
var wind := 0.0 # Metres a second along the course, felt only in the air.
var grace := 0.0
var shield_hits := 0
var power_time := 0.0
var haste_time := 0.0
var slow_time := 0.0
var aura: Sprite3D
var stride: SkeletonModifier3D
var sword: Node3D
var dust: CPUParticles3D
var hp: int = 100
var block_share := 0.28 # Of a blow that gets through the raised shield.
var heal_amount: int = BOONS["heal"]
var trap_hits := 0 # Times a trap has taken health.
var blocking: bool = false
var attack_ready: bool = true
var dead: bool = false

var touch_forward: bool = false
var touch_back: bool = false
var touch_left: bool = false
var touch_right: bool = false
var touch_jump: bool = false
var touch_attack: bool = false
var touch_block: bool = false
var touch_dash: bool = false
# Learnt from the captains (progress.gd).
var can_double := Progress.has("double")
var can_dash := Progress.has("dash")
var can_break := Progress.has("break")
var dash_time := 0.0
var dash_wait := 0.0
var _air_jump := false
var _air_dash := false
var _dash_way := Vector3.BACK
var _streaks: Node3D
var touch_axis := Vector2.ZERO

var visual_root: Node3D
var body_mesh: MeshInstance3D
var weapon_root: Node3D
var camera_pivot: Node3D
var camera_yaw: float = 0.0
var legs: Array[Node3D] = []
var model_animation: AnimationPlayer
var model_attack_time: float = 0.0
var jump_buffer := 0.0
var coyote_time := 0.0
const Art = preload("res://scripts/art.gd")
const Sound = preload("res://scripts/sound.gd")
const Progress = preload("res://scripts/progress.gd")
const Stride = preload("res://scripts/stride.gd")
const Slash = preload("res://scripts/slash_arc.gd")
const KNIGHT_MODEL = preload("res://assets/models/hero_knight.glb")
const KNIGHT_SWORD = preload("res://assets/models/hero_sword.glb")
const KNIGHT_SHIELD = preload("res://assets/models/hero_shield.glb")

func _ready() -> void:
    hp = max_hp
    add_to_group("player")
    camera_pivot = get_node_or_null("CameraPivot") as Node3D
    _build_character_visual()

func _physics_process(delta: float) -> void:
    if dead:
        return

    grace = maxf(0.0, grace-delta)
    power_time = maxf(0.0, power_time-delta)
    haste_time = maxf(0.0, haste_time-delta)
    slow_time = maxf(0.0, slow_time-delta)
    _show_aura()
    var on_center_line: bool = bool(camera_pivot.get("side_view"))
    var on_course: bool = on_center_line or _on_course()
    if not is_on_floor():
        velocity += (Vector3.DOWN * SIDE_GRAVITY if on_course else get_gravity()) * delta

    var wants_jump: bool = Input.is_action_just_pressed("jump") or touch_jump
    var platformer := on_course
    if platformer:
        coyote_time = 0.10 if is_on_floor() else maxf(0.0,coyote_time-delta)
        jump_buffer = 0.12 if wants_jump else maxf(0.0,jump_buffer-delta)
    if (platformer and jump_buffer>0.0 and coyote_time>0.0) or (not platformer and wants_jump and is_on_floor()):
        velocity.y = SIDE_JUMP if on_course else jump_velocity
        jump_buffer = 0.0
        coyote_time = 0.0
        _jump_squash()
    elif platformer and wants_jump and can_double and _air_jump and not is_on_floor():
        _air_jump = false
        jump_buffer = 0.0
        velocity.y = SIDE_JUMP*AIR_JUMP
        _jump_squash()
        Sound.play("jump", -3.0, 1.25)
    touch_jump = false
    if is_on_floor():
        _air_jump = true
        _air_dash = true

    var keyboard_vec := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
    var touch_vec := Vector2(
        float(int(touch_right) - int(touch_left)),
        float(int(touch_forward) - int(touch_back))
    )
    var input_vec := touch_axis if touch_axis.length_squared() > 0.01 else (touch_vec if touch_vec.length_squared() > 0.01 else keyboard_vec)
    if input_vec.length() > 1.0:
        input_vec = input_vec.normalized()
    if on_center_line:
        # Screen left/right controls only forward/back along the stage's Z axis.
        input_vec = Vector2(input_vec.x, 0.0)
        position.x = 0.0
        velocity.x = 0.0

    blocking = Input.is_action_pressed("block") or touch_block

    if input_vec.length_squared() > 0.01:
        var basis_y := Basis(Vector3.UP, camera_yaw)
        var direction := (basis_y * Vector3(-input_vec.x, 0.0, input_vec.y)).normalized()
        if camera_pivot.get("side_view"):
            direction = Vector3(0.0, 0.0, input_vec.x).normalized()
        var speed := SIDE_SPEED if on_center_line else (COURSE_SPEED if on_course else move_speed)
        speed *= input_vec.length()
        if on_course and not is_on_floor():
            speed *= LEAP_CARRY # Winged boots do not add to it: the landing spots are short.
        elif haste_time > 0.0:
            speed *= HASTE_FACTOR
        if slow_time > 0.0 and is_on_floor():
            speed *= SLOW_FACTOR
        if blocking:
            speed *= 0.48
        velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * surface_acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * surface_acceleration * delta)
        rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 14.0))
        if visual_root:
            visual_root.position.y = move_toward(visual_root.position.y, 0.0, delta * 8.0)
    else:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * surface_acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * surface_acceleration * delta)
        if visual_root:
            visual_root.position.y = move_toward(visual_root.position.y, 0.0, delta * 0.5)

    _update_block_pose(delta)
    _dash(delta, input_vec)

    if Input.is_action_just_pressed("attack") or touch_attack:
        touch_attack = false
        attack()

    if wind != 0.0 and not is_on_floor():
        move_and_collide(Vector3(0.0, 0.0, wind*delta))
    move_and_slide()
    if on_center_line:
        position.x = 0.0
        velocity.x = 0.0
    _update_model_animation(delta)
    _update_side_presentation()
    for i in range(legs.size()):
        var stride := sin(Time.get_ticks_msec() * 0.016 + i * PI) * 0.45
        var moving := Vector2(velocity.x, velocity.z).length() > 0.2 and is_on_floor()
        legs[i].rotation.x = lerpf(legs[i].rotation.x, stride if moving else 0.0, minf(1.0, delta * 14.0))

func attack() -> void:
    if not attack_ready or dead or blocking:
        return
    attack_ready = false
    attack_performed.emit()
    _attack_animation()

    var forward := global_transform.basis.z.normalized()
    var best_enemy: Node3D = null
    var best_score: float = -2.0
    var struck: Array[Node3D] = []
    for enemy_node in get_tree().get_nodes_in_group("enemies"):
        var enemy := enemy_node as Node3D
        if enemy == null or not is_instance_valid(enemy):
            continue
        var offset := enemy.global_position - global_position
        if enemy.get("perched") == true and absf(offset.y) > 2.4:
            continue # Out of reach from the lower route.
        var flat := Vector3(offset.x, 0.0, offset.z)
        if flat.length() <= attack_range and flat.length() > 0.01:
            var score := forward.dot(flat.normalized())
            if score > -0.15 and score > best_score:
                best_score = score
                best_enemy = enemy
            if score > STRIKE_SPREAD and absf(offset.y) < 2.4:
                struck.append(enemy)
    if best_enemy and not best_enemy in struck:
        struck.append(best_enemy)
    if best_enemy:
        var target_dir := best_enemy.global_position - global_position
        target_dir.y = 0.0
        if target_dir.length() > 0.01:
            rotation.y = atan2(target_dir.x, target_dir.z)
            # Step into the blow, but never past the opponent.
            if is_on_floor() and target_dir.length() > 1.8:
                velocity += target_dir.normalized()*3.5
    for enemy in struck:
        if enemy.has_method("take_damage"):
            var before: int = enemy.hp
            enemy.call("take_damage", roundi(attack_damage*(POWER_FACTOR if power_time > 0.0 else 1.0)), global_position)
            if enemy.hp < before:
                hit_landed.emit()

    await get_tree().create_timer(attack_cooldown).timeout
    attack_ready = true

func take_damage(amount: int) -> void:
    if dead or grace > 0.0:
        return
    if shield_hits > 0 and not blocking:
        shield_hits -= 1
        grace = GRACE
        damage_taken.emit(0, true)
        _damage_flash(true)
        return
    var actual := amount
    var was_blocked := blocking
    if blocking:
        actual = maxi(1, int(ceil(float(amount) * block_share)))
    hp = maxi(0, hp - actual)
    grace = GRACE
    hp_changed.emit(hp)
    damage_taken.emit(actual, was_blocked)
    _damage_flash(was_blocked)
    if hp <= 0:
        dead = true
        velocity = Vector3.ZERO
        died.emit()

# Frost or venom from a painted foe: heavy legs for a while.
func slow(time: float) -> void:
    if not dead and shield_hits == 0:
        slow_time = maxf(slow_time, time)

# The damage of a trap of the course.
func take_trap_damage(amount: int) -> void:
    var before := hp
    take_damage(amount)
    if hp < before:
        trap_hits += 1

# A pickup touched on the course.
func grant(kind: String, slot := 0) -> void:
    if dead:
        return
    if kind not in BOONS:
        keepsake_found.emit(kind, slot)
        return
    match kind:
        "heal":
            hp = mini(max_hp, hp+heal_amount)
            hp_changed.emit(hp)
        "shield":
            shield_hits = int(BOONS["shield"])
        "power":
            power_time = BOONS["power"]
        "haste":
            haste_time = BOONS["haste"]
    boon_gained.emit(kind)

# A soft ring around the hero while a helper lasts: blue ward or hot blade.
func _show_aura() -> void:
    if aura == null:
        aura = Sprite3D.new()
        aura.texture = AURA
        aura.pixel_size = 2.7/AURA.get_height()
        aura.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        aura.position.y = 0.1
        aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(aura)
    var left := 1.0 if shield_hits > 0 else maxf(slow_time, maxf(power_time, haste_time))
    aura.visible = left > 0.0
    if aura.visible:
        aura.modulate = Color("#7fc4ff") if shield_hits > 0 else Color("#9a8cff") if slow_time > 0.0 else (Color("#ffb347") if power_time > 0.0 else Color("#8dffb0"))
        # Blinks through its last two seconds.
        aura.modulate.a = 0.5 if left > 2.0 or shield_hits > 0 else 0.5*absf(sin(left*7.0))

# A short rush straight ahead, once a leap; nothing hurts him in it.
func _dash(delta: float, input: Vector2) -> void:
    dash_wait = maxf(0.0, dash_wait-delta)
    if (Input.is_action_just_pressed("dash") or touch_dash) and can_dash and dash_wait <= 0.0 and not blocking and (is_on_floor() or _air_dash):
        _air_dash = is_on_floor()
        dash_time = DASH_TIME
        dash_wait = DASH_WAIT
        grace = maxf(grace, DASH_TIME+0.1)
        _dash_way = global_transform.basis.z
        if bool(camera_pivot.get("side_view")):
            _dash_way = Vector3(0, 0, input.x if absf(input.x) > 0.1 else _dash_way.z)
        elif input.length_squared() > 0.01:
            _dash_way = Basis(Vector3.UP, camera_yaw)*Vector3(-input.x, 0.0, input.y)
        _dash_way.y = 0.0
        _dash_way = _dash_way.normalized()
        rotation.y = atan2(_dash_way.x, _dash_way.z)
        Sound.play("swing_3", -2.0, 0.75)
        dashed.emit()
    touch_dash = false
    if dash_time <= 0.0:
        if _streaks:
            _streaks.visible = false
        return
    dash_time -= delta
    velocity = _dash_way*(DASH_SPEED if dash_time > 0.0 else SIDE_SPEED)
    if _streaks == null:
        _streaks = _make_streaks()
    _streaks.visible = true

func _make_streaks() -> Node3D:
    var root := Node3D.new()
    add_child(root)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.disable_fog = true
    mat.albedo_texture = preload("res://assets/gimmicks/streak.webp")
    mat.albedo_color = Color(0.86,0.93,1.0,0.8)
    for i in range(5):
        var mesh := QuadMesh.new()
        mesh.size = Vector2([2.2,1.7,2.5,1.6,2.0][i], 0.09)
        var card := MeshInstance3D.new()
        card.mesh = mesh
        card.material_override = mat
        card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        card.position = Vector3([-0.45,0.45,-0.2,0.35,-0.5][i], -0.65+i*0.36, -1.2)
        card.rotation = Vector3(0, -PI*0.5, 0)
        root.add_child(card)
    return root

func _on_course() -> bool:
    return get_parent().has_method("on_side_course") and get_parent().on_side_course()

func set_touch_action(action: StringName, pressed: bool) -> void:
    match action:
        &"move_forward":
            touch_forward = pressed
        &"move_back":
            touch_back = pressed
        &"move_left":
            touch_left = pressed
        &"move_right":
            touch_right = pressed
        &"jump":
            if pressed:
                touch_jump = true
        &"attack":
            if pressed:
                touch_attack = true
        &"block":
            touch_block = pressed
        &"dash":
            if pressed:
                touch_dash = true
        _:
            if pressed:
                Input.action_press(action)
            else:
                Input.action_release(action)

func set_touch_axis(axis: Vector2) -> void:
    touch_axis = axis

func _build_character_visual() -> void:
    var old_mesh := get_node_or_null("Mesh") as MeshInstance3D
    if old_mesh:
        old_mesh.visible = false

    visual_root = Node3D.new()
    visual_root.name = "VillainVisual"
    add_child(visual_root)
    var model := KNIGHT_MODEL.instantiate() as Node3D
    model.name = "KnightModel"
    # Side-view reference pass: slightly larger authored model for a stronger mobile silhouette.
    # Collision, movement and attack range stay unchanged.
    model.position.y = -1.0
    # The GLB faces -Z (ASSET_CONTRACT); movement and attacks use +Z as forward.
    model.rotation.y = PI
    model.scale = Vector3.ONE
    visual_root.add_child(model)
    model_animation = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    body_mesh = model.find_child("KnightRuntime", true, false) as MeshInstance3D
    if body_mesh and body_mesh.mesh.get_surface_count() > 0:
        body_mesh.material_override = body_mesh.mesh.surface_get_material(0).duplicate()
        # The golden lilies earn him new capes: the same picture, dyed (tools/build_capes.gd).
        var cape := Progress.cape()
        if cape > 0:
            body_mesh.material_override.albedo_texture = load("res://assets/models/hero_cape_%d.png" % cape)
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton:
        _attach_model_item(skeleton, "hand.R", KNIGHT_SWORD, false)
        _attach_model_item(skeleton, "hand.L", KNIGHT_SHIELD, true)
    if model_animation:
        for clip_name in ["idle", "run"]:
            if model_animation.has_animation(clip_name):
                model_animation.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
        _play_model_animation("idle")
    stride = Stride.attach(model, model_animation, "run")
    dust = Slash.dust(self)

func _attach_model_item(skeleton: Skeleton3D, bone_name: String, item_scene: PackedScene, shield: bool) -> void:
    if skeleton.find_bone(bone_name) < 0:
        return
    var socket := BoneAttachment3D.new()
    socket.bone_name = bone_name
    skeleton.add_child(socket)
    var item := item_scene.instantiate() as Node3D
    socket.add_child(item)
    if shield:
        item.rotation.z = PI
        item.position = Vector3(0.0, 0.0, 0.09)
    else:
        # Hand bone local +Y follows the downward fingers. Flip the authored
        # blade and place its grip center, rather than its pommel, in the fist.
        item.rotation.z = PI
        item.position.y = 0.15
        sword = item

func _play_model_animation(clip_name: String) -> void:
    if model_animation and model_animation.has_animation(clip_name) and model_animation.current_animation != clip_name:
        model_animation.play(clip_name, 0.08)

func _update_model_animation(delta: float) -> void:
    if model_animation == null:
        return
    model_attack_time = maxf(0.0, model_attack_time - delta)
    var pace := Vector2(velocity.x, velocity.z).length()
    var grounded := is_on_floor()
    if stride:
        stride.drive(velocity, visual_root, grounded, get_floor_normal() if grounded else Vector3.UP, delta)
    if dust:
        dust.emitting = grounded and pace > 3.0
    if model_attack_time > 0.0:
        return
    if blocking:
        model_animation.speed_scale = 1.0
        _play_model_animation("block")
    elif not grounded:
        model_animation.speed_scale = 1.0
        _play_model_animation("jump")
    elif pace > 0.2:
        # Arms and cape keep time with the placed feet.
        var length := model_animation.get_animation("run").length
        if model_animation.current_animation != "run":
            _play_model_animation("run")
            if stride:
                model_animation.seek(stride.clip_time(length))
        model_animation.speed_scale = stride.cadence()*length if stride else 1.0
    else:
        model_animation.speed_scale = 1.0
        _play_model_animation("idle")

func _attack_animation() -> void:
    if model_animation:
        model_animation.speed_scale = 1.0
        model_animation.play("attack", 0.035)
        model_attack_time = attack_cooldown
        var upright := bool(camera_pivot.get("side_view"))
        if stride:
            stride.strike(upright, sword)
        Slash.swing(self, attack_range, upright, power_time > 0.0)
        return
    if weapon_root == null:
        return
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_QUAD)
    tween.set_ease(Tween.EASE_OUT)
    tween.tween_property(weapon_root, "rotation_degrees:x", -115.0, 0.09)
    tween.tween_property(weapon_root, "rotation_degrees:x", 22.0, 0.17)
    tween.tween_property(weapon_root, "rotation_degrees:x", 0.0, 0.10)

func _jump_squash() -> void:
    if visual_root == null:
        return
    var tween := create_tween()
    tween.tween_property(visual_root, "scale", Vector3(0.9, 1.12, 0.9), 0.08)
    tween.tween_property(visual_root, "scale", Vector3.ONE, 0.14)

func _update_block_pose(delta: float) -> void:
    if weapon_root == null:
        return
    var target := -55.0 if blocking else 0.0
    weapon_root.rotation_degrees.z = lerp(weapon_root.rotation_degrees.z, target, minf(1.0, delta * 12.0))

func _damage_flash(was_blocked: bool) -> void:
    if body_mesh == null:
        return
    var mat := body_mesh.material_override as StandardMaterial3D
    if mat == null:
        return
    if was_blocked:
        mat.albedo_color = Color(0.2, 0.55, 1.0, 1)
    else:
        mat.albedo_color = Color(1.0, 0.12, 0.1, 1)
    await get_tree().create_timer(0.11).timeout
    if is_instance_valid(mat):
        mat.albedo_color = Color.WHITE

func _update_side_presentation() -> void:
    # Turn only the artwork toward the side camera; collision and attack facing
    # stay on the authored Z axis. No nonuniform body scaling.
    if visual_root and camera_pivot:
        var active: bool = get_parent().on_side_course() and bool(camera_pivot.get("side_view"))
        visual_root.rotation.y = -0.55 * (1.0 if cos(rotation.y) >= 0.0 else -1.0) if active else 0.0
