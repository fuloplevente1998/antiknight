shader_type spatial;
// Soft dark patch under a standing picture, so it rests on the ground.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

void fragment() {
    float edge = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
    ALBEDO = vec3(0.035, 0.04, 0.05);
    ALPHA = smoothstep(0.0, 0.8, edge) * 0.55;
}
