extends "res://scripts/enemy.gd"
# The captain in front of every stage's gate (captain_gate.gd). His own mind and
# his own look: a painted figure on a card. What sets the ten apart is one row
# of STYLES; what a blow of his does is one row of MOVES.
#
# He paces before the gate and does not see behind his back: the first blow on
# one who has not noticed the hero counts triple. So does it help to strike from
# above, to let him run into the traps, or to wait until he is out of breath.
signal noticed
signal phase_changed(phase: int)

const Progress = preload("res://scripts/progress.gd")
const Slash = preload("res://scripts/slash_arc.gd")
const Sound = preload("res://scripts/sound.gd")
const Figure = preload("res://scripts/figure.gd")
const SideWorldPaint = preload("res://scripts/side_world_paint.gd")
const GimmickArt = preload("res://scripts/gimmick_art.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")

# `moves`: what he knows in his first, second and third phase (each adds to the
# ones before). `keeps`: the distance he likes. `shade`: the stage's light.
const STYLES := {
    1: {"name":"KARDMESTER", "tall":2.55, "hp":450, "speed":2.5, "moves":[["cut"],["lunge"],["double"]]},
    2: {"name":"ÍJÁSZMESTER", "tall":2.6, "hp":420, "speed":2.6, "keeps":6.5, "moves":[["cut","shot"],["volley"],["volley"]]},
    3: {"name":"SASSZEM", "tall":2.45, "hp":420, "speed":3.7, "moves":[["cut","dash"],["double"],["dash"]]},
    4: {"name":"JÉGPÖRÖLY", "tall":2.8, "hp":600, "speed":2.0, "wave":"steam", "moves":[["smash"],["slam"],["charge"]]},
    5: {"name":"VASKALAPÁCS", "tall":2.85, "hp":630, "speed":2.0, "wave":"fire", "moves":[["smash"],["slam"],["charge"]]},
    6: {"name":"PAJZSMESTER", "tall":2.7, "hp":540, "speed":2.4, "shield":true, "moves":[["cut"],["lunge"],["double"]]},
    7: {"name":"ÁRNYPENGE", "tall":2.6, "hp":510, "speed":3.4, "shade":Color(0.84,0.86,0.95), "moves":[["cut","vanish"],["dash"],["double"]]},
    8: {"name":"SZÁMSZERÍJÁSZ", "tall":2.7, "hp":540, "speed":2.4, "keeps":7.0, "moves":[["cut","shot"],["volley"],["dash"]]},
    9: {"name":"SZARVASVEZÉR", "tall":2.9, "hp":690, "speed":2.2, "wave":"fire", "shade":Color(0.92,0.95,0.92), "moves":[["smash","charge"],["slam"],["slam"]]},
    10: {"name":"KORONAŐR", "tall":2.75, "hp":690, "speed":2.7, "wave":"fire", "moves":[["cut","lunge"],["slam","double"],["vanish"]]},
    11: {"name":"TENGERNAGY", "tall":2.7, "hp":720, "speed":2.6, "shield":true, "moves":[["cut","lunge"],["double"],["dash"]]},
    12: {"name":"HOMOKVEZÉR", "tall":2.65, "hp":690, "speed":3.5, "moves":[["cut","dash"],["double"],["vanish"]]},
    13: {"name":"KRISTÁLYLOVAG", "tall":2.9, "hp":780, "speed":2.1, "wave":"steam", "shade":Color(0.9,0.92,1.0), "moves":[["smash"],["slam"],["charge"]]},
    14: {"name":"LÁPI ÓRIÁS", "tall":3.1, "hp":840, "speed":1.9, "wave":"steam", "shade":Color(0.92,0.96,0.9), "moves":[["smash","charge"],["slam"],["slam"]]},
    15: {"name":"CSILLAGŐR", "tall":2.8, "hp":840, "speed":2.9, "wave":"fire", "moves":[["cut","lunge"],["shot","dash"],["volley","vanish"]]},
}
# reach: he starts it from this near; wind: the warning; hit: share of his damage;
# rest: out of breath afterwards, the hero's chance. rush: [speed, time].
const MOVES := {
    "cut": {"reach":2.7, "wind":0.6, "hit":1.0, "rest":1.0},
    "double": {"reach":2.9, "wind":0.5, "hit":0.7, "rest":1.2, "times":2},
    "lunge": {"reach":5.2, "from":2.4, "wind":0.7, "hit":1.0, "rest":1.2, "rush":[9.5,0.36]},
    "dash": {"reach":7.5, "from":2.8, "wind":0.55, "hit":0.8, "rest":1.1, "rush":[13.0,0.6]},
    "charge": {"reach":10.0, "from":4.0, "wind":0.95, "hit":1.2, "rest":1.9, "rush":[8.5,1.25]},
    "smash": {"reach":3.0, "wind":0.85, "hit":1.25, "rest":1.4},
    "slam": {"reach":8.0, "from":2.2, "wind":0.95, "hit":0.9, "rest":1.4, "wave":true},
    "shot": {"reach":13.0, "from":3.2, "wind":0.6, "hit":0.7, "rest":1.1, "shots":1},
    "volley": {"reach":13.0, "from":3.2, "wind":0.75, "hit":0.6, "rest":1.5, "shots":3},
    "vanish": {"reach":9.0, "from":3.0, "wind":0.5, "hit":0.9, "rest":1.3, "behind":true},
}
const SURPRISE := 3.0
const PLUNGE := 1.6 # Struck from above.
const WINDED := 1.25 # Struck while he is out of breath or stunned.
const SHIELDED := 0.2
const SEES := {7:8.0, 9:6.0, 13:8.0, 14:8.0} # Metres; 11 elsewhere.
const HEARS := 2.0 # Behind his back.
const WALK := 2.4 # He paces so far to both sides of his post.
const ROAR := 0.8
const WIDTHS := { # Of the pictures, front/side/back; all are 512 high.
    1:[364,220,360], 2:[340,284,340], 3:[324,264,324], 4:[380,312,408], 5:[392,388,388],
    6:[340,280,352], 7:[372,276,340], 8:[392,372,356], 9:[356,296,328], 10:[348,300,364],
    11:[332,172,280], 12:[252,172,260], 13:[256,240,272], 14:[312,192,292], 15:[260,208,260],
}

