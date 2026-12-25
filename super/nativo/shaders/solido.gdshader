shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
uniform vec3 pared = vec3(1.0); uniform float viejo = 0.0; uniform float pinta = 0.0; global uniform sampler2D pintura : filter_linear; varying vec3 vw; varying vec3 vn; varying vec3 vo; varying vec3 no; varying vec4 vc; // viejo = 1: malla sin material propio (edificio y calle)
void vertex() { vo = VERTEX; no = normal_(CUSTOM0.y); vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * no; vc = vec4(crudo(CUSTOM0.x) * COLOR.rgb, CUSTOM0.z); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(tiembla(vw), 1.0); }
void fragment() { bool esp = viejo > .5; float m = esp ? 6.0 : floor(vc.a + .5); vec3 c = vc.rgb * (esp && vc.a < 127.0 ? pared : vec3(1.0)); if (pinta > .5 && vc.a < 127.0 && vw.y < 3.2 && vw.z < 0.0) { // lo que se pintó con el rodillo
		float f = no.x > .7 && vw.x < .35 && vw.x > -.2 ? 0.0 : (no.z > .7 && vw.z < -local_.y + .35 ? 1.0 : (no.x < -.7 && vw.x > local_.x - .35 ? 2.0 : 9.0));
		if (f < 5.0) { vec4 q = texture(pintura, vec2((f == 1.0 ? vw.x : -vw.z) / 20.48, (clamp((3.2 - vw.y) / 3.2, .01, .99) + f) / 3.0)); c = mix(c, lin(q.rgb), q.a * .94); } }
	if (m > 8.5) { ALBEDO = sal_(min(c * 1.5, vec3(1.0))); } else {
	vec2 tb; vec3 o = normalize(no); vec3 r = relieve(vo, o, m, m == 3.0 ? 1.0 : 1.35, esp ? .5 : (m == 2.0 ? .4 : (m == 1.0 ? .35 : .7)), tb); ALBEDO = sal_(alumbraG(c * tb.x, vw, normalize(normalize(vn) + mat3(MODEL_MATRIX) * (r - o)), esp ? tb.y * .8 : tb.y, 1.0, CAMERA_POSITION_WORLD)); } }
