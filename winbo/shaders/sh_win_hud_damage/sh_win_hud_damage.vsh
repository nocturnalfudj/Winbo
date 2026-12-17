attribute vec3 in_Position;
attribute vec4 in_Colour;

varying vec2 v_pos;
varying float v_alpha;

void main() {
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
    v_pos = in_Position.xy;
    v_alpha = in_Colour.a;
}
