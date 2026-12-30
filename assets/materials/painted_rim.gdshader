shader_type spatial;
// The painted iron bed of a trap in the side view, coloured by the stones of
// the walkway: the picture keeps its shape and shading, the wall gives the hue.
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D wall : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(7.0, 3.2); // Metres of one repeat of the wall.
uniform float middle = 0.05; // Mean brightness of the picture.

varying vec3 spot;

void vertex() {
    spot = mat3(MODEL_MATRIX) * VERTEX;
}

void fragment() {
    vec4 picture = texture(paint, UV);
    float light = sqrt(dot(picture.rgb, vec3(0.3, 0.59, 0.11)) / middle);
    ALBEDO = texture(wall, vec2(spot.z, -spot.y) / size).rgb * clamp(mix(0.35, 0.85, light), 0.35, 1.15);
    ALPHA = picture.a;
}
