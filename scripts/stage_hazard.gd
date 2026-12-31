extends Area3D

const Art = preload("res://scripts/art.gd")
const Paint = preload("res://scripts/side_paint.gd")
const WorldPaint = preload("res://scripts/side_world_paint.gd")
const Scene3D = preload("res://scripts/side_world_scene3d.gd")
# Gameplay-kit trap models (KIT_MATRIX): ground-pivot GLBs, base at Y=0.
const TRAP_SPIKES = preload("res://assets/models/snare_spikes.glb")
const TRAP_SAW = preload("res://assets/models/snare_saw.glb")
const TRAP_FIRE = preload("res://assets/models/trap_fire.glb")
const STONY := ["Limestone", "Gold"] # Parts of the models that belong to the ground.
const SOCKET := 0.25 # Upper edge of the fire racks' plates in the model.
const SAW_PITCH := 1.35 # Metres of the way one blade guards.
const SAW_SUNK := 0.34 # The lower part of a blade turns below the walkway.
var kind := "spikes"
var damage := 18
var period := 3.5
var phase := 0.0
var travel := 0.0
var along := false # A saw on a rail along the course (stages 2-10).
var dimensions := Vector3(4.5, 0.7, 1.5)
var elapsed := 0.0
var hit_delay := 0.0
var origin := Vector3.ZERO
var active := false
var material: StandardMaterial3D
var visual: Node3D
# Phased parts: the spikes rise out of the ground, the fire flames grow
# from the manifold top; the saw blades spin instead.
var rise: Node3D
var painted_spikes: Node3D # Stage one's 2D picture of the same rack.
var painted_blade: Node3D
var painted_fire: Node3D
var painted_rail: Node3D
var flames: Node3D
var firelight: ShaderMaterial # Glow of the flames on the walkway, 3D view only.
var pad: MeshInstance3D
var slot: MeshInstance3D
var blade: Node3D

func _ready() -> void:
    add_to_group("hazards")
    origin = position
    collision_layer = 0
    collision_mask = 1
    var shape := BoxShape3D.new()
    shape.size = dimensions
    var collision := CollisionShape3D.new()
    collision.shape = shape
    add_child(collision)
    material = Art.material(Color("#efbd64"))
    material.emission_enabled = true
    visual = Node3D.new()
    visual.name = "Visual"
    add_child(visual)
    # Kit models stand on the ground plane; the hazard origin is the
    # collision-box centre, so the model base sits at the box bottom.
    var base_y := -dimensions.y * 0.5
    if kind == "saw":
        # Upright blades side by side reach out of a slot in the ground.
        blade = Node3D.new()
        blade.name = "SawBlades"
        blade.position.y = base_y + SAW_SUNK
        visual.add_child(blade)
        var count := maxi(1, int(round(dimensions.x / SAW_PITCH)))
        for i in range(count):
            var disc := _model(TRAP_SAW)
            disc.position = Vector3((i - (count - 1) * 0.5) * dimensions.x / count, 0, 0.16 * (i % 2 * 2 - 1) if count > 1 else 0.0)
            disc.rotation.z = i * 0.7
            blade.add_child(disc)
    elif kind == "fire":
        # One manifold module is 1.5 m wide; tile it across the hazard
        # footprint and squeeze the rack to fit exactly.
        var rack := Node3D.new()
        rack.name = "FireRack"
        visual.add_child(rack)
        var count := maxi(1, int(round(dimensions.x / 1.5)))
        rack.scale.x = dimensions.x / (count * 1.5)
        flames = Node3D.new()
        flames.name = "Flames"
        flames.position = Vector3(0, base_y + 0.385, 0)
        rack.add_child(flames)
        var flame_height := maxf(0.6, dimensions.y - 0.5)
        for i in range(count):
            var cx := (i - (count - 1) * 0.5) * 1.5
            var base := _model(TRAP_FIRE)
            base.position = Vector3(cx, base_y, 0)
            rack.add_child(base)
            # The kit leaves the flame to the game: cone tongues at the
            # matrix flame origins (local X -0.44 / 0 / +0.44, manifold
            # top), coloured by the shared phase material.
            for off in [-0.44, 0.0, 0.44]:
                Art.cylinder(flames, 0.17, flame_height, Vector3(cx + off, flame_height * 0.5, 0), material, true)
    else:
        # Spike modules are 1x1 m; tile them over the footprint and
        # squeeze the rack so the field matches the collision box.
        rise = Node3D.new()
        rise.name = "SpikeRack"
        rise.position = Vector3(0, base_y, 0)
        visual.add_child(rise)
        var count_x := maxi(1, int(round(dimensions.x)))
        var count_z := maxi(1, int(round(dimensions.z)))
        rise.scale.x = dimensions.x / count_x
        rise.scale.z = dimensions.z / count_z
        for i in range(count_x):
            for j in range(count_z):
                var module := _model(TRAP_SPIKES)
                module.position = Vector3(i - (count_x - 1) * 0.5, 0, j - (count_z - 1) * 0.5)
                module.rotation.y = PI * ((i + j) % 2)
                module.scale.y = dimensions.y / 0.7
                rise.add_child(module)
    # A permanent pad shows the footprint even during the inactive phase.
    pad = Art.box(self, Vector3(dimensions.x, 0.09, dimensions.z), Vector3(0, -dimensions.y * 0.5, 0), Art.material(Color("#76593d")))
    if kind != "fire":
        # The dark slot the steel comes out of.
        slot = Art.box(self, Vector3(dimensions.x - 0.24, 0.02, dimensions.z - 0.3), Vector3(0, base_y + 0.04, 0), Art.material(Color("#2b2320")))
    _update_phase()

