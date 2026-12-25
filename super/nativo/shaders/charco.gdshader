shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_back;
#include "res://shaders/luz.gdshaderinc"
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 v = normalize(w - CAMERA_POSITION_WORLD); vec3 r = reflect(v, normalize(vec3((texture(mugre, w.xz * .7 + ambiente.x * .02).r - .5) * .09, 1.0, (texture(mugre, w.zx * .7 - ambiente.x * .017).r - .5) * .09))); float f = .22 + .78 * pow(1.0 - max(0.0, -v.y), 3.0); vec3 hz = horizonte(); vec3 c = mix(hz, hz * .45, clamp(r.y * 1.3, 0.0, 1.0)); vec3 h = w + r * ((r.z > 0.0 ? 13.8 : .2) - w.z) / (abs(r.z) < .001 ? .001 : r.z);
	if (r.z < 0.0) { c = mix(c, vec3(1.0, .42, .14), (1.0 - smoothstep(0.0, 1.4, abs(h.y - 4.0))) * (1.0 - smoothstep(2.0, 4.5, abs(h.x - 6.0))) * .8); } else { c += (.25 + ambiente.y) * (vec3(1.0, .3, .55) * exp(-pow(abs(h.x + 4.6), 2.0) * 1.5) + vec3(.25, .85, .8) * exp(-pow(abs(h.x - 11.4), 2.0) * 1.5) + vec3(1.0, .6, .2) * exp(-pow(abs(h.x - 19.6), 2.0) * 1.5)) * (1.0 - smoothstep(1.0, 3.0, abs(h.y - 4.5))); } ALBEDO = sal_(c + ambiente.w * .5); ALPHA = f * .92; }
