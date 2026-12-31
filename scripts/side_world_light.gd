extends RefCounted
# Sun, shade, air and floating specks of the ten stages in the 3D view. The
# side view has its own light in game.gd and uses nothing of this.
const DRIFT := "res://assets/backgrounds/side_common/ground_cover.webp"

# sun, shade: what the painted colours are multiplied by; 1.42 in the sun and
# 1.0 in the shade leave them as painted. aim: pitch and turn of the sun.
# glow: air towards the sun, its halo and beams. haze, low: mist far away and
# on the ground. dapple: strength of the wandering shadows. relief, wet: of the
# walkway. ember: painted fire outshines the rest. motes: see MOTES.
# hero: sun, ambient and fill light on the characters.
const DAY := {
    1: {"sun":Vector3(1.54,1.4,1.18), "shade":Vector3(0.62,0.74,0.95), "aim":Vector2(-42,-28), "glow":Color(1.0,0.9,0.68),
        "haze":0.006, "low":0.0, "dapple":0.75, "relief":1.6, "wet":0.05, "ember":0.0, "halo":0.5, "beams":0.24,
        "motes":"petal", "hero":Vector3(1.0,0.34,0.3)},
    2: {"sun":Vector3(1.5,1.4,1.16), "shade":Vector3(0.62,0.76,0.92), "aim":Vector2(-40,24), "glow":Color(1.0,0.88,0.66),
        "haze":0.007, "low":0.002, "dapple":0.75, "relief":1.6, "wet":0.08, "ember":0.0, "halo":0.5, "beams":0.26,
        "motes":"petal", "hero":Vector3(1.0,0.34,0.3)},
    3: {"sun":Vector3(1.7,1.44,1.2), "shade":Vector3(0.7,0.8,1.06), "aim":Vector2(-34,-32), "glow":Color(1.0,0.84,0.66),
        "haze":0.008, "low":0.003, "dapple":0.7, "relief":1.6, "wet":0.05, "ember":0.3, "halo":0.55, "beams":0.1,
        "motes":"dust", "hero":Vector3(1.0,0.36,0.3)},
    4: {"sun":Vector3(1.42,1.36,1.32), "shade":Vector3(0.58,0.76,1.08), "aim":Vector2(-32,26), "glow":Color(0.95,0.88,0.84),
        "haze":0.008, "low":0.006, "dapple":0.65, "relief":1.8, "wet":0.3, "ember":0.2, "halo":0.28, "beams":0.0,
        "motes":"snow", "hero":Vector3(0.95,0.42,0.32)},
    5: {"sun":Vector3(2.2,1.85,1.7), "shade":Vector3(1.25,1.15,1.3), "aim":Vector2(-38,-24), "glow":Color(0.95,0.52,0.25),
        "haze":0.009, "low":0.006, "dapple":0.5, "relief":2.4, "wet":0.12, "ember":0.45, "halo":0.3, "beams":0.0,
        "motes":"spark", "hero":Vector3(0.95,0.42,0.42)},
    6: {"sun":Vector3(1.5,1.36,1.08), "shade":Vector3(0.7,0.76,0.9), "aim":Vector2(-34,30), "glow":Color(1.0,0.82,0.5),
        "haze":0.007, "low":0.002, "dapple":0.7, "relief":1.6, "wet":0.0, "ember":0.0, "halo":0.45, "beams":0.12,
        "motes":"chaff", "hero":Vector3(1.05,0.34,0.3)},
    7: {"sun":Vector3(1.75,1.72,2.0), "shade":Vector3(1.15,1.15,1.5), "aim":Vector2(-46,-20), "glow":Color(0.42,0.5,0.72),
        "haze":0.008, "low":0.01, "dapple":0.55, "relief":2.4, "wet":0.22, "ember":0.8, "halo":0.0, "beams":0.12,
        "motes":"dust", "hero":Vector3(0.8,0.46,0.42)},
    8: {"sun":Vector3(1.72,1.76,2.0), "shade":Vector3(1.0,1.08,1.4), "aim":Vector2(-36,22), "glow":Color(0.72,0.76,1.0),
        "haze":0.009, "low":0.012, "dapple":0.55, "relief":2.0, "wet":0.28, "ember":0.7, "halo":0.4, "beams":0.0,
        "motes":"ash", "hero":Vector3(0.85,0.44,0.42)},
    9: {"sun":Vector3(2.0,2.02,1.6), "shade":Vector3(1.0,1.2,1.25), "aim":Vector2(-44,-26), "glow":Color(0.68,0.82,0.62),
        "haze":0.008, "low":0.012, "dapple":0.75, "relief":2.2, "wet":0.14, "ember":0.7, "halo":0.3, "beams":0.3,
        "motes":"firefly", "hero":Vector3(0.95,0.42,0.4)},
    10: {"sun":Vector3(1.5,1.34,1.16), "shade":Vector3(0.68,0.74,1.0), "aim":Vector2(-32,-26), "glow":Color(1.0,0.76,0.56),
        "haze":0.007, "low":0.003, "dapple":0.65, "relief":1.6, "wet":0.16, "ember":0.5, "halo":0.65, "beams":0.14,
        "motes":"petal", "hero":Vector3(1.05,0.36,0.32)},
    11: {"sun":Vector3(1.5,1.12,0.8), "shade":Vector3(0.72,0.78,0.98), "aim":Vector2(-32,-26), "glow":Color(1.0,0.68,0.42), "haze":0.008, "low":0.006, "dapple":0.5, "relief":2.0, "wet":0.3, "ember":0.2, "halo":0.3, "beams":0.15, "motes":"dust", "hero":Vector3(1.0,0.42,0.38)},
    12: {"sun":Vector3(1.32,1.12,0.88), "shade":Vector3(0.72,0.66,0.7), "aim":Vector2(-40,24), "glow":Color(1.0,0.82,0.55), "haze":0.007, "low":0.0, "dapple":0.55, "relief":1.8, "wet":0.0, "ember":0.0, "halo":0.3, "beams":0.15, "motes":"dust", "hero":Vector3(1.0,0.36,0.32)},
    13: {"sun":Vector3(1.5,1.4,1.5), "shade":Vector3(0.95,0.92,1.15), "aim":Vector2(-44,22), "glow":Color(0.45,0.6,1.0), "haze":0.008, "low":0.006, "dapple":0.6, "relief":2.2, "wet":0.3, "ember":0.3, "halo":0.6, "beams":0.2, "motes":"firefly", "hero":Vector3(1.05,0.46,0.4)},
    14: {"sun":Vector3(1.35,1.42,1.05), "shade":Vector3(0.78,0.95,0.86), "aim":Vector2(-38,-24), "glow":Color(0.72,0.95,0.6), "haze":0.009, "low":0.012, "dapple":0.75, "relief":2.0, "wet":0.25, "ember":0.2, "halo":0.5, "beams":0.25, "motes":"firefly", "hero":Vector3(1.0,0.44,0.4)},
    15: {"sun":Vector3(1.02,0.95,0.86), "shade":Vector3(0.66,0.7,0.88), "aim":Vector2(-42,26), "glow":Color(1.0,0.9,0.8), "haze":0.006, "low":0.004, "dapple":0.5, "relief":1.6, "wet":0.0, "ember":0.0, "halo":0.35, "beams":0.25, "motes":"petal", "hero":Vector3(1.0,0.36,0.32)},
}
# Colour, metres per second, size, sway, brightness, blinking, leaf-shaped.
const MOTES := {
    "petal": [Color(1.0,0.72,0.7), Vector3(0.35,-0.45,-0.3), 0.055, 0.7, 1.0, 0.0, true],
    "chaff": [Color(1.0,0.8,0.36), Vector3(0.7,-0.25,-0.4), 0.05, 0.6, 1.1, 0.0, true],
    "dust": [Color(0.95,0.86,0.7), Vector3(0.12,0.05,-0.08), 0.022, 0.5, 1.0, 0.7, false],
    "snow": [Color(0.94,0.97,1.0), Vector3(0.4,-0.95,-0.35), 0.035, 0.5, 1.05, 0.0, false],
    "spark": [Color(1.0,0.4,0.1), Vector3(0.25,0.9,0.1), 0.024, 0.45, 1.9, 0.6, false],
    "ash": [Color(0.6,0.64,0.85), Vector3(0.5,-0.25,-0.5), 0.026, 0.6, 0.9, 0.3, false],
    "firefly": [Color(0.75,1.0,0.35), Vector3(0.1,0.03,0.05), 0.034, 1.1, 1.9, 1.0, false],
}
# Pictures that light the ground around them: colour, reach in metres, strength.
const FIRE := Color(1.0,0.5,0.17)
const BLUE := Color(0.2,0.5,1.0) # The lanterns of stage 8.
const LAMPS := {
    "brazier": [FIRE,3.6,0.54], "fire_bowl": [FIRE,3.2,0.48], "tuztal": [FIRE,3.8,0.66], "tuzkosar": [FIRE,4.0,0.78],
    "ust": [FIRE,3.8,0.78], "olvasztotegely": [FIRE,4.6,0.84], "lavaomles": [FIRE,4.8,0.90], "kohotorony": [FIRE,4.4,0.66],
    "kovacsmuhely": [FIRE,4.4,0.60], "csille": [FIRE,2.4,0.42],
    "gyertyak_1": [FIRE,2.8,0.60], "gyertyak_2": [FIRE,2.8,0.60], "gyertyaoltar": [FIRE,4.0,0.78],
    "lampas": [Color(1.0,0.62,0.3),3.4,0.54], "tuzoszlop": [FIRE,4.0,0.72], "orhely": [FIRE,3.4,0.48], "ortorony": [FIRE,3.4,0.48],
    "tuzgolyo": [FIRE,3.4,0.66], "kandelaber": [Color(1.0,0.66,0.32),3.2,0.48],
    "kek_tuztal": [Color(0.2,0.55,1.0),3.8,0.60], "jegkristaly_1": [Color(0.15,0.6,1.0),2.6,0.30], "kristalycsoport": [Color(0.15,0.6,1.0),3.4,0.42],
    "lampaoszlop": [Color(1.0,0.62,0.3),3.4,0.54], "lampasor": [Color(1.0,0.66,0.32),3.4,0.48], "lampa": [Color(1.0,0.72,0.42),3.0,0.42],
    "kristaly_nagy": [Color(0.15,0.6,1.0),3.6,0.48], "kristaly_kicsi": [Color(0.15,0.6,1.0),2.6,0.34], "lidercfeny": [Color(0.45,1.0,0.6),3.2,0.48],
}

