shader_type canvas_item;
// Rounds the two upper corners of a stage picture and mutes locked ones.

uniform vec2 extent = vec2(264.0, 149.0);
uniform float radius = 14.0;
uniform float locked : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float grey = dot(picture.rgb, vec3(0.299, 0.587, 0.114));
	picture.rgb = mix(picture.rgb, mix(picture.rgb, vec3(grey), 0.75) * 0.45, locked);
	vec2 point = UV * extent;
	vec2 corner = vec2(clamp(point.x, radius, extent.x - radius), max(point.y, radius));
	picture.a *= 1.0 - smoothstep(radius - 1.0, radius, distance(point, corner));
	COLOR = picture;
}
