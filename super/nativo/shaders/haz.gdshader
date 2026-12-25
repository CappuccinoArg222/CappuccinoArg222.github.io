shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform float foco = 0.0; varying float v;
void vertex() { v = foco > .5 ? 1.0 - UV.y : UV.x; }
void fragment() { ALBEDO = foco > .5 ? vec3(1.0, .9, .65) * v * v * .22 * (.25 + max(ambiente.y, ambiente.z * .6)) : mix(vec3(1.0, .74, .42), vec3(.6, .9, .35), ambiente.z) * v * (1.0 - ambiente.y) * .55 + ambiente.w * v * .6; }
