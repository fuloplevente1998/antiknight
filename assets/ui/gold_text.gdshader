shader_type canvas_item;

uniform float middle = 48.0;
uniform float span = 64.0;
varying float height;

void vertex() {
	height = clamp((VERTEX.y - middle) / span + 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 light = vec3(1.0, 0.965, 0.847);
	vec3 gold = vec3(0.957, 0.796, 0.416);
	vec3 deep = vec3(0.725, 0.478, 0.141);
	COLOR.rgb = mix(mix(light, gold, smoothstep(0.1, 0.55, height)), deep, smoothstep(0.55, 1.0, height));
}
