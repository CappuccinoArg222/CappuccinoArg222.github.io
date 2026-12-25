shader_type spatial; render_mode unshaded, cull_disabled;
// lámparas colgantes: se hamacan solas; foco = 1 es la bombita, que titila igual que su charco de luz
#include "res://shaders/luz.gdshaderinc"
uniform float foco = 0.0; varying vec3 vw; varying vec3 vn; varying vec3 vc;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float i = o.x * 1.7 + o.z * 2.3; vec3 a = vec3(sin(ambiente.x * .9 + i) * .035, 0.0, cos(ambiente.x * .8 + i) * .035); VERTEX += cross(a, VERTEX); vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = normal_(CUSTOM0.y); vc = crudo(CUSTOM0.x);
	if (foco > .5) { float hh = azar(floor((o.xz - vec2(.5, -3.5)) / 3.0)); vc *= hh > .8 ? .5 + .5 * step(.12, fract(sin(floor(ambiente.x * 11.0) * (hh * 9.0)) * 91.7)) : 1.0; vc.gb *= 1.0 - local_.z * .82; vc *= 1.0 - modo.y * .94; } }
void fragment() { ALBEDO = foco > .5 ? sal(min(vc, vec3(1.0))) : alumbra(vc, vw, vn, 0.0, CAMERA_POSITION_WORLD); }
