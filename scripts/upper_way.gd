extends Node3D
# The second route of stage one (course["upper"], side_course.gd): one-way
# platforms, their side-view picture, the archers standing on them and the
# helpers lying up there. Godot 3D has no one-way bodies, so one node switches
# every platform on only while the hero's soles are above it.
const Pit = preload("res://scripts/side_paint.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Pickup = preload("res://scripts/pickup.gd")

const BIT := 16 # Collision layer only the hero looks at; foes walk underneath.
const THICK := 0.3
const SOLE := 0.9 # From the hero's origin down to his soles.
const SIDE_WIDTH := 5.2
# In 3D the same platforms are a terrace along the +X edge, away from the camera.
const TERRACE := Vector2(1.2, 2.75)
const TERRACE_X := 1.85
# Pictures still to be painted; a file here replaces the drawn stone.
const PICTURES := {"walk": "p01_fel_jaro", "tower": "p01_fel_torony", "step": "p01_fel_letra"}
const BACK := 0.75 # Side view: the platforms stand right behind the route.

var game: Node3D
var parts := []
var bodies: Array[StaticBody3D] = []
var perches := [] # [holder, archer, top]
var loot := []
var side := false
var standing_top := -INF # Top of the platform the hero last stood on.

static func build(host: Node3D, course: Dictionary) -> Node3D:
    var way: Node3D = load("res://scripts/upper_way.gd").new()
    way.name = "UpperWay"
    way.game = host
    way.parts = course["upper"]
    way.process_physics_priority = -10 # Before the hero moves.
    host.add_child(way)
    host.upper_way = way
    host.player.collision_mask |= BIT
    way._platforms()
    way._picture()
    way._archers(course["upper_archers"])
    way._loot(course["seed"])
    return way

func _platforms() -> void:
    for part: Array in parts:
        var body := StaticBody3D.new()
        body.name = "UpperPlatform%d" % bodies.size()
        body.add_to_group("upper_platforms")
        body.collision_layer = 0
        body.collision_mask = 0
        var shape := CollisionShape3D.new()
        shape.shape = BoxShape3D.new()
        body.add_child(shape)
        body.position = Vector3(0, part[2]-THICK*0.5, (part[0]+part[1])*0.5)
        add_child(body)
        bodies.append(body)
    _shape()

func _shape() -> void:
    for i in range(parts.size()):
        var box: BoxShape3D = bodies[i].get_child(0).shape
        box.size = Vector3(SIDE_WIDTH if side else TERRACE.y-TERRACE.x, THICK, parts[i][1]-parts[i][0])
        bodies[i].position.x = 0.0 if side else (TERRACE.x+TERRACE.y)*0.5

# Is the hero up on the second route (standing, or in the air above it)?
func hero_up() -> bool:
    return standing_top > -INF

# game.set_side_view calls this after it has moved everybody to the new view.
func set_side(enabled: bool) -> void:
    side = enabled
    _shape()
    for perch: Array in perches:
        if is_instance_valid(perch[0]):
            perch[0].position.x = 0.0 if side else TERRACE_X
    for item in loot:
        if is_instance_valid(item):
            item.position.x = 0.0 if side else TERRACE_X
    if not side and hero_up():
        game.player.position.x = TERRACE_X
        game.player.velocity.x = 0.0
        game.player.reset_physics_interpolation()

func _physics_process(_delta: float) -> void:
    var hero: CharacterBody3D = game.player
    var feet := hero.global_position.y-SOLE
    var z := hero.global_position.z
    var falling := hero.velocity.y <= 0.05
    var stood := -INF
    for i in range(parts.size()):
        var part: Array = parts[i]
        var on: bool = falling and z > part[0]-0.8 and z < part[1]+0.8 and feet >= part[2]-0.08
        var layer := BIT if on else 0
        if bodies[i].collision_layer != layer:
            bodies[i].collision_layer = layer
        if on and feet < part[2]+0.12:
            stood = maxf(stood, part[2])
    if hero.is_on_floor():
        standing_top = stood
    elif feet < standing_top-1.6:
        standing_top = -INF
    for perch: Array in perches:
        if is_instance_valid(perch[1]):
            perch[1].collision_layer = BIT if feet > perch[2]-0.4 else 0

func _archers(spots: Array) -> void:
    for z: float in spots:
        for part: Array in parts:
            if part[3] == "step" or z < part[0] or z > part[1]:
                continue
            var holder := Node3D.new() # Carries the view's offset; the archer keeps x = 0.
            holder.name = "Perch%d" % int(z)
            holder.position = Vector3(0 if side else TERRACE_X, 0, 0)
            add_child(holder)
            var archer := Enemy.new()
            archer.archetype = "archer"
            archer.name = "UpperArcher_%d" % int(z)
            archer.perched = true
            archer.position = Vector3(0, part[2]+Enemy.SOLE, z)
            archer.rotation.y = PI
            archer.collision_layer = 0
            var shape := CollisionShape3D.new()
            var capsule := CapsuleShape3D.new()
            capsule.height = 1.8
            capsule.radius = 0.55
            shape.shape = capsule
            archer.add_child(shape)
            holder.add_child(archer)
            perches.append([holder, archer, part[2]])
            break

# Two helpers beyond the ground ones, as a reason to climb.
func _loot(seed_value: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([seed_value, "upperloot"])
    var free := parts.filter(func(part): return part[3] != "step" and not perches.any(func(perch): return perch[2] == part[2] and perch[1].position.z > part[0] and perch[1].position.z < part[1]))
    var kinds := ["heal", "power", "shield", "haste"]
    var taken := []
    while taken.size() < 2 and not free.is_empty():
        var part: Array = free.pop_at(rng.randi_range(0, free.size()-1))
        var z: float = (part[0]+part[1])*0.5
        if taken.any(func(other): return absf(other-z) < 40.0):
            continue
        taken.append(z)
        var item: Area3D = Pickup.new()
        item.kind = kinds.pop_at(rng.randi_range(0, kinds.size()-1))
        item.upper = true
        item.name = "UpperPickup%d" % roundi(z)
        item.position = Vector3(0.0 if side else TERRACE_X, part[2]+Pickup.FLOAT, z)
        add_child(item)
        loot.append(item)

# Side view only: everything stands behind the route, so the hero below stays
# in front of it.
func _picture() -> void:
    var root := Node3D.new()
    root.name = "UpperPicture"
    add_child(root)
    for part: Array in parts:
        draw_part(root, part[0], part[1], part[2], part[3])

# The one place that decides what a platform looks like from the side.
func draw_part(root: Node3D, z0: float, z1: float, top: float, kind: String) -> void:
    var path := "res://assets/backgrounds/side_stage01/%s.webp" % PICTURES[kind]
    if ResourceLoader.exists(path):
        var height: float = 0.9 if kind == "walk" else (2.4 if kind == "tower" else top-game.side_ground_height((z0+z1)*0.5))
        var copies := maxi(1, roundi((z1-z0)/3.0))
        for i in range(copies):
            var card := Pit.card(root, PICTURES[kind], Vector3(BACK, top-height, lerpf(z0, z1, (i+0.5)/copies)), height)
            card.scale.z = (z1-z0)/copies/(card.mesh.get_aabb().size.z)
        return
    var ground: float = minf(game.side_ground_height(z0), game.side_ground_height(z1))
    var wall := _tool()
    var lines := _tool()
    if kind == "step":
        # A stone post carrying one slab.
        _stone(wall, z0+0.35, z1-0.35, top-0.2, ground-0.1, 1.1, 0.72, 0.42)
        _stone(wall, z0+0.15, z1-0.15, top-0.3, top-0.6, 1.0, 0.8, 0.6)
    else:
        # Piers far back carry the long runs.
        var span := z1-z0-(3.4 if kind == "tower" else 0.0)
        var count := maxi(1 if kind == "walk" else 0, roundi(span/4.0))
        for i in range(count):
            var at := z0+span*(i+0.5)/count
            _stone(wall, at-0.3, at+0.3, top-0.8, game.side_ground_height(at)-0.1, 2.45, 0.55, 0.36)
        if kind == "tower":
            # A watch tower under the far end: arrow slit, merlons behind the walk.
            var a := maxf(z0+0.15, z1-3.4)
            var b := z1-0.15
            _stone(wall, a, b, top-0.3, ground-0.1, 2.35, 0.72, 0.42)
            var mid := (a+b)*0.5
            _flat(lines, mid-0.09, mid+0.09, top-1.55, top-2.15, 2.33, Color(0.12,0.08,0.08,0.85))
            _stone(wall, mid-0.3, mid+0.3, top-1.38, top-1.55, 2.32, 0.95, 0.85)
            for i in range(3):
                var at := lerpf(a, b-0.6, i/2.0)
                _stone(wall, at, at+0.6, top+0.6, top-0.1, 2.3, 0.92, 0.7)
                _flat(lines, at, at+0.6, top+0.65, top+0.57, 2.28, Color(1.0,0.9,0.68,0.95))
        # The wall walk: a shallow frieze on corbels.
        _stone(wall, z0, z1, top-0.35, top-0.85, BACK+0.1, 0.78, 0.6)
        var corbels := maxi(2, roundi((z1-z0)/1.5)+1)
        for i in range(corbels):
            var at := lerpf(z0+0.3, z1-0.3, float(i)/(corbels-1))
            _stone(wall, at-0.2, at+0.2, top-0.85, top-1.1, BACK+0.12, 0.66, 0.54)
            _stone(wall, at-0.12, at+0.12, top-1.1, top-1.32, BACK+0.14, 0.52, 0.4)
    _flat(lines, z0, z1, top-0.85 if kind != "step" else top-0.6, top-1.05 if kind != "step" else top-0.78, BACK+0.09, Color(0.05,0.05,0.1,0.25))
    Pit._add(root, wall.commit(), Pit.material("wall", true), "UpperStone")
    # The walkable face: light cap stones with a bright, clean edge.
    var caps := _tool()
    var corners := []
    for pick in [[z0,0.0],[z1,0.0],[z1,1.0],[z0,1.0]]:
        corners.append([Vector3(BACK, top+0.04-pick[1]*0.55, pick[0]), Vector2(pick[0]/Pit.SPAN, pick[1]*0.72), 1.08])
    Pit._quad(caps, corners)
    Pit._add(root, caps.commit(), Pit.material("caps", true), "UpperCap")
    _flat(lines, z0-0.03, z1+0.03, top+0.07, top-0.03, BACK-0.02, Color(1.0,0.93,0.74,1.0))
    for z: float in [z0, z1]:
        _flat(lines, z-0.04, z+0.04, top+0.07, top-0.55, BACK-0.03, Color(0.16,0.11,0.1,0.85))
    Pit._add(root, lines.commit(), Pit.dusk(), "UpperEdge")

static func _tool() -> SurfaceTool:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    return tool

# A wall of brick from `top` down to `bottom`, shaded from one to the other.
static func _stone(tool: SurfaceTool, z0: float, z1: float, top: float, bottom: float, x: float, lit: float, dark: float) -> void:
    if top <= bottom:
        return
    var corners := []
    for pick in [[z0,top,lit],[z1,top,lit],[z1,bottom,dark],[z0,bottom,dark]]:
        corners.append([Vector3(x, pick[1], pick[0]), Vector2(pick[0]/Pit.WALL_SPAN, (0.7-pick[1])/Pit.WALL_REPEAT), pick[2]])
    Pit._quad(tool, corners)

static func _flat(tool: SurfaceTool, z0: float, z1: float, top: float, bottom: float, x: float, color: Color) -> void:
    var spots := [Vector3(x,top,z0), Vector3(x,top,z1), Vector3(x,bottom,z1), Vector3(x,bottom,z0)]
    for i in [0,1,2,0,2,3]:
        tool.set_color(color)
        tool.add_vertex(spots[i])
