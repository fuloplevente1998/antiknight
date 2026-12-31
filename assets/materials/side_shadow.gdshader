shader_type spatial;
// Shadows on the front of the side route. They hang from the edge of the
// walkway and lean away from the sun; the ground band carries them, so they
// follow every slope and end at a gap.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

const int MOVERS = 6;
uniform float lean = 0.0; // Metres sideways per metre of height.
uniform float dark = 0.72;
uniform vec3 shade : source_color = vec3(0.08, 0.09, 0.2);
uniform bool moving = false;
// Place along the route, half width, height, strength.
uniform vec4 movers[6];

float cast_by(float off, float down, float half_wide, float high) {
    float soft = 0.05 + 0.2 * down;
    float edge = half_wide * (1.0 - 0.3 * down);
    return 1.0 - smoothstep(edge - soft, edge + soft, abs(off - lean * high * down));
}

void fragment() {
    float down = UV.y;
    float cover = 0.0;
    if (moving) {
        for (int i = 0; i < MOVERS; i++) {
            vec4 who = movers[i];
            if (who.w > 0.0) {
                cover = max(cover, who.w * cast_by(UV.x - who.x, down, who.y, who.z));
            }
        }
    } else {
        cover = cast_by(UV.x, down, UV2.x, UV2.y);
    }
    ALBEDO = shade;
    ALPHA = dark * cover * (1.0 - smoothstep(0.5, 1.0, down));
}
