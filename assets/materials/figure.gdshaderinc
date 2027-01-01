// A modelled foe, captain or thing: lit by the stage's sun, with the same glow
// before a blow and flash after one as the painted cards of the side view.
uniform sampler2D colour : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D surface : filter_linear_mipmap, repeat_disable;
uniform float lift = 1.0;
instance uniform vec3 shade = vec3(1.0);
instance uniform float glow : hint_range(0.0, 1.0) = 0.0;
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float fade : hint_range(0.0, 1.0) = 1.0;

float grain(vec2 at) {
    return fract(sin(dot(floor(at), vec2(12.9898, 78.233)))*43758.5453);
}

void fragment() {
#ifdef FADING
    if (grain(UV*180.0) >= fade) {
        discard;
    }
#endif
    vec3 paint = texture(colour, UV).rgb*shade*lift;
    vec3 worn = texture(surface, UV).rgb;
    float edge = pow(1.0-clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
    ALBEDO = mix(paint, vec3(1.0, 0.86, 0.72), flash*0.5);
    ROUGHNESS = worn.g;
    METALLIC = worn.b*0.6; // Nothing is mirrored here: full metal would be black.
    EMISSION = vec3(1.0, 0.42, 0.12)*glow*(0.05+edge*0.75);
}
