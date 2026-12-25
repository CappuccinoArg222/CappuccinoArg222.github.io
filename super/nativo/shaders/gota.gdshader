shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vw; varying vec3 vn; // gotas de sangre o de agua
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() { ALBEDO = sal_(alumbraG(COLOR.rgb, vw, normalize(vn), .95, 0.0, CAMERA_POSITION_WORLD)); }
