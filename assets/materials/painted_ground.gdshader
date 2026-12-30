shader_type spatial;
// Side-view paintings baked onto plain 3D surfaces. The picture sets the
// colour, its light and dark also the relief; the sun adds the shadows.
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float relief = 0.0;
uniform float wet = 0.0; // Sheen of damp or frozen stone against the light.

varying vec3 place;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 picture = ink(texture(paint, UV).rgb);
    // The walkway runs along U: a stone darker towards the sun turns to it.
    float ahead = ink(texture(paint, UV + sunward.zx * 0.006).rgb).g;
    float bump = clamp((picture.g - ahead) * relief, -0.45, 0.6);
    vec3 colour = picture * COLOR.rgb * ink(wash) * gain;
    vec4 fog = mist(place, CAMERA_POSITION_WORLD);
    float graze = 1.0 - clamp((CAMERA_POSITION_WORLD.y - place.y) / length(CAMERA_POSITION_WORLD - place), 0.0, 1.0);
    vec3 sheen = ink(glow) * wet * graze * graze * graze * (0.25 + bump + picture.g);
    float sun = sunshine(place);
    vec3 shade = mix(colour * gloom + burn(picture), fog.rgb, fog.a);
    vec3 lift = max(colour * (spare(sunlit, colour, 1.24) * (1.0 + bump) - gloom) + sheen, 0.0) * sun * (1.0 - fog.a);
    EMISSION = dye(shade);
    ALBEDO = dye(shade + lift) - EMISSION; // What a cast shadow takes away.
}

#include "res://assets/materials/painted_sun.gdshaderinc"
