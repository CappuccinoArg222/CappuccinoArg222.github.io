shader_type spatial; render_mode unshaded, blend_mix, cull_front, depth_draw_never;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap, repeat_enable; uniform float lejos = .5; varying vec2 u;
void vertex() { u = UV; }
void fragment() { vec4 c = texture(t, u * vec2(2.0, 1.0)); ALBEDO = sal_(mix(lin(c.rgb) * mix(1.0, .16, ambiente.y), horizonte(), clamp(lejos + u.y * .3 - .1, 0.0, 1.0)) + ambiente.w * .2); ALPHA = c.a; }
