shader_type spatial;
// The moat of the 3D view: painted water that behaves like water, or lava.
// UV: place in units of six metres. UV2.x: metres to the nearest shore.
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform bool lava = false;
uniform vec3 tint = vec3(1.0);
varying vec3 place;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float pace = lava ? 0.35 : 1.0;
    vec2 at = place.xz;
    // Two swells and a fine ripple cross each other.
    vec3 one = texture(drift, at * 0.055 + TIME * pace * vec2(0.011, 0.017)).rgb;
    vec3 two = texture(drift, at.yx * 0.097 - TIME * pace * vec2(0.019, 0.009)).rgb;
    vec3 fine = texture(drift, at * 0.31 + TIME * pace * vec2(-0.035, 0.027)).rgb;
    vec3 eye = CAMERA_POSITION_WORLD - place;
    float far = length(eye);
    eye /= far;
    vec4 fog = mist(place, CAMERA_POSITION_WORLD);
    float shore = UV2.x;
    vec3 colour;
    if (lava) {
        vec2 spot = UV * 0.8 + (vec2(one.r, two.g) - 0.5) * 0.12;
        colour = ink(texture(paint, vec2(spot.x, 0.25 + 0.5 * abs(fract(spot.y * 0.5) * 2.0 - 1.0))).rgb);
        colour *= 1.15 + 0.9 * smoothstep(0.75, 1.25, one.r + two.g) + 0.15 * sin(TIME * 1.7 + place.x);
        // Cooling crust along the banks.
        colour *= mix(0.4, 1.0, smoothstep(0.0, 0.7, shore + (fine.g - 0.5) * 0.7));
    } else {
        // The colour of the painted moat, taken as a whole: no brush strokes to repeat.
        vec3 body = ink(textureLod(paint, vec2(0.37, 0.55), 6.0).rgb) * tint;
        vec3 bright = ink(textureLod(paint, vec2(0.37, 0.16), 5.0).rgb) * tint;
        vec3 small = texture(drift, at.yx * 0.83 + TIME * vec2(0.051, -0.043)).rgb;
        float calm = 1.0 / (1.0 + far * 0.07);
        vec2 slope = (one.rg + two.gr - 1.0) * 0.2 + ((fine.rg - 0.5) * 0.3 + (small.rg - 0.5) * 0.26) * calm;
        vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
        float facing = clamp(dot(normal, eye), 0.0, 1.0);
        float deep = smoothstep(0.0, 2.6, shore + (one.b - 0.5) * 0.8);
        // Clear over the bed by the banks, dark and rich in the middle.
        colour = mix(mix(bright, body, 0.35) * 0.8, body * 0.42, deep);
        // Net of light on the bed.
        float net = 1.0 - abs(one.g + fine.r - 1.0) * 5.0;
        colour += bright * max(net, 0.0) * mix(0.34, 0.1, deep) * sunlit;
        colour *= mix(gloom, sunlit, sunshine(place)) * 0.78;
        // The flatter the look, the more of the sky lies on it.
        vec3 back = reflect(-eye, normal);
        back.y = abs(back.y);
        float toward = max(0.0, dot(back, normalize(sunward)));
        vec3 sky = mix(ink(air) * mix(0.92, 0.6, back.y), ink(glow), 0.6 * pow(toward, 5.0));
        float mirror = 0.05 + 0.95 * pow(1.0 - facing, 4.0);
        colour = mix(colour, sky, clamp(mirror, 0.0, 0.68));
        // The sun breaks up on the ripples.
        float spark = smoothstep(0.64, 0.74, small.g * 0.6 + fine.r * 0.4) * smoothstep(0.7, 0.97, toward);
        // Right before the camera the glints would grow into flakes.
        spark *= smoothstep(4.0, 14.0, far);
        colour += ink(glow) * (pow(toward, 220.0) * 1.2 + spark * 0.9) * (1.0 - fog.a);
        // Foam runs up the bank and falls back.
        float surge = shore - 0.16 - 0.12 * sin(TIME * 0.9 + place.x * 0.7 + one.r * 6.0);
        float lace = smoothstep(0.42, 0.62, fine.r * 0.6 + two.b * 0.5);
        float foam = (1.0 - smoothstep(0.0, 0.16, surge)) + (1.0 - smoothstep(0.05, 0.75, surge)) * lace * 0.75;
        colour = mix(colour, mix(bright, vec3(1.0), 0.6) * mix(gloom, sunlit, 0.6) * 0.72, clamp(foam, 0.0, 0.85));
    }
    ALBEDO = dye(mix(colour, fog.rgb, fog.a));
}
