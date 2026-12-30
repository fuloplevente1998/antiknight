// The phone renderer mixes light by its physical strength, the fallback renderer
// as paint on a screen. All painted light is mixed as paint, so that both show
// the same picture: ink() takes a colour in, dye() hands the result back.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 ink(vec3 colour) {
    return colour;
}

vec3 dye(vec3 paint) {
    return paint;
}

// Light added on top of what is already there; under: how bright that is.
vec3 add(vec3 light, vec3 under) {
    return light;
}
#else
vec3 ink(vec3 colour) {
    return sqrt(colour);
}

vec3 dye(vec3 paint) {
    return paint * paint;
}

vec3 add(vec3 light, vec3 under) {
    return light * (light + 2.0 * under);
}
#endif
