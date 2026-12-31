extends "res://tests/upper_way_smoke.gd"
# The rules of the second route on stages 2-15, as upper_way_smoke has them for
# stage one. Stage numbers as arguments check only those, so parts run side by side.

func _verify() -> void:
    var far := 0.0
    var numbers := []
    for word in OS.get_cmdline_user_args():
        numbers.append(int(word))
    if numbers.is_empty():
        numbers = range(2, 16)
    for number in numbers:
        for level in range(3):
            var reach := _rules(level, number, 150)
            if reach < 0.0: return
            far = maxf(far, reach)
    print("UPPER_WORLDS_SMOKE_OK: stages %s, 150 courses on each difficulty, a way up within %.0f m of every flag" % [numbers, far])
    quit(0)