var number := 1
var second := false # The other one of the last stage.
var phases := 1
var phase := 1
var aware := false
var state := "pace" # pace, chase, wind, rush, burst, rest, stun, roar
var home := Vector3.ZERO
var style := {}
var card: MeshInstance3D
var _kit: Figure.Kit # His modelled shape for the view from behind,
var _figure: Figure # set up when the hero first comes near in it.
var _wind := 1.0 # Seconds of the present warning.
var waves := [] # [node, direction, metres left, struck]
var _clock := 0.0
var _move := {}
var _left := 0 # Blows or shots still to come of this move.
var _way := Vector3.BACK
var _touched := false
var _last := ""
var _walk := 0.0
var _pace := 0.0
var _lean := 0.0
var _glow := 0.0
var _flash := 0.0
var _heading := -1.0
var _picked := RandomNumberGenerator.new()

static func make(stage: int, at: Vector3, other := false) -> CharacterBody3D:
    var captain: CharacterBody3D = load("res://scripts/captain.gd").new()
    captain.number = 6 if other else stage
    captain.second = other
    captain.archetype = "captain"
    captain.name = "Captain2" if other else "Captain"
    captain.position = at
    var shape := CapsuleShape3D.new()
    shape.height = 1.8
    shape.radius = 0.55
    var collision := CollisionShape3D.new()
    collision.shape = shape
    captain.add_child(collision)
    return captain

func _configure_archetype() -> void:
    style = STYLES[number]
    max_hp = style["hp"]
    if second:
        max_hp = roundi(max_hp*0.7)
    damage = 22
    move_speed = style["speed"]
    attack_range = 2.7
    attack_cooldown = 1.0
    aggro_range = SEES.get(get_parent().get("stage_number"), 11.0)
    windup = 0.6

func _ready() -> void:
    super()
    add_to_group("captains")
    home = position
    rotation.y = PI
    _picked.seed = hash([number, second, int(home.z)])
    phases = clampi(int(get_parent().get("difficulty_index"))+1, 1, 3)

func _build_visual() -> void:
    var old := get_node_or_null("Mesh") as MeshInstance3D
    if old:
        old.visible = false
    visual_root = Node3D.new()
    visual_root.name = "DefenderVisual"
    visual_root.position.y = -SOLE
    add_child(visual_root)
    var mesh := QuadMesh.new()
    mesh.subdivide_width = 11
    mesh.subdivide_depth = 15
    mesh.center_offset = Vector3(0, 0.5, 0)
    card = MeshInstance3D.new()
    card.name = "Card"
    card.mesh = mesh
    card.material_override = skin(number, style.get("shade", Color.WHITE))
    visual_root.add_child(card)
    _kit = Figure.kit("captain_%02d" % number)
    if _kit:
        card.layers = 4 # The side view only.
    base_scale = Vector3.ONE
    attack_marker = Art.cylinder(self, 0.14, 0.4, Vector3(0, float(style["tall"])-0.45, 0), Art.material(Color("#ffb73d")), true)
    attack_marker.visible = false
    _pose(0.0)

