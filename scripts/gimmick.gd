extends Node3D
# One moving part of a course (gimmick_plan.gd says where): it draws itself,
# keeps its own time and asks where the hero is. Works alike in both views.
const Art = preload("res://scripts/gimmick_art.gd")
const Figure = preload("res://scripts/figure.gd")
const Ferry = preload("res://scripts/moving_platform.gd")
const Sound = preload("res://scripts/sound.gd")

const HALF := 2.6 # Half the width of the walkway.
const EDGE := 2.74 # A bridge is seen up to the kerbs.
const FRONT := -2.74 # Side view: just in front of the painted walkway.
const FEET := 0.9 # The hero's origin is this far above the soles.
const SURFACE := 1.2 # Liquid below its bank (side_world_stage.gd).
const REHIT := 0.9
const GATE := Vector3(5.4, 2.3, 1.0)
const WHEEL_RADIUS := 2.4
const DECK := Vector3(5.2, 0.3, 2.2)
const BLAST := 1.6
const HINTS := {
    "gate": "VÁRD KI, MÍG LESÜLLYED A KAPU!", "gust": "A ZÁSZLÓ MUTATJA A SZELET!",
    "ice": "VIGYÁZZ, CSÚSZIK A JÉG!", "melt": "OLVAD A HÍD — SIESS!",
    "spout": "LÁVAOSZLOP: VÁRD KI!", "steam": "GŐZOSZLOP: VÁRD KI!",
    "wheel": "UGORJ A MALOM LAPÁTJÁRA!", "plank": "LENGŐ HÍD: LÉPJ RÁ IDŐBEN!",
    "torch": "FÁKLYA: MESSZEBB LÁTSZ!", "crumble": "OMLIK A HÍD — SIESS!",
    "bush": "A BOKORBAN NEHEZEN VESZNEK ÉSZRE!", "catapult": "CÉLKERESZT: FUSS KI BELŐLE!",
}

var kind := ""
var item := {}
var game: Node3D
var level := 0
var liquid := false
var time := 0.0
var period := 4.0
var open := true # Gate: can be walked through. Bridge: carries the hero.
var active := false # Spout, steam, gust: it is blowing right now.
var inside := false # The hero stands in it.
var taken := false # Torch.
var push := 0.0
var since := -1.0 # Bridge: time since the first step on it. Blast: since the shot.
var aim := Vector3.ZERO
var _rest := 0.0 # Until it can hurt again.
var _cards: Array[MeshInstance3D] = []
var _more: Array[MeshInstance3D] = []
var _figures: Array[Node3D] = []
var _decks: Array[AnimatableBody3D] = []
var _shape: CollisionShape3D
var _rng := RandomNumberGenerator.new()

func setup(host: Node3D, spec: Dictionary, over_liquid: bool) -> void:
    game = host
    item = spec
    kind = spec["kind"]
    level = host.difficulty_index
    liquid = over_liquid
    name = "%s_%d" % [kind.capitalize(), int(spec["z"])]
    position = Vector3(0, spec["y"], spec["z"])
    _rng.seed = hash([spec["z"], kind])
    add_to_group("gimmicks")
    time = _rng.randf()*4.0
    match kind:
        "gate": _make_gate()
        "gust": _make_gust()
        "ice": _make_ice()
        "melt": _make_bridge("ice", "ice_melting", Vector4(0.06,0.04,0.88,0.5))
        "crumble": _make_bridge("crumble", "crumble_broken", Vector4(0.06,0.06,0.88,0.6))
        "spout", "steam": _make_column()
        "wheel": _make_wheel()
        "plank": _make_plank()
        "torch": _make_torch()
        "bush": _make_bush()
        "catapult": _make_catapult()

func _physics_process(delta: float) -> void:
    if game.ended:
        return
    time += delta
    _rest = maxf(0.0, _rest-delta)
    match kind:
        "gate": _run_gate(delta)
        "gust": _run_gust(delta)
        "ice": _run_ice()
        "melt", "crumble": _run_bridge(delta)
        "spout", "steam": _run_column(delta)
        "wheel": _run_wheel()
        "torch": _run_torch()
        "bush": _run_bush()
        "catapult": _run_catapult(delta)

func hero() -> Vector3:
    return game.player.global_position-global_position

func _soles() -> float:
    return game.player.global_position.y-FEET-global_position.y

func _near(reach: float) -> bool:
    return absf(hero().z) < reach

