shader_type spatial;
// The land beside the route: a painted tile, worn bare in patches and along
// the kerb, with broad light, shade and dry spots so that no tile repeats.
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cover : filter_linear_mipmap, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform vec3 under_wash : source_color = vec3(1.0);
uniform vec3 dry : source_color = vec3(1.0); // Colour of the dry spots.
uniform float gain = 1.0;
uniform float bare = 0.3; // Share of the land without growth.
uniform float edge = 2.75; // Where the walkway ends.
uniform float wall = 5.65; // From there to the foot of the outer wall.
uniform float relief = 0.0;
varying float away;
varying vec3 place;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    away = abs(place.x) - edge;
}

void fragment() {
    vec3 broad = texture(cover, UV * 0.21).rgb;
    vec3 fine = ink(texture(paint, UV).rgb);
    // The growth ends ragged: tall, light blades reach furthest into the soil.
    float worn = broad.r + 0.5 * exp(-max(away, 0.0) * 2.6) - 1.0 + bare + 0.16 - fine.g * 0.4;
    worn += step(away, -0.01) * 4.0; // The face of a gap below the walkway is bare soil.
    // COLOR.a falls to zero four metres down a gap: the growth hangs over its
    // rim in blades and the soil spreads to both sides without a straight line.
    worn += smoothstep(0.05, 0.9, (1.0 - COLOR.a) * 4.0) * max(1.5 - max(away, 0.0) * 0.5, 0.0);
    vec3 colour = mix(fine * ink(wash), fine * ink(dry), smoothstep(0.5, 0.95, broad.b));
    colour = mix(colour, ink(texture(under, UV * 1.3).rgb * under_wash), smoothstep(-0.03, 0.05, worn));
    colour *= COLOR.rgb * gain * mix(0.76, 1.2, broad.g);
    // The land lies in the shade at the foot of the wall and of the kerb.
    colour *= 1.0 - 0.42 * exp(-abs(away - wall) * 1.5) - 0.2 * exp(-max(away, 0.0) * 4.0);
    // Its light and dark are taken for a relief: what darkens towards the sun faces it.
    float ahead = ink(texture(paint, UV - sunward.xz * 0.008).rgb).g;
    float bump = clamp((fine.g - ahead) * relief * 1.3, -0.4, 0.6);
    vec4 fog = mist(place, CAMERA_POSITION_WORLD);
    vec3 shade = mix(colour * gloom, fog.rgb, fog.a);
    vec3 lift = max(colour * (spare(sunlit, colour, 1.24) * (1.0 + bump) - gloom), 0.0) * sunshine(place) * (1.0 - fog.a);
    EMISSION = dye(shade);
    ALBEDO = dye(shade + lift) - EMISSION;
}

#include "res://assets/materials/painted_sun.gdshaderinc"
