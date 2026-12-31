shader_type canvas_item;
// Night or thick mist over the whole picture, open round up to eight lights.
render_mode unshaded;

const int MOST = 8;
uniform vec4 veil : source_color = vec4(0.01, 0.015, 0.04, 0.85);
uniform vec4 warmth : source_color = vec4(1.0, 0.55, 0.2, 0.16);
uniform vec4 lights[MOST]; // Place in pixels, reach in pixels, strength.
uniform int count = 0;
uniform float strength = 1.0;

void fragment() {
    float dark = 1.0;
    float warm = 0.0;
    for (int i = 0; i < count; i++) {
        float near = distance(FRAGCOORD.xy, lights[i].xy) / max(lights[i].z, 1.0);
        float open = (1.0 - smoothstep(0.35, 1.0, near)) * lights[i].w;
        dark *= 1.0 - open;
        warm = max(warm, open * near * 1.6);
    }
    float cover = veil.a * strength * dark;
    float glow = warmth.a * warm * (1.0 - cover);
    COLOR = vec4(mix(veil.rgb, warmth.rgb, glow / max(glow + cover, 0.001)), cover + glow);
}
