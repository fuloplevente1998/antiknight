extends SkeletonModifier3D
# Walking and running that never skates: while a foot is down it moves back
# exactly as fast as the body moves on. The clip keeps the arms, cape and
# weapon; this layer places the feet, bobs the hips and leans the chest.
# Works for the hero rig (thigh.L, no foot bone) and the guard rig (thigh_l).
const LEGS := [["thigh.L","shin.L",""], ["thigh.R","shin.R",""]]
const LEGS_V2 := [["thigh_l","shin_l","foot_l"], ["thigh_r","shin_r","foot_r"]]
const FACING := Vector3.FORWARD # Every rig is authored facing -Z.
const RUN_AT := 5.0 # Metres per second at which the walk has become a run.

var speed := 0.0
var heading := FACING # Direction of travel in skeleton space.
var slope := 0.0 # Rise of the ground per metre along the heading.
var phase := 0.0
var weight := 0.0
var push := 0.0 # Smoothed acceleration, leans the chest into start and stop.
var dip := 0.0 # Knees give way after a landing.
var _dip_speed := 0.0
var _walking := false
var _was_airborne := false
var _fall := 0.0
var _legs := []
var _hips := -1
var _chest := -1
var _head := -1
var _size := 1.0 # Leg length against the hero's.
var _clip_shift := 0.0
# The blow: a short wind-up, one long sweep of the blade, a held finish.
const BLOW := 0.38
const WIND_UP := 0.045
const SWEPT := 0.17
const BLADE_GROWTH := 0.65 # The blade stretches while it cuts, so the reach reads.
var blow := -1.0 # Seconds into the blow, negative at rest.
var _blow_side := Vector3.UP # The sweep runs from here over the front.
var _blow_front := FACING
var _arm := []
var _blade: Node3D

# Adds the layer to a model; null when its bones do not match.
static func attach(model: Node3D, animation: AnimationPlayer, clip: String) -> SkeletonModifier3D:
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton == null:
        return null
    var layer: SkeletonModifier3D = load("res://scripts/stride.gd").new()
    layer.name = "Stride"
    if not layer._bind(skeleton):
        layer.free()
        return null
    skeleton.add_child(layer)
    layer._match_clip(skeleton, animation, clip)
    return layer

func _bind(skeleton: Skeleton3D) -> bool:
    for names: Array in (LEGS if skeleton.find_bone("thigh.L") >= 0 else LEGS_V2):
        var thigh := skeleton.find_bone(names[0])
        var shin := skeleton.find_bone(names[1])
        if thigh < 0 or shin < 0:
            return false
        var foot := skeleton.find_bone(names[2]) if names[2] != "" else -1
        var hip_at := skeleton.get_bone_global_rest(thigh).origin
        var knee_at := skeleton.get_bone_global_rest(shin).origin
        # Without a foot bone the boot belongs to the shin: its sole is the end.
        var end_at := skeleton.get_bone_global_rest(foot).origin if foot >= 0 else Vector3(knee_at.x, 0.0, knee_at.z)
        _legs.append({"thigh": thigh, "shin": shin, "foot": foot, "x": end_at.x, "sole": end_at.y,
            "end": skeleton.get_bone_global_rest(shin).affine_inverse()*end_at})
        _size = (hip_at.distance_to(knee_at)+knee_at.distance_to(end_at))/0.63
    _hips = skeleton.find_bone("pelvis") if skeleton.find_bone("pelvis") >= 0 else skeleton.find_bone("hips")
    _chest = skeleton.find_bone("chest") if skeleton.find_bone("chest") >= 0 else skeleton.find_bone("torso")
    _head = skeleton.find_bone("head")
    if skeleton.find_bone("upper_arm.R") >= 0 and skeleton.find_bone("hand.R") >= 0:
        _arm = [skeleton.find_bone("upper_arm.R"), skeleton.find_bone("forearm.R"), skeleton.find_bone("hand.R")]
    return _hips >= 0 and _chest >= 0

# Finds where in the clip the left foot reaches forward, so the arms of the
# clip swing against the placed legs.
func _match_clip(skeleton: Skeleton3D, animation: AnimationPlayer, clip: String) -> void:
    if animation == null or not animation.has_animation(clip):
        return
    var track := -1
    var anim := animation.get_animation(clip)
    var thigh: int = _legs[0]["thigh"]
    for i in range(anim.get_track_count()):
        if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D and str(anim.track_get_path(i)).ends_with(":"+skeleton.get_bone_name(thigh)):
            track = i
    if track < 0:
        return
    var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(thigh)).basis
    var down := skeleton.get_bone_rest(_legs[0]["shin"]).origin
    var best := -INF
    for i in range(24):
        var reach := (parent*(Basis(anim.rotation_track_interpolate(track, anim.length*i/24.0))*down)).dot(FACING)
        if reach > best:
            best = reach
            _clip_shift = i/24.0

