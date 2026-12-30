shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/gimmick_card.gdshaderinc"

void fragment() {
    vec4 colour = picture(UV, CAMERA_POSITION_WORLD);
    ALBEDO = colour.rgb;
    ALPHA = colour.a;
}