static func skin(stage: int, shade: Color) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://assets/materials/captain_card.gdshader")
    for view: String in ["front", "side", "back"]:
        mat.set_shader_parameter(view, load("res://assets/captains/%02d_%s.webp" % [stage, view]))
    mat.set_shader_parameter("shade", Vector3(shade.r, shade.g, shade.b))
    return mat

func title() -> String:
    return tr(style["name"])

# --- What he does ------------------------------------------------------------

func _physics_process(delta: float) -> void:
    if dead or not is_instance_valid(player):
        return
    if not is_on_floor():
        velocity += get_gravity()*delta
    var side: bool = get_parent().get("side_view") == true
    if side:
        position.x = 0.0
        velocity.x = 0.0
    var offset := player.global_position-global_position
    var flat := Vector3(0.0 if side else offset.x, 0, offset.z)
    var distance := flat.length()
    var toward := flat/distance if distance > 0.01 else Vector3.FORWARD
    _clock -= delta
    _run_waves(delta)
    var go := Vector3.ZERO
    match state:
        "pace":
            go = _pace_about(offset, distance)
        "chase":
            go = _chase(toward, offset, distance, delta)
        "wind":
            if _clock > 0.18:
                _turn(toward, delta, 7.0)
            if _clock <= 0.0:
                _strike(toward)
        "rush":
            go = _way*float(_move["rush"][0])
            _ram(offset, distance)
            if _clock <= 0.0 or global_position.z < home.z-_leash()-2.0 or global_position.z > home.z+5.5:
                _rest(float(_move["rest"]))
        "burst":
            _turn(toward, delta, 6.0)
            if _clock <= 0.0:
                _next_blow(toward)
        _: # rest, stun, roar
            if _clock <= 0.0:
                state = "chase"
    var grip := 60.0 if state == "rush" else 22.0
    velocity.x = move_toward(velocity.x, go.x, delta*grip)
    velocity.z = move_toward(velocity.z, go.z, delta*grip)
    move_and_slide()
    position.x = clampf(position.x, -2.0, 2.0)
    var pace := Vector2(velocity.x, velocity.z).length()
    _walk += delta*(2.5+pace*2.6)
    _pace = move_toward(_pace, clampf(pace/2.2, 0.0, 1.0) if go != Vector3.ZERO else 0.0, delta*6.0)

func _leash() -> float:
    return 10.0 if number != 1 else 7.0

# Up and down before the gate until he sees or hears somebody.
func _pace_about(offset: Vector3, distance: float) -> Vector3:
    var ahead := offset.z*_heading > 0.0
    var level := absf(offset.y) < 1.7
    if not player.get("dead") and ((ahead and level and distance < aggro_range) or (level and distance < HEARS)):
        notice()
        return Vector3.ZERO
    if _clock <= -1.4 and absf(global_position.z-home.z) >= WALK and (global_position.z-home.z)*_heading > 0.0:
        _heading = -_heading
        _clock = 1.2 # Stands a while, then walks on.
    var to := Vector3(0, 0, _heading)
    _turn(to, get_physics_process_delta_time(), 5.0)
    if _clock > 0.0 or (absf(global_position.z-home.z) >= WALK and (global_position.z-home.z)*_heading > 0.0):
        return Vector3.ZERO
    return to*1.1

func notice() -> void:
    if aware or dead:
        return
    aware = true
    state = "chase"
    _clock = 0.35
    noticed.emit()
    Sound.play("block", -4.0, 0.5)

func _chase(toward: Vector3, offset: Vector3, distance: float, delta: float) -> Vector3:
    _turn(toward, delta, 8.0)
    if player.get("dead"):
        return Vector3.ZERO
    var out := global_position.z-home.z
    var keeps: float = style.get("keeps", 0.0)
    if _clock <= 0.0 and absf(offset.y) < 2.6:
        var choice := _choose(distance)
        if choice != "":
            _begin(choice)
            return Vector3.ZERO
    if distance > 24.0:
        return Vector3(0, 0, -signf(out)) if absf(out) > 0.5 else Vector3.ZERO
    var go := Vector3.ZERO
    if distance > maxf(2.2, keeps+1.0):
        go = toward
    elif keeps > 0.0 and distance < keeps-1.5:
        go = -toward*0.8
    # He never leaves the ground before his gate.
    if (go.z < 0.0 and out < -_leash()) or (go.z > 0.0 and out > 5.0):
        go = Vector3.ZERO
    return go*move_speed*SPEED_SHARE*haste()