func _hurt(amount: int) -> void:
    if _rest <= 0.0 and not game.player.dead:
        _rest = REHIT
        game.player.take_trap_damage(game._hazard_damage(amount))

func _show(cards: Array, param: String, value: float) -> void:
    for card: MeshInstance3D in cards:
        card.set_instance_shader_parameter(param, value)

func _figure(id: String, at: Vector3, size: float) -> Node3D:
    var figure := Figure.make(id)
    figure.position = at
    figure.scale = Vector3.ONE*size
    add_child(figure)
    return figure

# --- 2: garden gates sinking into the ground -------------------------------

func _make_gate() -> void:
    period = [4.4,4.0,3.6][level]
    var body := StaticBody3D.new()
    add_child(body)
    _shape = Art.box(body, GATE, Vector3(0, GATE.y*0.5, 0))
    _cards.append(Art.side(self, "gate", Vector3(-0.8,0,0), GATE.y))
    for i in range(4): # Modelled for the view from behind.
        _figures.append(_figure("thing_gate", Vector3((i-1.5)*1.35,0,0), GATE.y/3.0))
        _figures[i].rotation.y = PI # The roses towards the hero.
    _show(_cards, "floor_y", position.y)

func _run_gate(delta: float) -> void:
    var turn := fposmod(time, period)/period
    # Up, sinking, down, rising. It never rises under anybody.
    var sunk := smoothstep(0.38, 0.48, turn)*(1.0-smoothstep(0.93, 1.0, turn))
    if turn > 0.9 and _occupied():
        time -= delta
        sunk = 1.0
    var was := open
    open = sunk > 0.6
    if open != was and _near(14.0):
        Sound.play("block", -10.0, 0.7 if open else 0.6)
    _shape.disabled = open
    for card in _cards:
        card.position.y = -sunk*(GATE.y+0.05)
    for figure in _figures:
        figure.position.y = -sunk*(GATE.y+0.05)

func _occupied() -> bool:
    for body: Node3D in [game.player]+get_tree().get_nodes_in_group("enemies"):
        if absf(body.global_position.z-global_position.z) < 1.25 and absf(body.global_position.y-global_position.y) < 3.2:
            return true
    return false

# --- 3: gusts across a jump gap --------------------------------------------

func _make_gust() -> void:
    period = 4.0
    push = [0.6,0.8,1.0][level]*(1.0 if _rng.randf() < 0.5 else -1.0)
    var from: float = item["z0"]-item["z"]-0.9
    for spot: Array in [[true,1.5],[false,3.3],[false,-3.3]]:
        for id: String in ["flag_blown", "flag_still"]:
            var shape := Art.texture(id).get_size()
            var half := 2.7*shape.x/shape.y*0.5
            var way := signf(push) if id == "flag_blown" else 1.0
            var low: float = item["near"]-item["y"]-0.04
            if not spot[0]:
                low = _land(item["z0"]-0.9)-0.04
            var card: MeshInstance3D
            if spot[0]:
                card = Art.side(self, id, Vector3(spot[1], low, from+half*way), 2.7, 0.0, way < 0.0)
            else:
                var out := signf(spot[1])
                card = Art.scene(self, id, Vector3(spot[1]+half*out, low, from), 2.7, 0.0, out > 0.0)
            (_cards if id == "flag_blown" else _more).append(card)
    for i in range(7):
        var y := _rng.randf_range(0.4, 3.2)
        var x := _rng.randf_range(-2.2, 2.2)
        var one := Art.side(self, "streak", Vector3(-1.0, y, 0), 0.1, 1.8, push < 0.0)
        var two := Art.flat(self, "streak", Vector3(x, y*0.7, 0), Vector2(1.8,0.07))
        two.rotation.y = -PI*0.5 if push > 0.0 else PI*0.5
        for streak in [one, two]:
            streak.set_meta("start", _rng.randf())
            _decks_streaks.append(streak)

var _decks_streaks: Array[MeshInstance3D] = []

func _run_gust(_delta: float) -> void:
    var turn := fposmod(time, period)
    active = turn < 2.2
    var power := smoothstep(0.0, 0.3, turn)*(1.0-smoothstep(1.9, 2.2, turn))
    for card in _cards:
        card.visible = active
    for card in _more:
        card.visible = not active
    var reach: float = (item["z1"]-item["z0"])*0.5+2.0
    var now := _near(reach) and absf(hero().y) < 6.0
    if now:
        game.player.wind = push*power
    elif inside:
        game.player.wind = 0.0
    inside = now
    var way := signf(push)
    for streak in _decks_streaks:
        streak.visible = active
        if active:
            var along := fposmod(float(streak.get_meta("start"))+time*0.9, 1.0)
            streak.position.z = (along-0.5)*2.0*reach*way
            streak.set_instance_shader_parameter("fade", power*0.7*sin(along*PI))

