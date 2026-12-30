// Ground that takes the shadows of the hero, the guards and the traps.
// The fill light of the characters stands lower than any sun and is left out.
void light() {
    if (LIGHT_IS_DIRECTIONAL && dot(LIGHT, VIEW_MATRIX[1].xyz) > 0.4) {
        DIFFUSE_LIGHT += vec3(ATTENUATION);
    }
}
