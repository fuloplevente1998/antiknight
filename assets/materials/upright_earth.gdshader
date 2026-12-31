shader_type spatial;
// Painted earth under the side route on an upright screen: warm soil below the
// flowers, then wavy beds that grow darker, so the buttons stay readable.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

uniform sampler2D ground : source_color, repeat_enable, filter_linear_mipmap;
uniform float veil = 0.05;
uniform float travel = 0.0;
uniform vec3 daylight = vec3(1.0); // side_daylight.gd
// The soil of the land: colour, and how far it hides the brown of the picture.
uniform vec4 land = vec4(1.0, 1.0, 1.0, 0.0);
varying vec2 place;

void vertex() {
	place = vec2(VERTEX.x + travel, VERTEX.y);
}

void fragment() {
	// Metres below the flowers, bent by slow waves.
	float down = -place.y + 0.22 * sin(place.x * 0.9) + 0.13 * sin(place.x * 2.3 + 1.7);
	float bed = down / 1.15;
	float level = floor(bed);
	float within = fract(bed);
	// Each bed shows another part of the picture, smaller as it lies deeper.
	vec2 at = place / (3.4 - 0.3 * min(level, 4.0)) + vec2(level * 0.37, level * 0.61);
	vec3 soil = texture(ground, at).rgb;
	soil = mix(soil, land.rgb * dot(soil, vec3(0.3, 0.55, 0.15)) * 2.0, land.a);
	float light = 0.85 * exp(-0.42 * max(0.0, down)) + 0.05;
	// A lit upper lip and a shadow under the bed above.
	light *= mix(0.45, 1.2, smoothstep(0.0, 0.2, within)) * mix(1.0, 0.86, within);
	ALBEDO = soil * light * mix(vec3(1.08, 0.97, 0.84), vec3(0.8, 0.84, 1.0), clamp(down / 6.0, 0.0, 1.0)) * daylight;
	ALPHA = smoothstep(0.0, veil, UV.y);
}
