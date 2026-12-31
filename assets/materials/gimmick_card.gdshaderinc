// Pictures of the moving parts (scripts/gimmick.gd). One material a picture;
// what differs from card to card is set on the card itself.
#include "res://assets/materials/painted_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform bool scenic = false; // Lit and hazed like the 3D scenery.
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable; // This stage's wall.
uniform vec2 stones = vec2(0.0); // Metres one wall picture covers; 0: keep the paint.
instance uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
instance uniform float floor_y = -1000.0; // Hidden below this height.
instance uniform float roof_y = 1000.0; // ... and above this one.
instance uniform float fade = 1.0;
instance uniform float shine = 1.0;

varying float high;
varying vec3 place;
varying vec2 lies;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    high = place.y;
    lies = VERTEX.xy + vec2(0.0, VERTEX.z);
}

vec4 picture(vec2 spot, vec3 eye) {
    vec4 colour = texture(paint, region.xy + spot * region.zw);
    if (stones.x > 0.0) {
        // Built of this stage's own stone; the picture gives shape and cracks.
        float depth = dot(colour.rgb, vec3(0.3, 0.5, 0.2));
        colour.rgb = texture(stone, lies / stones).rgb * clamp(0.3 + depth * 9.0, 0.3, 1.25);
    }
    if (scenic) {
        colour.rgb = ink(colour.rgb);
        vec3 lit = colour.rgb * shine;
        vec3 light = mix(gloom, sunlit, 0.7) * 0.72;
        vec4 fog = mist(place, eye);
        colour.rgb = dye(mix(lit * spare(light, lit, 1.08) + burn(colour.rgb), fog.rgb, fog.a));
    } else {
        colour.rgb *= shine;
    }
    colour.a *= fade * step(floor_y, high) * step(high, roof_y);
    return colour;
}
