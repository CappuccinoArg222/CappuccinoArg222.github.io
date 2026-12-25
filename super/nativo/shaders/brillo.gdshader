shader_type spatial; render_mode unshaded, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vc; uniform float fuerza = 1.0;
void vertex() { vc = crudo(CUSTOM0.x) * COLOR.rgb * fuerza; }
void fragment() { ALBEDO = sal_(min(vc, vec3(1.0))); }
