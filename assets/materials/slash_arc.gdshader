shader_type spatial;
// A blow drawn in the air: bright leading edge, thin fading tail.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0);
uniform float sweep = 0.0; // 0..1 over the life of the blow.

void fragment() {
    // The front keeps pace with the blade in stride.gd.
    float front = smoothstep(0.12, 0.56, sweep) * 1.15;
    float behind = front - UV.x;
    float tail = smoothstep(0.85, 0.0, behind) * step(0.0, behind);
    float rim = smoothstep(0.0, 0.9, UV.y) * smoothstep(1.0, 0.95, UV.y);
    float ends = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.85, UV.x);
    float glow = tail * ends * (1.0 - smoothstep(0.6, 1.0, sweep));
    ALBEDO = mix(tint, vec3(1.0), pow(rim, 4.0) * tail);
    ALPHA = clamp(glow * (pow(rim, 2.0) * 0.55 + pow(rim, 7.0) * 0.45), 0.0, 0.92);
}
