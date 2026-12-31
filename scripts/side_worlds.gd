extends RefCounted
# What sets stages 2-10 apart in the side view: length, piece mix, traps,
# encounters and dressing. The shapes themselves are in side_world_course.gd.

# end and mix (pieces of each group, in random order) describe the easy mode.
# foes: the easy crowd, met at random places; harder modes go on through extra
# and then start the list again.
const WORLDS := {
    2: {"end":342.0, "liquid":true,
        "mix":{"hole":2,"ferry":1,"step":1,"hill":1,"block":2,"trap":2}, "traps":["spikes"],
        "foes":["guard","scout","guard","scout","guard","archer"], "extra":["scout","archer"],
        "flames":{}},
    3: {"end":394.0,
        "mix":{"hole":1,"island":2,"step":2,"ferry":1,"hill":1,"block":1,"trap":2}, "traps":["spikes"],
        "foes":["guard","scout","archer","guard","scout","archer","guard"], "extra":["scout","brute"],
        "flames":{"tuztal":0.75}},
    4: {"end":384.0, "liquid":true,
        "mix":{"hole":2,"ferry":2,"step":1,"hill":2,"block":1,"trap":2}, "traps":["spikes","saw"],
        "foes":["guard","archer","guard","scout","brute","guard","archer"], "extra":["scout","brute"],
        "flames":{"tuztal":0.75}},
    5: {"end":412.0, "liquid":true,
        "mix":{"hole":2,"island":1,"ferry":1,"step":1,"hill":1,"block":2,"trap":3}, "traps":["fire","saw"],
        "foes":["brute","guard","archer","brute","scout","guard","archer","brute"], "extra":["archer","brute"],
        "flames":{"tuzkosar":0.8}},
    6: {"end":410.0, "liquid":true,
        "mix":{"hole":2,"ferry":2,"step":1,"hill":2,"block":1,"trap":3}, "traps":["saw","spikes"],
        "foes":["scout","guard","scout","archer","guard","brute","scout","archer"], "extra":["scout","brute"],
        "flames":{}},
    7: {"end":448.0,
        "mix":{"hole":2,"island":1,"ferry":1,"step":2,"hill":1,"block":2,"trap":3}, "traps":["spikes","fire"],
        "foes":["guard","brute","archer","scout","guard","brute","archer","guard","scout"], "extra":["archer","brute"],
        "flames":{}},
    8: {"end":466.0,
        "mix":{"hole":1,"island":2,"ferry":3,"step":2,"hill":1,"block":1,"trap":2}, "traps":["spikes","saw"],
        "foes":["archer","scout","guard","archer","brute","scout","guard","archer","brute"], "extra":["scout","brute"],
        "flames":{"tuztal":0.75}},
    9: {"end":488.0,
        "mix":{"hole":2,"island":1,"ferry":2,"step":2,"hill":2,"block":1,"trap":3}, "traps":["saw","spikes","fire"],
        "foes":["guard","archer","brute","scout","guard","archer","brute","scout","guard","brute"], "extra":["archer","brute"],
        "flames":{"tuztal":0.75}},
    10: {"end":498.0, "liquid":true,
        "mix":{"hole":2,"island":1,"ferry":2,"step":2,"hill":1,"block":2,"trap":3}, "traps":["fire","saw","spikes"],
        "foes":["guard","archer","brute","scout","guard","archer","brute","guard","brute"], "extra":["archer","brute"],
        "flames":{}},
    11: {"end":506.0, "liquid":true,
        "mix":{"hole":2,"island":1,"ferry":3,"step":2,"hill":1,"block":1,"trap":3}, "traps":["spikes","saw","fire"],
        "foes":["guard","archer","scout","brute","guard","archer","scout","brute","guard"], "extra":["archer","brute"],
        "flames":{}},
    12: {"end":514.0, "liquid":true,
        "mix":{"hole":2,"island":1,"ferry":2,"step":2,"hill":3,"block":1,"trap":2}, "traps":["saw","spikes","fire"],
        "foes":["scout","guard","archer","brute","scout","guard","archer","brute","scout"], "extra":["archer","brute"],
        "flames":{}},
    13: {"end":522.0, "liquid":true,
        "mix":{"hole":3,"island":1,"ferry":2,"step":1,"hill":2,"block":2,"trap":2}, "traps":["spikes","saw","fire"],
        "foes":["brute","guard","archer","scout","brute","guard","archer","scout","brute","guard"], "extra":["archer","brute"],
        "flames":{}},
    14: {"end":530.0, "liquid":true,
        "mix":{"hole":2,"island":2,"ferry":3,"step":1,"hill":1,"block":1,"trap":3}, "traps":["spikes","fire","saw"],
        "foes":["scout","archer","brute","guard","scout","archer","brute","guard","scout","brute"], "extra":["archer","brute"],
        "flames":{}},
    15: {"end":540.0, "liquid":true,
        "mix":{"hole":3,"island":2,"ferry":2,"step":2,"hill":1,"block":1,"trap":3}, "traps":["saw","fire","spikes"],
        "foes":["guard","archer","brute","scout","guard","archer","brute","scout","guard","brute"], "extra":["archer","brute"],
        "flames":{}},
}

static func has(number: int) -> bool:
    return WORLDS.has(number)

# Easy, normal and hard: harder stages are longer, with more obstacles and a
# denser crowd. The first stage follows the same shares in side_course.gd.
const LENGTHS := [1.0, 1.4, 1.8]
const CROWDS := [1.0, 1.6, 2.4]

static func end_z(number: int, level: int) -> float:
    return roundf(WORLDS[number]["end"]*LENGTHS[level])

# Share of a backdrop picture's height hidden behind the walkway. These lower
# edges carry cut roots or stripes that should never show.
const SINK := {"5:near_a":0.2, "5:near_b":0.14, "5:near_c":0.14}

static func sink(number: int, picture: String) -> float:
    return SINK.get("%d:%s" % [number, picture], 0.07)

# Rocks so dark that the air in front turned them into a flat grey wall.
const LIFT := {"3:near_a":Color(2.5, 2.2, 1.65), "3:near_b":Color(2.1, 2.0, 1.8), "3:near_c":Color(1.5, 1.5, 1.45)}

static func lift(number: int, picture: String) -> Color:
    return LIFT.get("%d:%s" % [number, picture], Color.WHITE)

# Trees that must reach past the upper screen edge are drawn larger.
static func grow(number: int, picture: String) -> float:
    return 1.2 if number == 9 and picture == "near_a" else 1.0