func _run() -> float:
    return clampf(inverse_lerp(1.6, RUN_AT, speed/_size), 0.0, 1.0)

func _sweep() -> float:
    return lerpf(0.3, 0.68, clampf(speed/_size/4.0, 0.0, 1.0))*_size

func _duty() -> float:
    return lerpf(0.6, 0.31, _run())

# Steps in pairs per second at the present speed.
func cadence() -> float:
    return speed*_duty()/_sweep()

func clip_time(length: float) -> float:
    return fposmod(phase+_clip_shift, 1.0)*length

# A chop from overhead for the 2D camera, a slanted cut across for the 3D one.
func strike(upright: bool, blade: Node3D) -> void:
    if _arm.is_empty():
        return
    blow = 0.0
    _blade = blade
    _blow_front = FACING if upright else (FACING+Vector3.UP*0.4).normalized()
    _blow_side = Vector3.UP if upright else Vector3(-0.9, 0.45, 0.0).normalized()

# Where the blade points, as an angle from straight ahead towards _blow_side.
static func blow_angle(at: float) -> float:
    if at < WIND_UP:
        return lerpf(1.5, 2.3, at/WIND_UP)
    return lerpf(2.3, -0.45, smoothstep(0.0, 1.0, minf(1.0, (at-WIND_UP)/(SWEPT-WIND_UP))))

# Called once per physics step with the body's own velocity.
func drive(velocity: Vector3, body: Node3D, grounded: bool, floor_normal: Vector3, delta: float) -> void:
    var flat := Vector3(velocity.x, 0.0, velocity.z)
    var scale_now := maxf(0.01, body.global_transform.basis.get_scale().y)
    var pace := flat.length()/scale_now
    push = lerpf(push, clampf((pace-speed)/maxf(delta, 0.001)/24.0, -1.0, 1.0), minf(1.0, delta*10.0))
    speed = pace
    _walking = grounded and speed > 0.2
    if speed > 0.2:
        heading = (get_skeleton().global_transform.basis.inverse()*flat).normalized()
        heading.y = 0.0
        heading = heading.normalized()
        slope = -floor_normal.dot(flat.normalized())/maxf(0.3, floor_normal.y) if grounded else 0.0
    if grounded and _was_airborne:
        _dip_speed = -clampf(_fall*0.16, 0.0, 1.5)
    if not grounded:
        _fall = maxf(0.0, -velocity.y)
    _was_airborne = not grounded

func _process_modification_with_delta(delta: float) -> void:
    var skeleton := get_skeleton()
    if skeleton == null or _legs.is_empty():
        return
    weight = move_toward(weight, 1.0 if _walking else 0.0, delta*8.0)
    # A stiff, well damped spring for the knees.
    _dip_speed += (-dip*260.0-_dip_speed*24.0)*minf(delta, 0.03)
    dip = clampf(dip+_dip_speed*minf(delta, 0.03), -0.16, 0.05)
    if blow >= 0.0:
        blow += delta
        if blow >= BLOW:
            blow = -1.0
        if is_instance_valid(_blade):
            _blade.scale = Vector3.ONE*(1.0+BLADE_GROWTH*_force())
    if weight <= 0.0 and absf(dip) < 0.002 and blow < 0.0:
        return
    phase = fposmod(phase+cadence()*delta, 1.0)
    var run := _run()
    var ends := []
    for leg: Dictionary in _legs:
        ends.append(skeleton.get_bone_global_pose(leg["shin"])*leg["end"])
    var hips := skeleton.get_bone_global_pose(_hips)
    var bob := -cos(TAU*2.0*(phase-_duty()*0.5))*lerpf(-0.014, 0.045, run)-lerpf(0.015, 0.05, run)
    hips.origin.y += (dip+bob*weight)*_size
    # The blow is thrown with the whole body: hips forward, a long front step.
    var force := _force()
    var cut := clampf((blow-WIND_UP)/(SWEPT-WIND_UP), 0.0, 1.0) if blow >= 0.0 else 0.0
    var lunge := force*lerpf(-0.25, 1.0, smoothstep(0.0, 0.7, cut))
    hips.origin += (FACING*0.24*lunge+Vector3.DOWN*0.07*maxf(0.0, lunge))*_size
    skeleton.set_bone_global_pose(_hips, hips)
    var across := Vector3.UP.cross(heading)
    var lean := (lerpf(0.03, 0.2, run)+push*0.16)*weight
    _turn(skeleton, _chest, Quaternion(Vector3.UP, sin(TAU*phase)*lerpf(0.05, 0.16, run)*weight)*Quaternion(across, lean-dip*1.2))
    if _head >= 0:
        _turn(skeleton, _head, Quaternion(across, -lean*0.7))
    if force > 0.0:
        var round_up := absf(_blow_side.x)
        _turn(skeleton, _chest, Quaternion(Vector3.UP.cross(FACING), 0.3*lunge)*Quaternion(Vector3.UP, lerpf(0.35, -0.55, cut)*force*lerpf(0.35, 1.0, round_up)*-1.0))
        _swing_arm(skeleton, force)
    for i in range(2):
        var stand := FACING*(0.4 if i == 0 else -0.22)*maxf(0.0, lunge)*_size
        var target: Vector3 = (ends[i]+stand).lerp(_foot(_legs[i], fposmod(phase+0.5*i, 1.0), run), weight)
        _reach(skeleton, _legs[i], target)