# The side view swaps the models for a painted rack: blades behind an iron pad.
func paint_side_view() -> void:
    for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
        mesh.layers = 2
    _stone_frame()
    if flames != null:
        # The 3D view burns with the same painted flames as the side view.
        for cone: Node3D in flames.get_children():
            cone.visible = false
        _blaze()
        _fire_glow()
    var ground := -dimensions.y*0.5
    if kind == "saw":
        # The blade turns behind its rail; the rail itself never moves.
        painted_blade = Node3D.new()
        painted_blade.position = Vector3(0.95, ground+0.3, 0)
        add_child(painted_blade)
        WorldPaint.card(painted_blade, "common/saw", Vector3(0,-0.75,0), 1.5)
        painted_rail = WorldPaint.card(self, "common/rail", Vector3(0.9, 0, 0), 1.0)
        var size: Vector3 = painted_rail.get_aabb().size
        painted_rail.scale = Vector3.ONE*(4.4/size.z)
        painted_rail.scale.y *= 0.5 # A low kerb, not a wall before the blade.
        painted_rail.position.y = ground-0.06
        _stone_rim(painted_rail)
        return
    if kind == "fire":
        painted_fire = WorldPaint.fire(self, Vector3(0.95, ground+0.05, 0), 2.6, fposmod(phase, 1.0))
        var grate := WorldPaint.card(self, "common/grate", Vector3(0.9, 0, 0), 1.0)
        grate.scale = Vector3.ONE*(2.0/grate.get_aabb().size.z)
        grate.scale.y *= 0.6
        grate.position.y = ground-0.06
        _stone_rim(grate)
        return
    painted_spikes = Paint.card(self, "spikes", Vector3(0.95, _painted_y(0.12), 0), Paint.SPIKES.x)
    _stone_rim(Paint.card(self, "spike_pad", Vector3(0.9, _painted_y(1.0), 0), Paint.SPIKES.y))

# Two rows of tongues across the way, their glow in the air and sparks.
func _blaze() -> void:
    var tools := {}
    for id: String in ["blaze", "halo", "spark"]:
        tools[id] = SurfaceTool.new()
        tools[id].begin(Mesh.PRIMITIVE_TRIANGLES)
    var step := dimensions.x*0.21
    for i in range(9):
        var back := i > 4
        var at := Vector3((i-2 if not back else i-6.5)*step, -0.12, 0.35 if back else -0.3)
        Scene3D.blaze(tools["blaze"], at, 2.75 if back else [1.9,2.4,2.1,2.5,1.8][i], phase+i*0.27)
    Scene3D.halo(tools["halo"], Vector3(0, 1.2, 0.6), 3.4, 0.55)
    for i in range(3):
        Scene3D.sparks(tools["spark"], Vector3((i-1)*step*1.4, 0.3, 0), Vector2(2.4, 1.2), 5, phase+i*0.31)
    for id: String in tools:
        var mesh := MeshInstance3D.new()
        mesh.name = "Blaze_"+id
        mesh.mesh = tools[id].commit()
        mesh.material_override = Scene3D.fire_look(id)
        mesh.layers = 2
        mesh.extra_cull_margin = 3.0
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        flames.add_child(mesh)

# The flames light the stones around them; no lamp node is needed for it.
func _fire_glow() -> void:
    firelight = ShaderMaterial.new()
    firelight.shader = preload("res://assets/materials/painted_pool.gdshader")
    firelight.render_priority = 1
    firelight.set_shader_parameter("paint", WorldPaint.texture("wall"))
    var span := _wall_size()
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for pick: Array in [[-1,-1],[-1,1],[1,1],[-1,-1],[1,1],[1,-1]]:
        var at := Vector3(2.7*pick[0], 0, 4.8*pick[1])
        tool.set_color(Color(3.2,0.9,0.2,fposmod(phase, 1.0)))
        tool.set_uv(Vector2(pick[0]*0.6, pick[1]))
        tool.set_uv2(Vector2((position.z+at.z)/span.x, at.x/span.y))
        tool.add_vertex(at)
    var glow := MeshInstance3D.new()
    glow.mesh = tool.commit()
    glow.material_override = firelight
    glow.position.y = -dimensions.y*0.5+0.1
    glow.layers = 2
    glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(glow)

