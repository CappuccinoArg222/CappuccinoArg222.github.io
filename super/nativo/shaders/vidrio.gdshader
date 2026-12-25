shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vw; varying vec3 vn; varying vec4 vc;
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * normal_(CUSTOM0.y); vc = vec4(crudo(CUSTOM0.x), CUSTOM0.z / 255.0); }
void fragment() { ALBEDO = alumbra(vc.rgb, vw, vn, 0.0, CAMERA_POSITION_WORLD); ALPHA = .2; }
