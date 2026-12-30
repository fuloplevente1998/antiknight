shader_type spatial;
// Beds and edges of the traps in the 3D view, laid of the stones of the
// walkway: the same picture in the same place, so that only the spikes stand out.
render_mode ambient_light_disabled, specular_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform vec2 size = vec2(7.0, 3.2); // Metres of one repeat, along and across.
uniform bool rides = false; // A bed that moves carries its stones along.
uniform float below = 100.0; // As a second coat: only up to this height of the model.

varying vec3 spot;
varying vec3 place;
varying float height;
varying vec3 facing;

void vertex() {
    height = VERTEX.y;
    VERTEX += NORMAL * (below < 10.0 ? 0.004 : 0.0);
    spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    place = spot;
    if (rides) {
        spot.z -= MODEL_MATRIX[3].z;
    }
    facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    if (height > below) {
        discard;
    }
    vec3 side = abs(facing);
    vec2 at = vec2(spot.z, spot.x); // From above exactly as the walkway.
    if (side.z > max(side.x, side.y)) {
        at = vec2(spot.x, spot.y);
    } else if (side.x > side.y) {
        at = vec2(spot.z, spot.y);
    }
    float light = facing.y > 0.5 ? 0.96 : mix(0.66, 0.8, side.y);
    vec3 colour = ink(texture(paint, at / size).rgb * wash) * gain * light;
    vec4 fog = mist(place, CAMERA_POSITION_WORLD);
    vec3 shade = mix(colour * gloom, fog.rgb, fog.a);
    vec3 lift = max(colour * (spare(sunlit, colour, 1.24) - gloom), 0.0) * sunshine(place) * (1.0 - fog.a);
    EMISSION = dye(shade);
    ALBEDO = dye(shade + lift) - EMISSION;
}

#include "res://assets/materials/painted_sun.gdshaderinc"