static func day(number: int) -> Dictionary:
    return DAY[clampi(number, 1, 15)]

static func aim(number: int) -> Vector3:
    var turn: Vector2 = day(number)["aim"]
    return Basis.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), 0)).z

# Hands the light of a stage to a material of the painted 3D view.
static func apply(mat: ShaderMaterial, number: int, air: Color) -> void:
    var light := day(number)
    mat.set_shader_parameter("drift", load(DRIFT))
    mat.set_shader_parameter("air", air)
    mat.set_shader_parameter("sunward", aim(number))
    for pair in [["glow","glow"],["sunlit","sun"],["gloom","shade"],["haze","haze"],["low","low"],["dapple","dapple"],["ember","ember"],["relief","relief"],["wet","wet"]]:
        mat.set_shader_parameter(pair[0], light[pair[1]])

# Lights the characters: sun ahead of the walk, a soft fill behind the camera.
static func characters(game: Node3D, number: int) -> void:
    var light := day(number)
    var turn: Vector2 = light["aim"]
    var env: Environment = game.get_node("WorldEnvironment").environment
    var sun: DirectionalLight3D = game.get_node("Sun")
    var shade: Vector3 = light["shade"]
    var warm: Vector3 = light["sun"]
    env.ambient_light_energy = light["hero"].y
    env.ambient_light_color = _tone(shade)
    sun.light_energy = light["hero"].x
    sun.light_color = _tone(warm)
    sun.rotation_degrees = Vector3(turn.x, turn.y, 0)
    var fill := game.get_node_or_null("CharacterFill")
    if fill != null:
        fill.light_energy = light["hero"].z
        fill.rotation_degrees = Vector3(-14, 192, 0)

static func _tone(light: Vector3) -> Color:
    var top := maxf(light.x, maxf(light.y, light.z))
    return Color(light.x/top, light.y/top, light.z/top).lerp(Color.WHITE, 0.25)
