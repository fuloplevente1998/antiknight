shader_type spatial;
// Side-view paintings baked onto plain 3D surfaces. The picture sets the
// colour; the sun only adds the shadows of the hero and the guards.
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform vec3 air : source_color = vec3(0.6);
uniform float haze = 0.006;
uniform float shade = 0.42; // Share of the light a cast shadow takes away.

void fragment() {
    float mist = 1.0 - exp(-max(0.0, length(VERTEX) - 12.0) * haze);
    vec3 colour = texture(paint, UV).rgb * COLOR.rgb * wash * gain;
    ALBEDO = colour * shade * (1.0 - mist);
    EMISSION = mix(colour * (1.0 - shade), air, mist);
}

void light() {
    if (LIGHT_IS_DIRECTIONAL) {
        DIFFUSE_LIGHT += vec3(ATTENUATION);
    }
}
