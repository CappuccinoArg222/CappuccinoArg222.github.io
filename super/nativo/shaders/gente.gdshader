shader_type spatial; render_mode unshaded, cull_back;
// cada pieza sigue a una articulación: INSTANCE_CUSTOM = fila de la persona y número de articulación
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D huesos : filter_nearest, repeat_disable; varying vec3 vw; varying vec3 vn; varying vec3 vc; varying float br;
void vertex() { int f = int(INSTANCE_CUSTOM.x + .5); int j = int(INSTANCE_CUSTOM.y + .5) * 3; vec4 a = texelFetch(huesos, ivec2(j, f), 0); vec4 b = texelFetch(huesos, ivec2(j + 1, f), 0); vec4 c = texelFetch(huesos, ivec2(j + 2, f), 0); vec4 v = vec4(VERTEX, 1.0); vec3 n = normal_(CUSTOM0.y);
	VERTEX = vec3(dot(a, v), dot(b, v), dot(c, v)); vw = VERTEX; vn = vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)); vc = crudo(CUSTOM0.x) * COLOR.rgb; br = INSTANCE_CUSTOM.z; }
void fragment() { ALBEDO = br > .5 ? sal(min(vc, vec3(1.0))) : alumbra(vc, vw, vn, 0.0, CAMERA_POSITION_WORLD); }