# Where a foot belongs at a moment of its cycle; it lands at zero.
func _foot(leg: Dictionary, at: float, run: float) -> Vector3:
    var sweep := _sweep()
    var duty := _duty()
    var ahead := 0.0
    var lift := 0.0
    if at < duty:
        ahead = 0.5-at/duty
        lift = maxf(0.0, -ahead-0.2)*0.16*_size # The heel leaves the ground first.
    else:
        var swing := (at-duty)/(1.0-duty)
        ahead = -0.5+smoothstep(0.0, 1.0, swing)
        lift = (sin(PI*pow(swing, 0.75))*lerpf(0.09, 0.27, run)+0.048*(1.0-swing))*_size
    ahead = (ahead-0.06*run)*sweep
    return Vector3(leg["x"]*lerpf(0.9, 0.65, run), leg["sole"]+lift+ahead*slope, 0.0)+heading*ahead

# How much of the blow's own pose shows over the clip.
func _force() -> float:
    if blow < 0.0:
        return 0.0
    return smoothstep(0.0, WIND_UP, blow)*(1.0-smoothstep(BLOW-0.12, BLOW, blow))

func _swing_arm(skeleton: Skeleton3D, force: float) -> void:
    var angle := blow_angle(blow)
    var shoulder := skeleton.get_bone_global_pose(_arm[0]).origin
    var hand := skeleton.get_bone_global_pose(_arm[2])
    var bend := angle*0.72
    var at := shoulder+(_blow_front*cos(bend)+_blow_side*sin(bend))*0.5*_size
    _limb(skeleton, _arm[0], _arm[1], skeleton.get_bone_rest(_arm[2]).origin, hand.origin.lerp(at, force), (Vector3.DOWN-FACING*0.5).normalized())
    # The blade runs against the hand's Y axis, its edge leads the sweep.
    var blade := _blow_front*cos(angle)+_blow_side*sin(angle)
    var edge := _blow_front*sin(angle)-_blow_side*cos(angle)
    var grip := Basis(edge, -blade, edge.cross(-blade)).orthonormalized()
    hand = skeleton.get_bone_global_pose(_arm[2])
    hand.basis = Basis(hand.basis.get_rotation_quaternion().slerp(grip.get_rotation_quaternion(), force))
    skeleton.set_bone_global_pose(_arm[2], hand)

static func _turn(skeleton: Skeleton3D, bone: int, by: Quaternion) -> void:
    var pose := skeleton.get_bone_global_pose(bone)
    pose.basis = Basis(by)*pose.basis
    skeleton.set_bone_global_pose(bone, pose)

static func _reach(skeleton: Skeleton3D, leg: Dictionary, target: Vector3) -> void:
    # The boot of the guard rig keeps the tilt its clip gave it.
    var foot := skeleton.get_bone_global_pose(leg["foot"]).basis if leg["foot"] >= 0 else Basis.IDENTITY
    _limb(skeleton, leg["thigh"], leg["shin"], leg["end"], target, FACING)
    if leg["foot"] >= 0:
        var pose := skeleton.get_bone_global_pose(leg["foot"])
        pose.basis = foot
        skeleton.set_bone_global_pose(leg["foot"], pose)

# Two-bone reach: the joint between always bends towards `joint_to`.
static func _limb(skeleton: Skeleton3D, first: int, second: int, tip: Vector3, target: Vector3, joint_to: Vector3) -> void:
    var root := skeleton.get_bone_global_pose(first).origin
    var joint := skeleton.get_bone_global_pose(second)
    var end: Vector3 = joint*tip
    var upper := root.distance_to(joint.origin)
    var lower := joint.origin.distance_to(end)
    var away := target-root
    var length := clampf(away.length(), absf(upper-lower)+0.02, upper+lower-0.004)
    var line := away.normalized()
    var bend := (joint_to-line*joint_to.dot(line)).normalized()
    var cosine := clampf((upper*upper+length*length-lower*lower)/(2.0*upper*length), -1.0, 1.0)
    var joint_at := root+line*upper*cosine+bend*upper*sqrt(1.0-cosine*cosine)
    _turn(skeleton, first, Quaternion((joint.origin-root).normalized(), (joint_at-root).normalized()))
    joint = skeleton.get_bone_global_pose(second)
    end = joint*tip
    _turn(skeleton, second, Quaternion((end-joint.origin).normalized(), (root+line*length-joint.origin).normalized()))
