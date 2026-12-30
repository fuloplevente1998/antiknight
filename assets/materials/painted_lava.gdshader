shader_type spatial;
// Painted lava: slower and heavier than the moat, and it never goes dark.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform sampler2D paint : source_color, filter_linear, repeat_enable;

void fragment() {
    vec2 at = UV;
    at.x += TIME * 0.01 + sin(at.y * 5.0 + TIME * 0.5) * 0.005;
    at.y += sin(at.x * 12.6 + TIME * 0.8) * 0.006;
    vec4 colour = texture(paint, vec2(at.x, clamp(at.y, 0.004, 0.996)));
    ALBEDO = colour.rgb * mix(1.0, 0.7, smoothstep(0.35, 1.6, UV.y)) * (1.0 + 0.06 * sin(TIME * 1.7 + UV.x * 9.0));
    ALPHA = colour.a * smoothstep(-0.004, 0.004, at.y);
}
