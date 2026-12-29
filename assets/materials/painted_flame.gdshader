shader_type spatial;
// Plays the four painted flame frames; COLOR.r shifts the beat of each fire.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform sampler2D paint : source_color, filter_linear, repeat_disable;

void fragment() {
    float beat = floor(TIME * 7.0 + COLOR.r * 4.0);
    vec2 cell = vec2(clamp(UV.x, 0.01, 0.99), UV.y);
    vec4 colour = texture(paint, vec2((mod(beat, 4.0) + cell.x) * 0.25, cell.y));
    ALBEDO = colour.rgb;
    ALPHA = colour.a;
}
