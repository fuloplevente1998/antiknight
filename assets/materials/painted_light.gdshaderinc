// Daylight of the painted 3D view, shared by the ground, the traps and the
// standing pictures so that they all sit in the same light. The values of each
// stage come from scripts/side_world_light.gd; the side view never uses this.
#include "res://assets/materials/painted_ink.gdshaderinc"

uniform sampler2D drift : filter_linear_mipmap, repeat_enable;
uniform vec3 air : source_color = vec3(0.6);
uniform vec3 glow : source_color = vec3(0.8); // The air towards the sun.
uniform vec3 sunlit = vec3(1.42); // Colour of a place in the sun ...
uniform vec3 gloom = vec3(1.0); // ... and in the shade.
uniform vec3 sunward = vec3(-0.24, 0.82, 0.52);
uniform float haze = 0.006;
uniform float low = 0.0; // Mist lying on the ground.
uniform float dapple = 0.0; // Wandering shadows of clouds and tree crowns.
uniform float ember = 0.0; // How far painted fire and lava outshine the rest.

// Share of the sun that reaches a place. A standing picture takes the shadow
// its place on the ground has, seen along the light.
float sunshine(vec3 at) {
    vec2 spot = at.xz - sunward.xz * (at.y / sunward.y);
    float cloud = texture(drift, spot * 0.021 + TIME * vec2(0.005, -0.007)).g;
    float crown = texture(drift, spot * 0.083 + sin(TIME * 0.5) * 0.006).b;
    return 1.0 - dapple * smoothstep(0.4, 0.68, cloud * 0.62 + crown * 0.38);
}

// The same for a whole corner of a standing picture: far fewer look-ups.
float sunshine_corner(vec3 at) {
    vec2 spot = at.xz - sunward.xz * (at.y / sunward.y);
    float cloud = textureLod(drift, spot * 0.021 + TIME * vec2(0.005, -0.007), 2.0).g;
    float crown = textureLod(drift, spot * 0.083 + sin(TIME * 0.5) * 0.006, 2.0).b;
    return 1.0 - dapple * smoothstep(0.4, 0.68, cloud * 0.62 + crown * 0.38);
}

// Colour of the air in front of a place and, in a, how much of it there is.
vec4 mist(vec3 at, vec3 eye) {
    vec3 ray = at - eye;
    float far = length(ray);
    float thick = haze * max(0.0, far - 12.0) + low * exp(-max(at.y, 0.0) * 0.55) * smoothstep(7.0, 60.0, far);
    float toward = max(0.0, dot(ray, normalize(vec3(sunward.x, 0.0, sunward.z))) / far);
    toward *= toward;
    return vec4(mix(ink(air), ink(glow), toward * toward * toward), 1.0 - exp(-thick));
}

// The dark parts of a picture take the whole light, its painted highlights
// keep their own brightness: nothing burns out.
vec3 spare(vec3 light, vec3 colour, float most) {
    float bright = smoothstep(0.12, 0.6, dot(colour, vec3(0.3, 0.55, 0.15)));
    return mix(light, min(light, vec3(most)), bright);
}

// Painted embers, lava and lit windows: red well above blue, and bright.
vec3 burn(vec3 colour) {
    float hot = smoothstep(0.45, 0.95, colour.r - colour.b) * ember;
    return colour * hot * (1.0 + 0.22 * sin(TIME * 2.1 + colour.g * 9.0));
}
