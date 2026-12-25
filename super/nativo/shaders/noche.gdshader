shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vc;
void vertex() { vc = crudo(CUSTOM0.x); }
void fragment() { ALBEDO = sal_(vc); ALPHA = max(ambiente.y, ambiente.z * .5); }