# --- 4: slippery ice and melting bridges; 8: crumbling bridges --------------

func _make_ice() -> void:
    var long: float = item["z1"]-item["z0"]
    _cards.append(Art.side(self, "ice", Vector3(FRONT,-0.62,0), 0.7, long))
    _cards.append(Art.flat(self, "ice", Vector3(0,0.03,0), Vector2(HALF*2.0,long), Vector4(0.06,0.05,0.88,0.5)))
    _cards[1].set_instance_shader_parameter("fade", 0.85)

func _run_ice() -> void:
    var now: bool = _near((item["z1"]-item["z0"])*0.5) and absf(_soles()) < 0.4 and game.player.is_on_floor()
    if now:
        game.player.surface_acceleration = 0.2
        inside = true
    elif inside and game.player.is_on_floor():
        # The slide goes on through a leap and ends on firm ground.
        game.player.surface_acceleration = 1.0
        inside = false

func _make_bridge(fresh: String, worn: String, region: Vector4) -> void:
    period = [1.8,1.5,1.25][level] # From the first step to the fall.
    var long: float = item["z1"]-item["z0"]
    var rise: float = item["far"]-item["near"]
    position.y = (item["far"]+item["near"])*0.5
    rotation.x = -atan2(rise, long)
    var body := StaticBody3D.new()
    add_child(body)
    _shape = Art.box(body, Vector3(HALF*2.0, 0.3, long+0.02), Vector3(0,-0.15,0))
    for id: String in [fresh, worn]:
        var list := _cards if id == fresh else _more
        var tall := 0.72 if id == fresh else 0.92
        list.append(Art.side(self, id, Vector3(FRONT, 0.05-tall, 0), tall, long+0.1))
        # Seen from behind, the cracks warn from the start.
        var top := Vector2(EDGE*2.0, long)
        if kind == "crumble":
            list.append(Art.paved(self, long, position.z, 0.6 if id == fresh else 1.0))
        else:
            list.append(Art.flat(self, id, Vector3.ZERO, top, region, false))
        list.append(Art.scene(self, id, Vector3(0,-tall,-long*0.5-0.02), tall, EDGE*2.0))
    _fade(_more, 0.0)

# The paving of a bridge cannot fade, it just goes.
func _fade(cards: Array, value: float) -> void:
    _show(cards, "fade", value)
    for card: MeshInstance3D in cards:
        card.visible = value > 0.0

func _run_bridge(delta: float) -> void:
    var half: float = (item["z1"]-item["z0"])*0.5
    var on: bool = _near(half+0.25) and absf(_soles()) < 0.45+absf(item["far"]-item["near"])*0.5
    if since < 0.0:
        if on and game.player.is_on_floor() and _near(half):
            since = 0.0
            Sound.play("block", -8.0, 1.5 if kind == "melt" else 0.8)
        return
    since += delta
    var gone := since-period
    open = gone < 0.0
    _shape.disabled = not open
    var worn := since > period*0.35
    var fade := 1.0
    var drop := 0.0
    if gone >= 0.0:
        fade = 1.0-clampf(gone/0.5, 0.0, 1.0)
        drop = gone*gone*(9.0 if kind == "crumble" else 1.5)
        if gone > 3.0 and not _near(half+1.0):
            since = -1.0
            open = true
            _shape.disabled = false
            worn = false
            fade = 1.0
            drop = 0.0
        elif gone-delta < 0.0:
            Sound.play("hit_2" if kind == "crumble" else "splash", -6.0, 0.7)
    var shake := sin(time*60.0)*0.025 if worn and open else 0.0
    for card in _cards+_more:
        if not card.has_meta("y"):
            card.set_meta("y", card.position.y)
        card.position.y = float(card.get_meta("y"))-drop+shake
    _fade(_cards, 0.0 if worn else fade)
    _fade(_more, fade if worn else 0.0)

# --- 5: lava spouts over the gaps, steam vents in the ground ---------------