# Bed and trim of the models are laid of the stones of the walkway around
# them; the steel of spikes and blades keeps its colour.
func _stone_frame() -> void:
    var world: Dictionary = WorldPaint.world
    var frame := ShaderMaterial.new()
    frame.shader = preload("res://assets/materials/painted_frame.gdshader")
    frame.set_shader_parameter("paint", WorldPaint.texture("wall"))
    frame.set_shader_parameter("size", _wall_size())
    var air: Array = world["air"]
    preload("res://scripts/side_world_light.gd").apply(frame, WorldPaint.stage, Color(air[0], air[1], air[2]).lightened(0.12))
    frame.set_shader_parameter("rides", kind == "saw")
    if WorldPaint.stage == 1: # As the walkway itself, see side_world_scene3d.gd.
        frame.set_shader_parameter("wash", Color(0.9,0.93,1.0))
        frame.set_shader_parameter("gain", 0.84)
    pad.material_override = frame
    if slot != null:
        var dark: ShaderMaterial = frame.duplicate()
        dark.set_shader_parameter("gain", 0.3)
        slot.material_override = dark
    # The plates and sockets the steel stands in get a coat of the same stone.
    var coat: ShaderMaterial = frame.duplicate()
    coat.set_shader_parameter("below", SOCKET)
    for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
        for i in range(mesh.mesh.get_surface_count()):
            var own := mesh.mesh.surface_get_material(i)
            if own == null:
                continue
            if own.resource_name in STONY:
                mesh.set_surface_override_material(i, frame)
            elif own.resource_name == "Steel":
                var steel: Material = own.duplicate()
                steel.next_pass = coat
                mesh.set_surface_override_material(i, steel)

func _stone_rim(card: MeshInstance3D) -> void:
    var rim := ShaderMaterial.new()
    rim.shader = preload("res://assets/materials/painted_rim.gdshader")
    var picture: Texture2D = card.material_override.albedo_texture
    rim.set_shader_parameter("paint", picture)
    rim.set_shader_parameter("wall", WorldPaint.texture("wall"))
    rim.set_shader_parameter("size", _wall_size())
    card.material_override = rim

func _wall_size() -> Vector2:
    return Vector2(WorldPaint.world.get("wall_span", WorldPaint.world["span"]), WorldPaint.world.get("wall_repeat", WorldPaint.WALL_REPEAT))

func _painted_y(target: float) -> float:
    return -dimensions.y*0.5-0.12-(1.0-target)*0.62

func _model(scene: PackedScene) -> Node3D:
    var node := scene.instantiate() as Node3D
    if node != null:
        node.set_meta("model_path", scene.resource_path)
    return node

func _physics_process(delta: float) -> void:
    elapsed += delta
    hit_delay = maxf(0.0, hit_delay - delta)
    _update_phase()
    if kind == "saw":
        var swing := sin(elapsed * TAU / period + phase) * travel
        if along:
            position.z = origin.z + swing
            if painted_rail != null:
                painted_rail.position.z = -swing
                painted_blade.rotation.x += delta * 6.0
        else:
            position.x = origin.x + swing
        if blade != null:
            for disc: Node3D in blade.get_children():
                disc.rotation.z -= delta * 7.0
    if get_parent().get("side_view") == true:
        position.x = 0.0
    if active and hit_delay <= 0.0:
        for body in get_overlapping_bodies():
            if body.is_in_group("player") and not bool(body.get("dead")):
                body.call("take_trap_damage", damage)
                hit_delay = 0.9
                break

func _update_phase() -> void:
    var cycle := fposmod(elapsed + phase, period) / period
    active = kind == "saw" or (cycle >= 0.5 and cycle < 0.87)
    var warning := cycle >= 0.34 and cycle < 0.5
    material.albedo_color = Color("#ff632e") if active else (Color("#ffc95e") if warning else Color("#637581"))
    material.emission = material.albedo_color * (0.65 if active else 0.12)
    var target := 1.0 if active else (0.5 if warning else 0.12)
    if rise != null:
        # Hidden in the ground, then the points as a warning, then all of it.
        rise.position.y = lerpf(rise.position.y, -dimensions.y * (0.5 + 1.0 - target), 0.45)
    if painted_spikes != null:
        # Retracted blades wait below the walkway, hidden by its painted face.
        painted_spikes.position.y = lerpf(painted_spikes.position.y, _painted_y(target), 0.45)
    if flames != null:
        flames.scale.y = target
    if firelight != null:
        firelight.set_shader_parameter("power", target)
    if painted_fire != null:
        # Embers, then a warning lick, then the full column.
        var reach := 1.0 if active else (0.38 if warning else 0.12)
        painted_fire.scale.y = lerpf(painted_fire.scale.y, reach, 0.3)
        painted_fire.scale.z = lerpf(0.55, 1.0, painted_fire.scale.y)
