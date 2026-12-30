shader_type spatial;
// Painted earth under the side route on an upright screen; it darkens
// downwards, so the buttons stay readable.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

uniform sampler2D ground : source_color, repeat_enable, filter_linear_mipmap;
uniform float veil = 0.05;
uniform float travel = 0.0;
varying vec2 place;

void vertex() {
	place = vec2(VERTEX.x + travel, VERTEX.y);
}

void fragment() {
	vec3 soil = texture(ground, place / 3.2).rgb;
	float deep = smoothstep(veil, 0.75, UV.y);
	ALBEDO = soil * mix(vec3(0.42, 0.38, 0.33), vec3(0.07, 0.07, 0.09), deep);
	ALPHA = smoothstep(0.0, veil, UV.y);
}
