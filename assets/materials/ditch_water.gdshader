shader_type spatial;
// Moat water in the tones of the painted backdrop: a bright, gently moving
// waterline, broken flat glints below it and a warm reflection of the wall.
render_mode unshaded, shadows_disabled;

const float SURFACE = 1.5; // Local height of the box top (3 m tall mesh).

varying vec3 place;
varying float depth;
varying float top_face;

float cell(vec2 p) {
    return fract(sin(dot(p, vec2(12.7, 78.2))) * 4375.5);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(cell(i), cell(i + vec2(1.0, 0.0)), f.x),
        mix(cell(i + vec2(0.0, 1.0)), cell(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    depth = SURFACE - VERTEX.y;
    top_face = step(0.5, NORMAL.y);
}

void fragment() {
    float z = mod(place.z, 256.0);
    // Seen from above the ripples run on across the ditch instead of down it.
    float down = mix(depth, 0.45 + place.x * 0.22 + 0.6, top_face);
    vec3 colour = mix(vec3(0.045, 0.27, 0.34), vec3(0.006, 0.045, 0.085), smoothstep(0.0, 1.7, mix(depth, 0.3, top_face)));
    float warm = noise(vec2(z * 1.3 + sin(down * 9.0 + TIME * 0.6) * 0.12, down * 0.7));
    colour = mix(colour, vec3(0.42, 0.33, 0.14), 0.4 * smoothstep(0.45, 0.85, warm) * (1.0 - smoothstep(0.1, 1.1, mix(depth, 0.5, top_face))));
    float glint = noise(vec2(z * 1.5 + TIME * 0.16, down * 11.0 - TIME * 0.12)) * 0.65
        + noise(vec2(z * 3.7 - TIME * 0.22, down * 23.0)) * 0.35;
    colour = mix(colour, vec3(0.34, 0.62, 0.60), smoothstep(0.62, 0.78, glint) * 0.75 * (1.0 - smoothstep(0.2, 1.5, mix(depth, 0.4, top_face))));
    float edge = 0.055 + 0.025 * sin(z * 3.1 + TIME * 1.1) + 0.02 * sin(z * 7.3 - TIME * 0.8);
    float line = (1.0 - smoothstep(edge, edge + 0.03, depth)) * (1.0 - top_face);
    ALBEDO = mix(colour, vec3(0.62, 0.84, 0.80), line * 0.85);
}
