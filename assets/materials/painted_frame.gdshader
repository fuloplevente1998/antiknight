shader_type spatial;
// Beds and edges of the traps in the 3D view, laid of the stones of the
// walkway: the same picture in the same place, so that only the spikes stand out.
render_mode ambient_light_disabled, specular_disabled, fog_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform vec3 air : source_color = vec3(0.6);
uniform float haze = 0.006;
uniform float shade = 0.42;
uniform vec2 size = vec2(7.0, 3.2); // Metres of one repeat, along and across.
uniform bool rides = false; // A bed that moves carries its stones along.
uniform float below = 100.0; // As a second coat: only up to this height of the model.

varying vec3 spot;
varying float height;
varying vec3 facing;

void vertex() {
    height = VERTEX.y;
    VERTEX += NORMAL * (below < 10.0 ? 0.004 : 0.0);
    spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
    float mist = 1.0 - exp(-max(0.0, length(VERTEX) - 12.0) * haze);
    vec3 colour = texture(paint, at / size).rgb * wash * gain * light;
    ALBEDO = colour * shade * (1.0 - mist);
    EMISSION = mix(colour * (1.0 - shade), air, mist);
}

void light() {
    if (LIGHT_IS_DIRECTIONAL) {
        DIFFUSE_LIGHT += vec3(ATTENUATION);
    }
}
