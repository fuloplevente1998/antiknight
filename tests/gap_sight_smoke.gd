extends SceneTree
# No gap hides behind a hill: on every shuffled course the view from behind the
# running hero reaches well into each gap a second and a half before its edge.

const First = preload("res://scripts/side_course.gd")
const Course = preload("res://scripts/side_world_course.gd")
const Rig = preload("res://scripts/camera_rig.gd")
const SEEDS := 40
const AHEAD := 6.75 # A second and a half of running.
const DEEP := 0.5 # Metres of the far wall that must show.
const RUN := 6.0 # After less ground than this the hero comes flying in anyway.

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var seen := 0
    for number in range(1,16):
        for level in range(3):
            for value in range(SEEDS):
                var course: Dictionary = First.compose(value,level) if number==1 else Course.compose(number,value,level)
                for gap: Vector2 in course["gaps"]:
                    if not course["terrain"].any(func(part): return part[0]<gap.x-0.01 and part[1]>gap.x-0.01): continue
                    if course["gaps"].any(func(other: Vector2): return other.y<=gap.x and other.y>gap.x-RUN): continue
                    seen += 1
                    var depth := _depth(course,gap)
                    if depth<DEEP:
                        push_error("Hidden gap: stage %d level %d seed %d at %s, %.2f m deep, %s" % [number,level,value,gap,depth,course["order"]])
                        quit(1)
                        return
    if seen<5000:
        push_error("Too few gaps looked at: %d" % seen)
        quit(1)
        return
    print("GAP_SIGHT_SMOKE_OK: %d gaps" % seen)
    quit(0)

# How far below its rim the far wall is seen from behind the hero.
func _depth(course: Dictionary, gap: Vector2) -> float:
    var hero := gap.x-AHEAD
    var eye := Vector2(hero+Rig.TRAIL.z-0.9, Course.height_at(course,hero)+0.9+Rig.TRAIL.y+Rig.PEEK*smoothstep(Rig.PEEK_FROM,Rig.PEEK_FULL,AHEAD))
    var steepest := -INF
    var z := eye.x+0.5
    while z<gap.x:
        steepest = maxf(steepest,(Course.height_at(course,z)-eye.y)/(z-eye.x))
        z += 0.25
    steepest = maxf(steepest,(Course.height_at(course,gap.x-0.001)-eye.y)/(gap.x-eye.x))
    return Course.height_at(course,gap.y+0.001)-(eye.y+steepest*(gap.y-eye.x))
