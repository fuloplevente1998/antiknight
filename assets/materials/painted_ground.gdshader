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
// What grows (or lies) on ledges. COLOR.a: depth below the ledge, one at 8 m.
uniform sampler2D moss : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cover : filter_linear_mipmap, repeat_enable;
uniform vec3 moss_wash : source_color = vec3(1.0);
uniform float moss_gain = 0.0; // None where it is zero.

varying vec3 place;
varying float level;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    level = abs(NORMAL.y);
}

void fragment() {
    vec3 picture = ink(texture(paint, UV).rgb);
    // The route runs along U: a stone darker towards the sun turns to it.
    vec2 toward = mix(vec2(sunward.z, -sunward.y) * 0.8, sunward.zx, step(0.5, level));
    float ahead = ink(texture(paint, UV + toward * 0.006).rgb).g;
    float bump = clamp((picture.g - ahead) * relief, -0.45, 0.6);
    vec3 colour = picture * COLOR.rgb * ink(wash) * gain;
    if (moss_gain > 0.0 && COLOR.a < 0.2) {
        vec2 spot = mix(place.zy, place.zx, step(0.5, level));
        float patch = texture(cover, place.zx * 0.11 + 0.3).r;
        float blade = ink(texture(moss, spot * 0.45).rgb).g;
        // Thick on top, hanging over the edge in ragged tongues below it.
        float tongue = -0.14 + 0.62 * smoothstep(0.35, 0.8, patch) * (0.5 + 0.5 * sin(place.z * 3.1 + 2.0 * sin(place.z * 1.3)));
        float grown = tongue - COLOR.a * 8.0 + (blade - 0.25) * 0.5;
        float over = smoothstep(0.0, 0.05, grown);
        colour *= 1.0 - 0.35 * smoothstep(-0.12, 0.0, grown) * (1.0 - over);
        colour = mix(colour, ink(texture(moss, spot * 0.45).rgb) * ink(moss_wash) * moss_gain * mix(0.55, 0.85, COLOR.r), over * 0.9);
    }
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
