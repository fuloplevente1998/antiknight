shader_type spatial;
// The modelled flame of the fire bowls keeps its painted colours and sways.
render_mode unshaded, shadows_disabled;

void vertex() {
    float lift = max(VERTEX.y - 1.55, 0.0);
    float phase = MODEL_MATRIX[3].z * 1.7;
    VERTEX.x += (sin(TIME * 6.0 + VERTEX.y * 5.0 + phase) + 0.5 * sin(TIME * 10.7 + VERTEX.y * 8.0)) * 0.09 * lift;
    VERTEX.y += sin(TIME * 8.3 + phase) * 0.07 * lift;
}

void fragment() {
    ALBEDO = COLOR.rgb * vec3(1.0, 0.82, 0.8);
}
