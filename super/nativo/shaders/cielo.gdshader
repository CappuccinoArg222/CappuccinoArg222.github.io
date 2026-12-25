shader_type spatial; render_mode unshaded, cull_front, depth_draw_never;
#include "res://shaders/luz.gdshaderinc"
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() { vec3 q3 = normalize(p); float y = max(q3.y, 0.0); vec3 hz = horizonte(); vec3 tp = mix(mix(vec3(.22, .25, .30), vec3(.02, .03, .08), ambiente.y), vec3(.10, .15, .07), ambiente.z * .85); vec3 c = mix(hz, tp, pow(y, .5));
	float s = max(dot(q3, normalize(vec3(.45, .24, .86))), 0.0); c += (1.0 - ambiente.y) * (1.0 - ambiente.z * .8) * (vec3(.62, .60, .54) * pow(s, 14.0) * .35 + vec3(.30, .30, .28) * smoothstep(.9965, .998, s));
	vec2 q = q3.xz / (q3.y + .22); float a = textureLod(mugre, q * .09 + ambiente.x * .0016, 0.0).r; float b = textureLod(mugre, q * .2 - ambiente.x * .0024, 0.0).r; float k = smoothstep(.44, .60, a * .65 + b * .42); vec3 cl = mix(mix(vec3(.27, .31, .36), vec3(.08, .08, .12), ambiente.y), vec3(.20, .27, .11), ambiente.z);
	c = mix(c, cl, k * .95 * smoothstep(0.0, .16, q3.y)) + ambiente.w * vec3(.5, .8, .4) * (.3 + k); vec3 e = floor(q3 * 170.0); c += ambiente.y * (1.0 - k) * (1.0 - ambiente.z) * step(.9965, azar(e.xy + e.z)) * .8 * y; ALBEDO = sal_(c); }
