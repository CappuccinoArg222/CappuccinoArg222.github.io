shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vw; varying vec3 vn;
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * (NORMAL / vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2]))); }
void fragment() { ALBEDO = alumbra(vec3(.275, .145, .065), vw, vn, 0.0, CAMERA_POSITION_WORLD); }