const SPEED_SHARE := 0.85

# Below half of his strength he is quicker in everything.
func haste() -> float:
    return 1.25 if hp*2 <= max_hp else 1.0

func _choose(distance: float) -> String:
    var fits := []
    for i in range(mini(phase, 3)):
        for id: String in style["moves"][i]:
            if distance <= MOVES[id]["reach"] and distance >= MOVES[id].get("from", 0.0) and id not in fits:
                fits.append(id)
    if fits.size() > 1:
        fits.erase(_last)
    return "" if fits.is_empty() else fits[_picked.randi_range(0, fits.size()-1)]

func _begin(id: String) -> void:
    _last = id
    _move = MOVES[id]
    _left = int(_move.get("times", _move.get("shots", 1)))
    state = "wind"
    _clock = float(_move["wind"])*[1.25, 1.0, 0.85][phases-1]/haste()
    _wind = _clock
    attack_marker.visible = true

func _strike(toward: Vector3) -> void:
    attack_marker.visible = false
    _way = toward
    _touched = false
    if _move.has("rush"):
        state = "rush"
        _clock = _move["rush"][1]
        add_collision_exception_with(player)
        Sound.play("swing_2", -4.0, 0.7)
    elif _move.has("behind"):
        _step_behind(toward)
    else:
        state = "burst"
        _next_blow(toward)

func _next_blow(toward: Vector3) -> void:
    if _left <= 0:
        _rest(float(_move["rest"]))
        return
    _left -= 1
    _lean = 1.0
    if _move.has("shots"):
        _shoot(_left)
        _clock = 0.3
    elif _move.has("wave"):
        Sound.play("hit_3", -3.0, 0.6)
        _send_wave(toward)
        _clock = 0.25
    else:
        _swing()
        _clock = 0.42
    if _figure:
        _figure.strike(_clock if _left > 0 else 0.0)
    _way = toward

func _swing() -> void:
    Slash.swing(self, 3.0, get_parent().get("side_view") == true, true)
    Sound.play("swing_2", -4.0, 0.8)
    var offset := player.global_position-global_position
    if Vector2(offset.x, offset.z).length() <= 3.1 and absf(offset.y) < 1.7 and Vector3(offset.x,0,offset.z).normalized().dot(global_transform.basis.z) > 0.2:
        _hurt(float(_move["hit"]))

func _hurt(share: float) -> void:
    player.take_damage(maxi(1, roundi(damage*share)))

func _shoot(turn: int) -> void:
    var shot := Projectile.new()
    shot.owner_rid = get_rid()
    shot.damage = maxi(1, roundi(damage*float(_move["hit"])))
    shot.speed = 9.5
    get_parent().add_child(shot)
    # The middle one of three flies high: stay down for it, jump the others.
    var high := 0.95 if turn == 1 else -0.15
    shot.global_position = global_position+Vector3(0, high, 0)
    var to := player.global_position-global_position
    shot.direction = Vector3(to.x, 0.0, to.z).normalized()
    Sound.play("swing_2", -6.0, 1.3)

func _ram(offset: Vector3, distance: float) -> void:
    if not _touched and distance < 1.5 and absf(offset.y) < 1.5:
        _touched = true
        _lean = 1.0
        if _figure:
            _figure.strike()
        _swing_only()
        _hurt(float(_move["hit"]))

func _swing_only() -> void:
    Slash.swing(self, 2.6, get_parent().get("side_view") == true, true)

# Gone in the dark, and back on the hero's other side, blade already raised.
func _step_behind(toward: Vector3) -> void:
    var to := player.global_position+toward*2.3
    to.z = clampf(to.z, home.z-_leash()-3.0, home.z+5.0)
    global_position = Vector3(clampf(to.x, -2.0, 2.0), home.y, to.z)
    reset_physics_interpolation()
    rotation.y = atan2(player.global_position.x-to.x, player.global_position.z-to.z)
    _move = MOVES["cut"]
    _left = 1
    state = "wind"
    _clock = 0.6
    _wind = _clock
    attack_marker.visible = true

func _rest(time: float) -> void:
    if state == "rush":
        remove_collision_exception_with(player)
    state = "rest"
    _clock = time*[1.3, 1.0, 0.8][phases-1]/haste()

