shader_type spatial;
// Moat surface for the side view: two soft drifting ripple bands, no textures.
render_mode shadows_disabled;

varying vec3 place;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = place.zx + vec2(0.0, place.y * 1.3);
    float a = sin(p.x * 3.4 + TIME * 0.9 + sin(p.y * 2.4 + TIME * 0.5) * 1.2);
    float b = sin(p.y * 16.0 - TIME * 0.7 + sin(p.x * 1.7 - TIME * 0.4) * 1.6);
    float glint = smoothstep(0.62, 1.0, a * 0.5 + b * 0.5 + 0.12);
    ALBEDO = mix(vec3(0.04, 0.22, 0.27), vec3(0.34, 0.62, 0.62), glint);
    ROUGHNESS = 0.25;
}
