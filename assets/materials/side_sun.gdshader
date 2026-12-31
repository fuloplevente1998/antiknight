shader_type spatial;
// The sun of the side view: a soft disc with a wide halo, added to the sky.
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform vec3 colour : source_color = vec3(1.0, 0.92, 0.7);
uniform float strength = 0.7;

void fragment() {
    vec2 at = UV * 2.0 - 1.0;
    float far = length(at);
    float halo = pow(max(0.0, 1.0 - far), 2.6);
    float turn = atan(at.y, at.x);
    float rays = 0.5 + 0.3 * sin(turn * 7.0) + 0.2 * sin(turn * 13.0 + 1.3);
    float beams = rays * smoothstep(0.1, 0.24, far) * pow(max(0.0, 1.0 - far), 3.2);
    float disc = 1.0 - smoothstep(0.125, 0.15, far);
    ALBEDO = (colour * (halo * 0.62 + beams * 0.3) + mix(colour, vec3(1.0), 0.55) * disc) * strength;
}