func stun(time: float) -> void:
    if dead:
        return
    if state == "rush":
        remove_collision_exception_with(player)
    attack_marker.visible = false
    notice()
    state = "stun"
    _clock = time

func _turn(to: Vector3, delta: float, speed: float) -> void:
    if to.length_squared() > 0.001:
        rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta*speed))

# --- The wave of a hammer blow: runs along the ground, to be jumped over -----

func _send_wave(toward: Vector3) -> void:
    var wave := Node3D.new()
    wave.name = "Wave"
    get_parent().add_child(wave)
    wave.global_position = global_position+Vector3(0, -SOLE, 0)+toward*1.2
    _dress_wave(wave)
    waves.append([wave, Vector3(0, 0, signf(toward.z)), 10.0, false])

func _dress_wave(wave: Node3D) -> void:
    if style.get("wave", "fire") == "steam":
        GimmickArt.side(wave, "steam", Vector3(-0.3,-0.05,0), 1.2, 1.1)
        for x: float in [-1.5, 0.0, 1.5]:
            GimmickArt.scene(wave, "steam", Vector3(x,-0.05,0), 1.2, 1.3)
        return
    SideWorldPaint.fire(wave, Vector3(-0.3,-0.05,0), 1.1, 0.0)
    for x: float in [-1.7, 0.0, 1.7]:
        Scene3D.face(SideWorldPaint.fire(wave, Vector3(x,-0.05,0), 1.1, x))

func _run_waves(delta: float) -> void:
    for wave: Array in waves.duplicate():
        var node: Node3D = wave[0]
        var step := 7.0*delta
        node.position += wave[1]*step
        wave[2] -= step
        node.scale = Vector3.ONE*clampf(wave[2]*0.6, 0.05, 1.0)
        var off := player.global_position-node.global_position
        if not wave[3] and absf(off.z) < 0.6 and off.y-0.9 < 0.6 and off.y > -0.5:
            wave[3] = true
            _hurt(0.9)
        if wave[2] <= 0.0:
            waves.erase(wave)
            node.queue_free()

# --- What is done to him -----------------------------------------------------

func take_damage(amount: int, source_position := Vector3.INF) -> void:
    if dead or state == "roar":
        return
    var real := float(amount)
    var known := source_position != Vector3.INF
    if not aware:
        real *= SURPRISE
        _say(tr("MEGLEPETÉS-ÜTÉS!"))
        stun(1.1)
    elif known and source_position.y > global_position.y+0.75:
        real *= PLUNGE
    elif state in ["rest", "stun"]:
        real *= WINDED
    elif known and style.has("shield") and _in_front(source_position):
        if player.can_break:
            Sound.play("hit_3", -3.0, 0.9)
        else:
            real *= SHIELDED
            Sound.play("block", -2.0)
            _say(tr("A PAJZSA FOGJA: UGORD ÁT, VAGY VÁRD KI!"))
    _wound(maxi(1, roundi(real)), source_position)

func _in_front(source: Vector3) -> bool:
    var incoming := source-global_position
    incoming.y = 0.0
    return global_transform.basis.z.dot(incoming.normalized()) > 0.3

# A trap's share of his strength.
func trapped(share: float, dazed: float) -> void:
    if dead or state == "roar":
        return
    stun(dazed)
    _wound(maxi(1, roundi(max_hp*share)), Vector3.INF)

# No blow carries him past the next phase.
func _wound(amount: int, source: Vector3) -> void:
    var floor_hp := roundi(max_hp*float(phases-phase)/phases)
    hp = maxi(floor_hp, hp-amount)
    _flash = 1.0
    if source != Vector3.INF and state != "rush":
        var push := global_position-source
        push.y = 0.0
        velocity += push.normalized()*2.0
    if hp <= 0:
        _fall()
    elif hp <= floor_hp:
        phase += 1
        attack_marker.visible = false
        if state == "rush":
            remove_collision_exception_with(player)
        state = "roar"
        _clock = ROAR
        phase_changed.emit(phase)
        Sound.play("hit_3", 0.0, 0.5)
        _say(tr("A KAPITÁNY FELDÜHÖDIK!"))

func _say(words: String) -> void:
    var parent := get_parent()
    if parent.has_method("_pulse_status"):
        parent._pulse_status(words, 0.9)

