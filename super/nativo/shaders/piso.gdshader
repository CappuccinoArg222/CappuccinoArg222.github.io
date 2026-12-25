shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D piso : source_color, filter_linear_mipmap_anisotropic, repeat_enable; global uniform sampler2D pintura_piso : filter_linear; varying vec3 vw;
void vertex() { vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 a = lin(texture(piso, vw.xz * .5).rgb); vec4 pq = texture(pintura_piso, vec2(vw.x, -vw.z) / 20.48); a = mix(a, lin(pq.rgb) * (.7 + .3 * a.g * 2.0), pq.a * .88); float b = min(min(vw.x, local_.x - vw.x), min(vw.z + local_.y, -vw.z)); a *= mix(.62, 1.0, smoothstep(0.0, .5, b));
	vec3 v = normalize(vw - CAMERA_POSITION_WORLD); vec3 r = reflect(v, vec3(0.0, 1.0, 0.0)); vec2 h = vw.xz + r.xz * (3.0 / max(r.y, .06)); vec2 q = h - vec2(.5, -3.5); vec2 lp = q - floor(q / 3.0) * 3.0 - 1.5; float f = .08 + .5 * pow(1.0 - max(0.0, -v.y), 4.0);
	vec3 c = alumbraL(a, vw, vec3(0.0, 1.0, 0.0), 1.0, CAMERA_POSITION_WORLD); ALBEDO = sal_(c + vec3(1.0, .78, .48) * exp(-dot(lp, lp) * 2.2) * f * .55 * (.5 + a.g) * (1.0 - local_.z * .6)); }
