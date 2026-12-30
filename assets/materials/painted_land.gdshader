shader_type spatial;
// The land beside the route: a painted tile, worn bare in patches and along
// the kerb, with broad light, shade and dry spots so that no tile repeats.
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cover : filter_linear_mipmap, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform vec3 under_wash : source_color = vec3(1.0);
uniform vec3 dry : source_color = vec3(1.0); // Colour of the dry spots.
uniform float gain = 1.0;
uniform float bare = 0.3; // Share of the land without growth.
uniform float edge = 2.75; // Where the walkway ends.
uniform vec3 air : source_color = vec3(0.6);
uniform float haze = 0.006;
uniform float shade = 0.42;
varying float away;

void vertex() {
    away = abs((MODEL_MATRIX * vec4(VERTEX, 1.0)).x) - edge;
}

void fragment() {
    float mist = 1.0 - exp(-max(0.0, length(VERTEX) - 12.0) * haze);
    vec3 broad = texture(cover, UV * 0.21).rgb;
    vec3 fine = texture(paint, UV).rgb;
    // The growth ends ragged: tall, light blades reach furthest into the soil.
    float worn = broad.r + 0.5 * exp(-max(away, 0.0) * 2.6) - 1.0 + bare + 0.16 - fine.g * 0.4;
    vec3 colour = mix(fine * wash, fine * dry, smoothstep(0.5, 0.95, broad.b));
    colour = mix(colour, texture(under, UV * 1.3).rgb * under_wash, smoothstep(-0.03, 0.05, worn));
    colour *= COLOR.rgb * gain * mix(0.76, 1.2, broad.g);
    ALBEDO = colour * shade * (1.0 - mist);
    EMISSION = mix(colour * (1.0 - shade), air, mist);
}

void light() {
    if (LIGHT_IS_DIRECTIONAL) {
        DIFFUSE_LIGHT += vec3(ATTENUATION);
    }
}
