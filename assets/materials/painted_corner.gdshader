shader_type spatial;
// End of a wall in the side view. The picture ends in a straight line; here
// every stone gets its own rounded, slightly shifted outer end.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec2 size = vec2(2.0, 5.0); // Metres of the picture.
uniform float crown = 0.2; // Growth or snow over the first stone, metres.
uniform vec3 daylight = vec3(1.0); // side_daylight.gd
uniform float joint = 0.2; // Lower edge of the first stone, share of the height.

float chance(float n) {
    return fract(sin(n * 91.7 + 3.1) * 4373.5);
}

void fragment() {
    vec4 colour = texture(paint, UV);
    float in_wall = UV.x * size.x;
    float down = UV.y * size.y;
    float first = joint * size.y;
    float tall = (1.0 - joint) * 0.2 * size.y;
    bool cap = down < first;
    float row = cap ? 0.0 : floor((down - first) / tall) + 1.0;
    float above = cap ? down - crown * 0.55 : fract((down - first) / tall) * tall;
    float below = cap ? first - down : tall - above;
    float curve = cap ? 0.24 : 0.13;
    float inset = cap ? 0.0 : 0.05 + 0.07 * chance(row);
    vec2 bend = vec2(max(0.0, curve - max(above, 0.0)), max(0.0, 0.13 - below) * curve / 0.13);
    float over = min(max(bend.x, bend.y), curve);
    inset += curve - sqrt(curve * curve - over * over);
    inset += 0.012 * sin(down * 23.0 + row) + 0.008 * sin(down * 61.0);
    float soft = fwidth(in_wall) + 0.004;
    // The stone turns away from the light towards its end.
    float turn = clamp((in_wall - inset) / 0.34, 0.0, 1.0);
    vec3 light = COLOR.rgb;
    if (!OUTPUT_IS_SRGB) {
        light = mix(pow((light + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), light * (1.0 / 12.92), lessThan(light, vec3(0.04045)));
    }
    ALBEDO = colour.rgb * light * mix(0.42, 1.0, sqrt(turn)) * daylight;
    ALPHA = colour.a * COLOR.a * smoothstep(-soft, soft, in_wall - inset);
}
