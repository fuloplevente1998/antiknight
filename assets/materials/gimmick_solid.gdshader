shader_type spatial;
// Hard edges for the 3D view: sorted by depth like the scenery round it.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/gimmick_card.gdshaderinc"

void fragment() {
    vec4 colour = picture(UV, CAMERA_POSITION_WORLD);
    ALBEDO = colour.rgb;
    ALPHA = colour.a;
    ALPHA_SCISSOR_THRESHOLD = 0.45;
}
