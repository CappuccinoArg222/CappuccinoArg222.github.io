shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic; uniform float brilla = 0.0; uniform float alfa = 1.0; varying vec3 vw; varying vec3 vn;
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * vec3(0.0, 0.0, 1.0); }
void fragment() { vec4 c = texture(t, UV); ALBEDO = brilla > .5 ? c.rgb : alumbra(lin(c.rgb) * 1.6, vw, vn, 0.0, CAMERA_POSITION_WORLD); ALPHA = c.a * alfa; }
