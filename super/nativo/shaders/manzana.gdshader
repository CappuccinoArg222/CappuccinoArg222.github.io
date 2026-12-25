shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2DArray t : source_color, filter_nearest_mipmap, repeat_enable; varying vec3 vw; varying vec3 vn; varying vec3 vc; varying float vm; // paredes, pisos y calles: texturas de 64 × 64 proyectadas, luz de adentro o de la nevada
void vertex() { vn = normal_(CUSTOM0.y); vw = VERTEX; vc = crudo(CUSTOM0.x); vm = CUSTOM0.z; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(tiembla(VERTEX), 1.0); }
void fragment() { float m = floor(vm + .5); float luz = step(63.5, m); m -= luz * 64.0; float den = step(31.5, m); m -= den * 32.0; vec3 a = abs(vn); vec2 u = a.y > .5 ? vw.xz : (a.x > a.z ? vec2(vw.z, -vw.y) : vec2(vw.x, -vw.y)); if (m == 12.0) u *= 1.6; vec3 c = texture(t, vec3(u * .5, m)).rgb;
	c = c * c * vc; if (luz > .5) { ALBEDO = sal_(c * mix(1.6, .25, ambiente.y)); } else {
	if (den < .5) { float k = textureLod(mugre, vw.xz * .06, 0.0).r; c = mix(c, vec3(.46, .51, .56), smoothstep(.35, .75, vn.y) * smoothstep(.36, .56, k + (m == 6.0 ? -.05 : .06)) * .9 + (1.0 - smoothstep(0.0, .5, vw.y - k * .5)) * .35 * (1.0 - a.y)); }
	ALBEDO = sal_(alumbraC(c, vw, vn, den, CAMERA_POSITION_WORLD)); } }
