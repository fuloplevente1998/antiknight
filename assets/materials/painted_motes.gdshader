shader_type spatial;
// Snow, sparks, leaves, dust or fireflies: one mesh of small quads that wraps
// around the camera. COLOR is a random place, UV the corner of a quad.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 flow = vec3(0.0, -0.6, 0.0); // Metres per second.
uniform vec3 room = vec3(16.0, 8.0, 22.0);
uniform float size = 0.05;
uniform float sway = 0.4;
uniform float shine = 1.0;
uniform float blink = 0.0;
uniform bool leaf = false;
varying float seen;

void vertex() {
    vec3 seed = COLOR.rgb;
    float beat = seed.x * 40.0 + seed.y * 17.0;
    vec3 at = seed * room + flow * TIME * (0.6 + 0.8 * seed.z);
    at.x += sway * sin(TIME * (0.6 + seed.y) + beat);
    at.y += sway * 0.4 * sin(TIME * (0.9 + seed.x) + beat * 1.7);
    vec3 middle = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * room.z * 0.5;
    vec3 place = middle + mod(at - middle, room) - room * 0.5;
    vec2 corner = (UV * 2.0 - 1.0) * size * (0.6 + 0.8 * seed.y);
    if (leaf) {
        float turn = TIME * (1.2 + seed.x) + beat;
        corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (corner * vec2(1.0, 0.25 + 0.75 * abs(sin(turn * 1.3))));
    }
    vec3 view = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
    seen = smoothstep(1.5, 4.0, -view.z) * (1.0 - smoothstep(room.z * 0.7, room.z, -view.z));
    seen *= mix(1.0, smoothstep(-0.2, 0.9, sin(TIME * (0.8 + seed.z) + beat)), blink);
    POSITION = PROJECTION_MATRIX * vec4(view + vec3(corner, 0.0), 1.0);
}

void fragment() {
    vec2 at = UV * 2.0 - 1.0;
    ALBEDO = dye(ink(tint) * shine);
    ALPHA = seen * (leaf ? step(abs(at.y) + at.x * at.x, 0.8) : smoothstep(1.0, 0.25, length(at)));
}
