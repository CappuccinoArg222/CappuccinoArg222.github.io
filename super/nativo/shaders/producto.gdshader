shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D colores : source_color, filter_nearest; varying vec3 vw; varying vec3 vn; varying vec4 vc; varying vec2 vl;
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * normal_(CUSTOM0.y); vc = vec4(crudo(CUSTOM0.x), CUSTOM0.z / 255.0); int i = int(INSTANCE_CUSTOM.x + .5); float m = CUSTOM0.z / 60.0; vl = (clamp(UV, .012, .988) + vec2(float(i % 10), float(i / 10))) / 10.0;
	if (m < .5) { vc = vec4(COLOR.rgb, 1.0); } else { vc = vec4((m > 1.5 && m < 2.5 ? vc.rgb : lin(texelFetch(colores, ivec2(i, m < 1.5 ? 1 : 0), 0).rgb)) * COLOR.rgb, 0.0); } }
void fragment() { ALBEDO = sal_(alumbraG(vc.a > .5 ? lin(texture(atlas, vl).rgb) * vc.rgb : vc.rgb, vw, normalize(vn), .5, .45, CAMERA_POSITION_WORLD)); }
