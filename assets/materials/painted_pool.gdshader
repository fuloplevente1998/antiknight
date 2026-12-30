shader_type spatial;
// Firelight on the ground: it brings out the stones or the soil it falls on.
// UV runs across the pool, UV2 over the ground picture; COLOR.a is the beat.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;

void fragment() {
    float edge = clamp(1.0 - length(UV), 0.0, 1.0);
    float beat = 1.0 + 0.1 * sin(TIME * 9.0 + COLOR.a * 40.0) + 0.08 * sin(TIME * 5.3 + COLOR.a * 17.0);
    float far = clamp(1.6 - length(VERTEX) * 0.016, 0.0, 1.0);
    vec3 ground = ink(texture(paint, UV2).rgb);
    vec3 stone = ground;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    // Added after the tone curve here: half of the stone's own colour gives
    // way, or warm light turns blue grey.
    ground = mix(ground, vec3(dot(ground, vec3(0.3, 0.5, 0.2))), 0.5);
    vec3 warm = COLOR.rgb;
#else
    // Added before it: a deeper colour, or warm light turns pink.
    vec3 warm = COLOR.rgb * mix(vec3(0.85), COLOR.rgb * 1.6, 0.6);
#endif
    ALBEDO = add(warm * (ground * 1.9 + 0.03) * edge * edge * beat * far * power, stone * 0.7);
}
