shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vw; varying vec3 vn; varying vec3 vo; varying vec3 no; varying vec4 vc; // cosas sueltas: marca 255 = malla vieja, se toma como metal
void vertex() { vo = VERTEX; no = normal_(CUSTOM0.y); vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * no; vc = vec4(crudo(CUSTOM0.x) * COLOR.rgb, CUSTOM0.z > 200.0 ? 2.0 : CUSTOM0.z); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(tiembla(vw), 1.0); }
void fragment() { float m = floor(vc.a + .5); if (m > 8.5) { ALBEDO = sal_(min(vc.rgb * 1.5, vec3(1.0))); } else { vec2 tb; vec3 o = normalize(no); vec3 r = relieve(vo, o, m, 2.0, m == 1.0 ? .3 : (m == 2.0 ? .42 : .65), tb); ALBEDO = sal_(alumbraG(vc.rgb * tb.x, vw, normalize(normalize(vn) + normalize(mat3(MODEL_MATRIX)[1]) * 0.0 + mat3(MODEL_MATRIX) * (r - o)), tb.y, 0.0, CAMERA_POSITION_WORLD)); } }