func _make_column() -> void:
    period = [4.4,3.8,3.2][level]
    var spout := kind == "spout"
    var id := "lava" if spout else "steam"
    var low := -SURFACE if spout else 0.35
    var tall := 4.1 if spout else 2.5
    _cards.append(Art.side(self, id, Vector3(0.4,low,0), tall))
    for i in range(3):
        _cards.append(Art.scene(self, id, Vector3((i-1)*1.75,low,0), tall, 1.5, i == 1, true))
    if not spout:
        Art.side(self, "vent", Vector3(0.6,-0.08,0), 0.5)
        for i in range(3):
            Art.scene(self, "vent", Vector3((i-1)*1.75,-0.1,-0.1), 0.45)

func _run_column(delta: float) -> void:
    var turn := fposmod(time, period)
    var before := fposmod(time-delta, period)
    # Quiet, half a second of bubbling, then a second of the full column.
    var quiet := period-1.5
    active = turn > quiet+0.5
    var reach := 0.0
    if turn > quiet and not active:
        reach = 0.2+0.06*sin(time*40.0)
    elif active:
        var blow := turn-quiet-0.5
        reach = smoothstep(0.0, 0.12, blow)*(1.0-smoothstep(0.86, 1.0, blow))
        if before <= quiet+0.5 and _near(14.0):
            Sound.play("flame" if kind == "spout" else "sizzle", -6.0, 0.9)
    for card in _cards:
        card.visible = reach > 0.0
        card.scale.y = maxf(0.02, reach)
        card.set_instance_shader_parameter("fade", clampf(reach*3.0, 0.0, 1.0)*(1.0 if kind == "spout" else 0.85))
    if active and reach > 0.6 and _near(0.6) and _soles() < 2.6 and _soles() > -2.0:
        _hurt(20)

# --- 6: the mill wheel and swinging plank bridges --------------------------

func _make_wheel() -> void:
    period = [9.6,9.0,8.6][level]
    var axle := Vector3(0,-0.4,0)
    _more.append(Art.side(self, "wheel", axle+Vector3(1.6,0,0), 5.6))
    for x: float in [-2.95, 2.95]:
        var wheel := Art.side(self, "wheel", axle+Vector3(x,0,0), 5.6)
        wheel.layers = Art.SCENE
        wheel.material_override = Art.material("wheel", true, false)
        _more.append(wheel)
    for wheel in _more:
        (wheel.mesh as QuadMesh).center_offset = Vector3.ZERO
    if liquid:
        _show(_more, "floor_y", position.y-SURFACE)
    for i in range(4):
        var deck := AnimatableBody3D.new()
        deck.name = "MillDeck%d" % i
        deck.sync_to_physics = true
        Art.box(deck, DECK, Vector3(0,-DECK.y*0.5,0))
        add_child(deck)
        deck.position = _deck_place(i)
        var tall := 1.98
        Art.side(deck, "paddle", Vector3(FRONT,0.05-tall*0.35,0), tall)
        Art.deck(deck, "plank", DECK, 0.02, Vector4(0.06,0.02,0.88,0.22), 0.5)
        if liquid:
            for card in deck.find_children("Card_*", "MeshInstance3D", true, false):
                card.set_instance_shader_parameter("floor_y", position.y-SURFACE)
        _decks.append(deck)

# The near side rises, so the wheel carries the hero over the top.
func _deck_place(i: int) -> Vector3:
    var turn := PI-time*TAU/period+i*PI*0.5
    return Vector3(0, -0.4+sin(turn)*WHEEL_RADIUS, cos(turn)*WHEEL_RADIUS)

func _run_wheel() -> void:
    for i in range(4):
        _decks[i].position = _deck_place(i)
    for wheel in _more:
        wheel.rotation = Vector3(0, -PI*0.5, 0)
        wheel.rotate_object_local(Vector3.BACK, PI*0.25-time*TAU/period)

func _make_plank() -> void:
    var long: float = item["z1"]-item["z0"]
    var body := Ferry.new()
    body.name = "SwingBridge"
    body.along = true
    body.travel = (long-1.7)*0.5-0.1
    body.period = [4.6,4.0,3.4][level]
    body.phase = _rng.randf()*TAU
    var size := Vector3(HALF*2.0, 0.3, 1.7)
    Art.box(body, size, Vector3(0,-0.15,0))
    Art.side(body, "plank", Vector3(FRONT,0.05-0.45,0), 0.45)
    Art.deck(body, "plank", size, 0.02, Vector4(0.06,0.02,0.88,0.22), 0.5)
    add_child(body)
    _bridge = body

