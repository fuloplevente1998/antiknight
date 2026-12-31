// A gate captain (scripts/captain.gd): three painted views on one card, set
// moving like a paper puppet. One material, so one pipeline for all of it.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D front : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D side : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D back : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 shade = vec3(1.0); // This stage's light on a picture painted in daylight.
instance uniform float view = 1.0; // 0 front, 1 side, 2 back.
instance uniform float mirrored = 0.0;
instance uniform float walk = 0.0; // Runs on while he walks,
instance uniform float pace = 0.0; // and this much.
instance uniform float glow = 0.0; // Rising while he winds up.
instance uniform float flash = 0.0; // Struck.
instance uniform float fade = 1.0;

// The card is one metre wide and high, its foot in the middle at y = 0.
void vertex() {
    float legs = 1.0 - smoothstep(0.0, 0.42, VERTEX.y);
    float swing = sin(walk) * pace;
    if (abs(view - 1.0) < 0.5) {
        VERTEX.x += swing * 0.24 * legs * sign(VERTEX.x) * smoothstep(0.0, 0.12, abs(VERTEX.x));
    } else {
        VERTEX.y += max(0.0, swing * sign(VERTEX.x)) * 0.05 * legs * smoothstep(0.02, 0.12, abs(VERTEX.x));
    }
    VERTEX.y += abs(cos(walk)) * pace * 0.012 * smoothstep(0.0, 0.3, VERTEX.y);
    // Breath, and the cape in the wind: only away from the body and the soles.
    float loose = smoothstep(0.16, 0.5, abs(VERTEX.x)) * smoothstep(0.08, 0.3, VERTEX.y) * (1.0 - smoothstep(0.55, 0.8, VERTEX.y));
    VERTEX.x += sin(TIME * 2.3 + VERTEX.y * 7.0) * 0.022 * loose;
    VERTEX.y *= 1.0 + sin(TIME * 1.9) * 0.004;
}

float grain(vec2 at) {
    return fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    vec2 spot = vec2(mix(UV.x, 1.0 - UV.x, mirrored), UV.y);
    vec4 colour = texture(side, spot);
    vec4 facing = texture(front, spot);
    vec4 away = texture(back, spot);
    colour = view < 0.5 ? facing : (view > 1.5 ? away : colour);
    vec3 paint = colour.rgb * shade;
    float light = dot(paint, vec3(0.3, 0.5, 0.2));
    paint = mix(paint, vec3(1.0, 0.42, 0.12) * (0.3 + light * 1.3), glow * 0.28);
    paint = mix(paint, vec3(1.0, 0.86, 0.72), flash * 0.5);
    ALBEDO = paint;
    ALPHA = colour.a * step(grain(UV * vec2(70.0, 96.0)), fade);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
}
