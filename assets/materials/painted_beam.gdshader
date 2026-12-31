shader_type spatial;
// Light in the air, two triangles each: beams of the sun between the crowns,
// the halo of the sun, heat above lava. COLOR is the light, UV.y runs down.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

uniform bool halo = false;
uniform bool heat = false;
uniform float lean = 0.0; // Metres to the side per metre of height, with the sun.
varying float near;

void vertex() {
    VERTEX.x += lean * UV2.x;
    float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
    // No sheet of light right in front of the eyes, and none far away.
    near = halo ? 1.0 : smoothstep(7.0, 16.0, far) * (1.0 - smoothstep(60.0, 95.0, far));
    if (near <= 0.0) {
        VERTEX = vec3(0.0);
    }
}

void fragment() {
    float side = abs(UV.x * 2.0 - 1.0);
    float light;
    if (halo) {
        light = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
        light *= light;
    } else if (heat) {
        light = UV.y * UV.y * (0.85 + 0.15 * sin(TIME * 1.3 + UV.x * 14.0)) * smoothstep(1.0, 0.7, side);
    } else {
        light = (1.0 - side * side) * smoothstep(0.0, 0.25, UV.y) * (1.0 - UV.y);
        light *= 0.75 + 0.25 * sin(TIME * 0.6 + COLOR.a * 30.0 + UV.x * 7.0);
    }
    ALBEDO = add(COLOR.rgb * light * near, vec3(0.45));
}