func _fall() -> void:
    dead = true
    aware = true
    attack_marker.visible = false
    remove_from_group("enemies")
    set_physics_process(false)
    collision_layer = 0
    collision_mask = 0
    for wave: Array in waves:
        wave[0].queue_free()
    waves.clear()
    defeated.emit()
    Sound.play("hit_3", 0.0, 0.6)
    var over := create_tween()
    over.tween_property(self, "_down", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    over.tween_property(self, "_fade", 0.0, 0.7)
    over.tween_callback(queue_free)

var _down := 0.0
var _fade := 1.0

# --- How he looks ------------------------------------------------------------

func _process(delta: float) -> void:
    if visual_root and is_instance_valid(player) and absf(player.global_position.z-global_position.z) < 45.0:
        _pose(delta)
        _embody(get_parent().get("side_view") != true, delta)
    else:
        _embody(false, delta)

func _embody(shown: bool, delta: float) -> void:
    if _kit == null or not shown:
        if _figure and _figure.visible:
            _figure.rest(true)
        return
    if _figure == null:
        _figure = Figure.make("captain_%02d" % number, style.get("shade", Color.WHITE))
        _figure.position.y = -0.03
        visual_root.add_child(_figure)
    elif not _figure.visible:
        _figure.rest(false)
    _figure.look(_glow, _flash, 1.0-_glow if state == "wind" and _move.has("behind") else _fade)
    _figure.rotation.x = -0.10+sin(_clock*9.0)*0.10 if state == "stun" and not dead else 0.0
    if dead:
        _figure.act("dead", 1.0, self, delta)
    elif state == "wind":
        _figure.act("wind", clampf(1.0-_clock/maxf(0.05, _wind), 0.0, 1.0), self, delta)
    elif state == "roar":
        _figure.act("wind", clampf(1.0-_clock/ROAR, 0.0, 1.0), self, delta)
    elif state == "rush":
        _figure.act("blow" if _touched else "charge", 1.0, self, delta)
    elif state == "burst":
        _figure.act("blow", 0.0, self, delta)
    else:
        _figure.act("", 0.0, self, delta)

func _pose(delta: float) -> void:
    var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
    var to_eye := camera.global_basis.z if camera else Vector3.LEFT
    to_eye.y = 0.0
    to_eye = to_eye.normalized() if to_eye.length_squared() > 0.001 else Vector3.LEFT
    var right := Vector3.UP.cross(to_eye)
    var face := global_transform.basis.z
    var turned := face.dot(to_eye)
    var view := 0 if turned > 0.6 else (2 if turned < -0.6 else 1)
    # The side picture looks to the left.
    var out := 1.0 if face.dot(right) > 0.0 else -1.0
    var width: float = WIDTHS[number][view]/512.0
    var tall: float = style["tall"]
    _glow = move_toward(_glow, 1.0 if state in ["wind", "roar"] else 0.0, delta*(2.2 if state == "wind" else 5.0))
    _flash = move_toward(_flash, 0.0, delta*6.0)
    _lean = move_toward(_lean, 0.0, delta*3.2)
    var tilt := 0.0 # Forward is positive.
    if state == "wind":
        tilt = -0.20*_glow
    elif state == "rush":
        tilt = 0.30
    elif state == "stun":
        tilt = -0.10+sin(_clock*9.0)*0.10
    elif state == "rest":
        tilt = 0.10
    tilt += _lean*0.42
    tilt = lerpf(tilt, -1.5, _down)
    var stand := Basis(right, Vector3.UP, to_eye)
    if view == 1:
        stand = stand*Basis(Vector3.BACK, -tilt*out)
    else:
        var near := 1.0 if view == 0 else -1.0
        stand = stand*Basis(Vector3.RIGHT, tilt*near)*Basis(Vector3.BACK, _lean*0.18)
    var press := 1.0+_glow*0.03-_flash*0.05
    var squeeze := Vector3(width*tall*(1.0+_flash*0.06), tall*press, 1.0)
    card.global_transform = Transform3D(stand.scaled_local(squeeze), global_position+Vector3(0, -SOLE-0.03, 0))
    card.set_instance_shader_parameter("view", float(view))
    card.set_instance_shader_parameter("mirrored", 1.0 if view == 1 and out > 0.0 else 0.0)
    card.set_instance_shader_parameter("walk", _walk)
    card.set_instance_shader_parameter("pace", _pace)
    card.set_instance_shader_parameter("glow", _glow)
    card.set_instance_shader_parameter("flash", _flash)
    var seen := _fade
    if state == "wind" and _move.has("behind"):
        seen = 1.0-_glow
    card.set_instance_shader_parameter("fade", seen)
