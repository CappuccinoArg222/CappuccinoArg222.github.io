shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, skip_vertex_transform;
#include "res://shaders/luz.gdshaderinc"
varying float al; uniform vec3 ojo;
void vertex() { vec3 p = VERTEX; float id = fract(p.x * 7.3 + p.y); float t = ambiente.x; p += vec3(.25 + ambiente.z * 2.6, -.45 - id * .35, .08) * t + vec3(sin(t * .7 + id * 20.0), sin(t * .5 + id * 9.0) * .5, cos(t * .6 + id * 14.0)) * .25; p = mod(p - ojo, 14.0) - 7.0 + ojo; p.y = mod(p.y, 5.5); float in1 = step(-5.0, p.x) * step(p.x, local_.x) * step(-local_.y, p.z) * step(p.z, 0.0) * step(p.y, 3.1);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; al = (1.0 - in1 * .55) * (1.0 - smoothstep(4.0, 7.0, length(p - ojo))) * smoothstep(.25, .7, -VERTEX.z); POINT_SIZE = (in1 > .5 ? 7.0 : 15.0 + id * 11.0) / max(.4, -VERTEX.z); }
void fragment() { float d = length(POINT_COORD - .5); ALBEDO = mix(mix(vec3(.90, .94, .98), vec3(.42, .46, .56), ambiente.y), vec3(.62, .95, .30), ambiente.z * .7); ALPHA = (1.0 - smoothstep(.15, .5, d)) * al * .75; }
