shader_type spatial;
// The flagstones of the 3D view. They are laid on a plain surface; a second
// picture holds their form, so that the joints sink in, every stone turns its
// worn edges to the sun and throws a short shadow into the joint behind it.
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D form : filter_linear_mipmap_anisotropic, repeat_enable; // Slope along and across, height, softened height.
uniform vec3 wash : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float relief = 0.0;
uniform float wet = 0.0; // Sheen of damp or frozen stone against the light.
uniform float span = 4.4; // Metres of one repeat.
uniform float deep = 0.07; // Metres from the highest stone down to the joints.
uniform sampler2D cracks : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // Distance to the next crack by UV2; the vertex alpha says how far they gape.

varying vec3 place;
varying float flat_; // 0 on the front of a step.

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    flat_ = NORMAL.y;
}

void fragment() {
    vec3 ray = place - CAMERA_POSITION_WORLD;
    float far = length(ray);
    // Look down into the joints: only where they are more than a pixel wide.
    float close = (1.0 - smoothstep(10.0, 24.0, far)) * flat_;
    vec2 slant = ray.zx / max(-ray.y, far * 0.16) * deep / span * close;
    // Sizes on the screen come from the plain surface: where the view jumps from
    // a stone into a joint, the pictures would otherwise turn blocky. The view
    // sinks in along a softened form, so the edges of the stones stay whole.
    vec2 right = dFdx(UV);
    vec2 down = dFdy(UV);
    vec2 at = UV;
    for (int i = 0; i < 2; i++) {
        at = UV + slant * (1.0 - textureLod(form, at, 0.0).a);
    }
    vec3 shape = textureGrad(form, at, right * 1.6, down * 1.6).rgb;
    vec2 slope = (shape.rg - 0.5) * 3.0 * (0.36 + 0.3 * relief);
    vec3 normal = normalize(vec3(slope.y, 1.0, slope.x));
    vec3 picture = ink(textureGrad(paint, at, right, down).rgb);
    // A higher stone towards the sun covers what lies behind it.
    float cover = textureGrad(form, at + sunward.zx / sunward.y * deep * 0.7 / span, right * 2.0, down * 2.0).b - shape.b;
    float hidden = smoothstep(0.12, 0.5, cover) * 0.5 * flat_;
    float bump = clamp(dot(normal, sunward) / sunward.y - 1.0, -0.42, 0.45) * flat_;
    float hollow = mix(0.72, 1.0, smoothstep(0.05, 0.6, shape.b));
    vec3 colour = picture * COLOR.rgb * ink(wash) * gain * hollow;
    float gape = (1.0 - COLOR.a) * 0.42 - texture(cracks, UV2).r;
    colour *= mix(1.0, 0.12, smoothstep(-0.05, 0.05, gape)) * (1.0 + 0.22 * smoothstep(-0.16, -0.05, gape) * (1.0 - smoothstep(-0.05, 0.0, gape)));
    vec4 fog = mist(place, CAMERA_POSITION_WORLD);
    float graze = 1.0 - clamp(-ray.y / far, 0.0, 1.0);
    vec3 sheen = ink(glow) * wet * graze * graze * graze * (0.25 + bump + picture.g) * hollow;
    // Edges that look up to the sky or away from it, also out of the sun.
    float sky = 1.0 + (normal.z * -0.35 + (normal.y - 1.0) * 0.5) * flat_;
    float sun = sunshine(place) * (1.0 - hidden);
    vec3 shade = mix(colour * gloom * sky, fog.rgb, fog.a);
    vec3 lift = max(colour * (spare(sunlit, colour, 1.24) * (1.0 + bump) - gloom * sky) + sheen, 0.0) * sun * (1.0 - fog.a);
    EMISSION = dye(shade);
    ALBEDO = dye(shade + lift) - EMISSION; // What a cast shadow takes away.
}

#include "res://assets/materials/painted_sun.gdshaderinc"
