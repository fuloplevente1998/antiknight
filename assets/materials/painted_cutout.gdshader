shader_type spatial;
// Standing side-view pictures in the 3D view: two triangles each, hard cut
// edges (no sorting, no overdraw), paler with distance like the 2D layers.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform bool mound = false; // Rounds the cut sides of a wide scenery picture.
uniform bool stands = true; // Free-standing: dark at the foot, lit edge towards the sun.
uniform bool rooted = false; // Four clumps side by side; each has a round, ragged foot.
uniform vec2 rim_step = vec2(0.006, -0.012);

varying vec3 place;
varying float sunny;

// UV2.x: height of a tall picture's corner; it leans back with the camera, so
// that its sides stay upright on the screen. UV2.y: how far the wind moves it.
void vertex() {
    // The eyes of the 3D view see in perspective, the sun does not: in its
    // shadow pass the pictures stand straight.
    if (PROJECTION_MATRIX[3][3] < 0.5) {
        VERTEX += (INV_VIEW_MATRIX[1].xyz - vec3(0.0, 1.0, 0.0)) * UV2.x;
    }
    VERTEX.x += UV2.y * (sin(TIME * 1.7 + VERTEX.z * 0.9 + VERTEX.x) + 0.4 * sin(TIME * 4.3 + VERTEX.z * 2.3));
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    sunny = sunshine_corner(place);
}

float hash_edge(float seed) {
    return fract(sin(seed * 12.9898) * 43758.5453);
}

void fragment() {
    if (stands && PROJECTION_MATRIX[3][3] < 0.5) {
        // Whatever stands between the camera and the hero thins out.
        float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
        if (smoothstep(2.7, 3.1, -VERTEX.z) <= grain) {
            discard;
        }
    }
    vec4 colour = texture(paint, UV);
    colour.rgb = ink(colour.rgb);
    vec3 light = mix(gloom, sunlit, sunny) * 0.72;
    vec3 lit = colour.rgb * COLOR.rgb;
    if (stands) {
        light *= mix(1.06, 0.6, smoothstep(0.55, 1.0, UV.y));
        // The sun stands ahead of the walk: it shines past the upper edges.
        float rim = clamp(colour.a - texture(paint, vec2(UV.x + rim_step.x, max(UV.y + rim_step.y, 0.004))).a, 0.0, 1.0);
        light += sunlit * rim * 0.45 * (1.0 - UV.y);
    }
    vec4 fog = mist(place, CAMERA_POSITION_WORLD);
    ALBEDO = dye(mix(lit * spare(light, lit, 1.08) + burn(colour.rgb), fog.rgb, fog.a));
    ALPHA = colour.a;
    // COLOR.a runs from one to zero down a stone edge over bare earth: each
    // stone reaches down to a depth of its own and ends in a rough line.
    if (COLOR.a < 0.98) {
        float along = place.x * 1.7 + 0.45 * sin(place.x * 2.3 + place.z);
        float stone = fract(along);
        float deep = mix(hash_edge(floor(along) + floor(place.z)), hash_edge(floor(along) + 1.0 + floor(place.z)), smoothstep(0.8, 1.0, stone));
        float rough = 0.03 * sin(place.x * 9.0 + place.z) + 0.015 * sin(place.x * 21.0 + place.z * 3.0) + 0.008 * sin(place.x * 47.0);
        // Rounded like the foot of a stone, with a notch at each joint.
        float end = 0.05 + 0.25 * deep + 0.08 * pow(abs(stone * 2.0 - 1.0), 5.0) + rough;
        ALPHA *= step(end, COLOR.a);
        ALBEDO *= mix(0.5, 1.0, smoothstep(0.0, 0.12, COLOR.a - end));
    }
    if (rooted) {
        float across = fract(UV.x * 4.0) * 2.0 - 1.0;
        float foot = 0.24 * across * across + 0.05 * abs(sin(UV.x * 97.0)) + 0.03 * abs(sin(UV.x * 251.0));
        ALPHA *= step(foot, 1.0 - UV.y);
    }
    if (mound) {
        float side = clamp(min(UV.x, 1.0 - UV.x) / 0.3, 0.0, 1.0);
        float ragged = 0.05 * abs(sin(UV.x * 74.0)) + 0.025 * abs(sin(UV.x * 191.0 + 1.0));
        ALPHA *= step(1.0 - smoothstep(-0.12, 1.0, side) * 1.12 - ragged * (1.0 - side), UV.y);
    }
    ALPHA_SCISSOR_THRESHOLD = 0.45;
}
