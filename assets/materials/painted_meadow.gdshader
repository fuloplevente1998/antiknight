shader_type spatial;
// The living grass beside the route: one mesh of tufts that travels along with
// the camera. Every tuft keeps its place on the land and only changes over to
// the far end once it is behind the eyes, so a long way costs what a short one
// does. VERTEX: across the route, metres until the pattern repeats, along it.
// UV2: the corner beside and above the root. COLOR.rgb tint, COLOR.a chance.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cover : filter_linear_mipmap, repeat_enable; // As on the land under it.
uniform sampler2D lay : filter_linear, repeat_disable; // Height of the land along the route; g: land, no gap.
uniform float from = 0.0; // Where the picture of the land begins,
uniform float metres = 100.0; // and its length.
uniform vec3 wash : source_color = vec3(1.0);
uniform vec3 dry : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float bare = 0.3;
uniform float soil_size = 6.0;
uniform float edge = 2.75;

varying vec3 light;
varying vec4 fog;

void vertex() {
    vec3 eye = CAMERA_POSITION_WORLD;
    float span = VERTEX.y;
    float start = eye.z + 1.0;
    float z = start + mod(VERTEX.z - start, span);
    vec2 root = vec2(VERTEX.x, z);
    vec2 land = textureLod(lay, vec2((z - from) / metres, 0.5), 0.0).rg;
    vec3 broad = textureLod(cover, -root / soil_size * 0.21, 0.0).rgb;
    float away = abs(root.x) - edge;
    // Thin where the soil is worn, none over a gap; it grows in at the far end.
    float worn = broad.r + 0.5 * exp(-max(away, 0.0) * 2.6) - 1.0 + bare;
    float size = step(0.98, land.g) * (1.0 - smoothstep(-0.12, 0.22, worn - COLOR.a * 0.12));
    size *= smoothstep(0.0, 0.22, (start + span - z) / span);
    size *= mix(0.72, 1.2, broad.g);
    float high = land.r + max(abs(root.x) - 9.0, 0.0) * 0.0706;
    vec3 at = vec3(root.x, high - 0.03, root.y);
    // Gusts run through the grass as waves; every blade also trembles.
    float gust = textureLod(drift, root * 0.031 + TIME * vec2(0.035, -0.055), 2.0).g;
    float bend = (gust - 0.4) * 0.9 + 0.09 * sin(TIME * 2.6 + root.x * 2.1 + root.y * 1.3);
    vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
    vec3 tip = vec3(bend * 0.5, -abs(bend) * 0.12, bend * 0.22) * UV2.y;
    vec3 spot = at + (right * UV2.x + vec3(0.0, UV2.y, 0.0) + tip) * size;
    // Dark at the root between the blades, light at the tips and on a wave's crest.
    vec3 lit = mix(gloom, sunlit, sunshine_corner(at)) * 1.12;
    lit *= mix(0.62, 1.15, step(0.01, UV2.y)) * (1.0 + 0.3 * smoothstep(0.5, 0.75, gust) * step(0.01, UV2.y));
    light = lit * COLOR.rgb * mix(ink(wash), ink(dry), smoothstep(0.5, 0.95, broad.b)) * gain * mix(0.8, 1.15, broad.g);
    fog = mist(spot, eye);
    VERTEX = (inverse(MODEL_MATRIX) * vec4(spot, 1.0)).xyz;
}

void fragment() {
    vec4 colour = texture(paint, UV);
    ALBEDO = dye(mix(ink(colour.rgb) * light, fog.rgb, fog.a));
    ALPHA = colour.a;
    ALPHA_SCISSOR_THRESHOLD = 0.42;
}
