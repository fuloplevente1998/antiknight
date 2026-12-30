extends "res://tests/upper_way_smoke.gd"
# The rules of the second route on stages 2-10, as upper_way_smoke has them for
# stage one.

func _verify() -> void:
    var far := 0.0
    for number in range(2, 11):
        for level in range(3):
            var reach := _rules(level, number, 150)
            if reach < 0.0: return
            far = maxf(far, reach)
    print("UPPER_WORLDS_SMOKE_OK: stages 2-10, 150 courses on each difficulty, a way up within %.0f m of every flag" % far)
    quit(0)
