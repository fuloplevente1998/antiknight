shader_type spatial;
// Plays the four painted flame frames; COLOR.r shifts the beat of each fire.
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear, repeat_disable;
uniform float shine = 1.0; // Above one it glows in the 3D view.
uniform bool living = false; // The 3D view melts the frames into each other.

void fragment() {
    float beat = floor(TIME * 7.0 + COLOR.r * 4.0);
    vec2 cell = vec2(clamp(UV.x, 0.01, 0.99), UV.y);
    vec4 colour = texture(paint, vec2((mod(beat, 4.0) + cell.x) * 0.25, cell.y));
    float power = shine;
    if (living) {
        float time = TIME * 8.0 + COLOR.r * 4.0;
        float loose = 1.0 - UV.y; // The root stands, the tips lick about.
        float x = clamp(UV.x + sin(TIME * 5.0 + UV.y * 7.0 + COLOR.r * 20.0) * 0.07 * loose, 0.01, 0.99);
        vec4 now = texture(paint, vec2((mod(floor(time), 4.0) + x) * 0.25, UV.y));
        vec4 next = texture(paint, vec2((mod(floor(time) + 1.0, 4.0) + x) * 0.25, UV.y));
        colour = mix(now, next, smoothstep(0.0, 1.0, fract(time)));
        // White-gold at the heart, deep red where it thins out.
        power *= mix(0.75, 1.25, smoothstep(0.25, 0.85, UV.y) * (1.0 - abs(UV.x * 2.0 - 1.0)));
    }
    ALBEDO = dye(ink(colour.rgb) * power);
    ALPHA = colour.a;
}
