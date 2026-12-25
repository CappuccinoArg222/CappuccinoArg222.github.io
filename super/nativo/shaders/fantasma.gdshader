shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform vec4 c = vec4(1.0); varying vec3 vc;
void vertex() { vc = crudo(CUSTOM0.x); }
void fragment() { ALBEDO = sal_(min(vc * 1.4 + .12, vec3(1.0))) * c.rgb; ALPHA = .6; }
