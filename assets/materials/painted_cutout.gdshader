shader_type spatial;
// Standing side-view pictures in the 3D view: two triangles each, hard cut
// edges (no sorting, no overdraw), paler with distance like the 2D layers.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 air : source_color = vec3(0.6);
uniform float haze = 0.006;
uniform bool mound = false; // Rounds the cut sides of a wide scenery picture.

// UV2.x: height of a tall picture's corner; it leans back with the camera, so
// that its sides stay upright on the screen. UV2.y: how far the wind moves it.
void vertex() {
    VERTEX += (INV_VIEW_MATRIX[1].xyz - vec3(0.0, 1.0, 0.0)) * UV2.x;
    VERTEX.x += UV2.y * (sin(TIME * 1.7 + VERTEX.z * 0.9 + VERTEX.x) + 0.4 * sin(TIME * 4.3 + VERTEX.z * 2.3));
}

void fragment() {
    vec4 colour = texture(paint, UV);
    ALBEDO = mix(colour.rgb * COLOR.rgb, air, 1.0 - exp(-max(0.0, length(VERTEX) - 12.0) * haze));
    ALPHA = colour.a;
    if (mound) {
        float side = clamp(min(UV.x, 1.0 - UV.x) / 0.3, 0.0, 1.0);
        float ragged = 0.05 * abs(sin(UV.x * 74.0)) + 0.025 * abs(sin(UV.x * 191.0 + 1.0));
        ALPHA *= step(1.0 - smoothstep(-0.12, 1.0, side) * 1.12 - ragged * (1.0 - side), UV.y);
    }
    ALPHA_SCISSOR_THRESHOLD = 0.45;
}
