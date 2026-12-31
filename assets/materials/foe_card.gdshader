// A painted foe, its shot or its burst (scripts/foe_card.gd): one pose of an
// atlas on a card that moves like a paper puppet. One pipeline for all of them.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
instance uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0); // Left, top, width, height (0..1).
instance uniform vec3 shade = vec3(1.0); // This stage's light on a picture painted in daylight.
instance uniform float turned = 0.0; // Seen from the front or the back.
instance uniform float mirrored = 0.0;
instance uniform float walk = 0.0; // Runs on while it walks,
instance uniform float pace = 0.0; // and this much.
instance uniform float glow = 0.0; // Rising while it winds up.
instance uniform float flash = 0.0; // Struck.
instance uniform float fade = 1.0;

// The card is one metre wide and high, its foot in the middle at y = 0.
void vertex() {
    float legs = 1.0 - smoothstep(0.0, 0.42, VERTEX.y);
    float swing = sin(walk) * pace;
    if (turned < 0.5) {
        VERTEX.x += swing * 0.24 * legs * sign(VERTEX.x) * smoothstep(0.0, 0.12, abs(VERTEX.x));
    } else {
        VERTEX.y += max(0.0, swing * sign(VERTEX.x)) * 0.05 * legs * smoothstep(0.02, 0.12, abs(VERTEX.x));
    }
    VERTEX.y += abs(cos(walk)) * pace * 0.012 * smoothstep(0.0, 0.3, VERTEX.y);
}

float grain(vec2 at) {
    return fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    vec2 spot = vec2(mix(UV.x, 1.0 - UV.x, mirrored), UV.y);
    vec4 colour = texture(atlas, region.xy + spot * region.zw);
    vec3 paint = colour.rgb * shade;
    float light = dot(paint, vec3(0.3, 0.5, 0.2));
    // The warning burns along the outline and leaves the picture its colours.
    if (glow > 0.0) {
        vec2 near = 5.0 / vec2(textureSize(atlas, 0));
        vec2 at = region.xy + spot * region.zw;
        float inside = min(min(texture(atlas, at + vec2(near.x, 0.0)).a, texture(atlas, at - vec2(near.x, 0.0)).a),
                min(texture(atlas, at + vec2(0.0, near.y)).a, texture(atlas, at - vec2(0.0, near.y)).a));
        float edge = max(1.0 - inside, step(spot.y * region.w, near.y));
        paint = mix(paint, vec3(1.0, 0.42, 0.12) * (0.03 + light * 1.6), glow * 0.2);
        paint = mix(paint, vec3(1.0, 0.5, 0.14), edge * glow * 0.85);
    }
    paint = mix(paint, vec3(1.0, 0.86, 0.72), flash * 0.5);
    ALBEDO = paint;
    ALPHA = colour.a * step(grain(UV * vec2(70.0, 96.0)), fade);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
}
