shader_type spatial;
// The painted moat: its waves drift slowly along and sway; below the picture
// the last painted row sinks into the dark.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform sampler2D paint : source_color, filter_linear, repeat_enable;

void fragment() {
    vec2 at = UV;
    at.x += TIME * 0.02 + sin(at.y * 7.0 + TIME * 0.9) * 0.006;
    at.y += sin(at.x * 12.6 + TIME * 1.3) * 0.008;
    vec4 colour = texture(paint, vec2(at.x, clamp(at.y, 0.004, 0.996)));
    ALBEDO = colour.rgb * mix(0.94, 0.45, smoothstep(0.35, 1.6, UV.y));
    ALPHA = colour.a * smoothstep(-0.004, 0.004, at.y);
}
