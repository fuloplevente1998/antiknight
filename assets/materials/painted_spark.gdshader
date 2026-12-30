shader_type spatial;
// Sparks rising out of a fire, two triangles each. All corners of a spark sit
// on its source; COLOR is its luck, UV its corner, UV2 the height and the
// width of the fire.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never, fog_disabled;
#include "res://assets/materials/painted_ink.gdshaderinc"

varying float life;

void vertex() {
    life = fract(TIME * (0.35 + COLOR.g * 0.4) + COLOR.r);
    vec3 at = VERTEX;
    at.y += UV2.x * (0.15 + life * (1.1 + COLOR.b * 0.8));
    at.x += UV2.y * ((COLOR.b - 0.5) * (0.6 + life) + 0.22 * sin(TIME * 3.0 + COLOR.r * 40.0) * life);
    at.z -= 0.05;
    vec4 eye = MODELVIEW_MATRIX * vec4(at, 1.0);
    float size = 0.035 + 0.035 * COLOR.g;
    eye.xy += (UV * 2.0 - 1.0) * size * (1.0 - life * 0.6);
    POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
    float dot_ = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
    ALBEDO = add(vec3(2.6, 1.05, 0.28) * dot_ * (1.0 - life) * smoothstep(0.0, 0.12, life), vec3(0.45));
}