var _bridge: Node3D

# --- 7: a torch to carry ---------------------------------------------------

func _make_torch() -> void:
    _cards.append(Art.side(self, "torch", Vector3(0,0.35,0), 1.3))
    _cards.append(Art.scene(self, "torch", Vector3(0,0.35,0), 1.3))

func _run_torch() -> void:
    for card in _cards:
        card.position.y = 0.35+sin(time*2.4)*0.09
    if not taken and _near(0.9) and absf(hero().y-1.0) < 1.6 and absf(hero().x) < 1.4:
        taken = true
        visible = false
        Sound.play("flame", -4.0, 1.2)
        get_parent().carry_torch()

# --- 9: bushes to hide in --------------------------------------------------

func _make_bush() -> void:
    _cards.append(Art.side(self, "bush", Vector3(-1.4,-0.12,0), 1.75, 2.8))
    for x: float in [-1.75, 1.75]:
        _figure("thing_bush", Vector3(x,-0.1,0.2), 1.5).rotation.y = x
    for x: float in [-0.75, 0.75]:
        _figure("thing_bush", Vector3(x,-0.1,1.1), 0.85).rotation.y = 2.0+x
        _figure("thing_bush", Vector3(-x,-0.1,-1.1), 0.7).rotation.y = 4.0+x

func _run_bush() -> void:
    inside = _near(1.4) and absf(_soles()) < 0.8
    _show(_cards, "fade", 0.72 if inside else 1.0)

# --- 10: ground under siege ------------------------------------------------

func _make_catapult() -> void:
    period = [5.0,4.4,3.8][level]
    _cards.append(Art.side(self, "target", Vector3(-0.6,-0.12,0), 0.34, BLAST*2.0))
    _cards.append(Art.flat(self, "target", Vector3(0,0.05,0), Vector2(BLAST*2.0,BLAST*2.0)))
    for soft in [true, false]:
        _more.append(Art.side(self, "barrel", Vector3.ZERO, 0.9) if soft else Art.scene(self, "barrel", Vector3.ZERO, 0.9))
        _more.append(Art.side(self, "blast", Vector3.ZERO, 3.2) if soft else Art.scene(self, "blast", Vector3.ZERO, 3.2, 0.0, false, true))
    for card in _cards+_more:
        card.visible = false

func _run_catapult(delta: float) -> void:
    since += delta
    if since > period-2.0 and not _near(15.0):
        since = period-2.0 # Rests while nobody is about.
    if since >= period:
        since = 0.0
        var half: float = (item["z1"]-item["z0"])*0.5
        aim = Vector3(0.0 if game.side_view else clampf(hero().x, -1.4, 1.4), 0, clampf(hero().z+_rng.randf_range(-0.6,1.2), -half, half))
    active = since < 1.5
    for card in _cards:
        card.visible = active
        card.position.x = aim.x+(-0.6 if card == _cards[0] else 0.0)
        card.position.z = aim.z
        card.set_instance_shader_parameter("shine", 1.6+0.8*sin(time*14.0))
    var fall := clampf((since-0.8)/0.7, 0.0, 1.0)
    var burst := (since-1.5)/0.55
    for i in range(4):
        var card := _more[i]
        if i % 2 == 0:
            card.visible = active and fall > 0.0
            card.position = aim+Vector3(0, (1.0-fall*fall)*9.0, (1.0-fall)*4.0)
        else:
            card.visible = burst >= 0.0 and burst < 1.0
            card.position = aim+Vector3(-0.7 if i == 1 else 0.0, -0.5, 0.0)
            card.scale = Vector3.ONE*lerpf(0.5, 1.15, clampf(burst*2.0, 0.0, 1.0))
            card.set_instance_shader_parameter("fade", 1.0-clampf((burst-0.45)*1.8, 0.0, 1.0))
    if since >= 1.5 and since-delta < 1.5:
        if _near(16.0):
            Sound.play("hit_3", -2.0, 0.6)
        var off := hero()-aim
        if absf(off.z) < BLAST and absf(off.x) < BLAST and _soles() < 2.4:
            _hurt(22)

# Ground beside the route in the 3D view, relative to this node.
func _land(z: float) -> float:
    var scene3d: Node = game.get_node_or_null("SideScene3D")
    return scene3d.land_at(z)-position.y if scene3d != null else 0.0
