shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform vec3 pared = vec3(1.0); varying vec3 vw; varying vec3 vn; varying vec4 vc;
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * normal_(CUSTOM0.y); vc = vec4(crudo(CUSTOM0.x), CUSTOM0.z / 255.0); vc.rgb *= COLOR.rgb; }
void fragment() { ALBEDO = alumbra(vc.rgb * (vc.a < .5 ? pared : vec3(1.0)), vw, vn, 0.0, CAMERA_POSITION_WORLD); }
