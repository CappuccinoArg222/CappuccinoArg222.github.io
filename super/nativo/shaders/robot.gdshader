shader_type spatial; render_mode unshaded, cull_back;
#include "res://shaders/luz.gdshaderinc"
varying vec3 vw; varying vec3 vn; varying vec3 vo; varying vec3 no; varying vec4 vc; varying vec3 lu; const vec3 LUZ[9] = {vec3(.49,1.,.94), vec3(1.,.76,.29), vec3(.62,1.,.42), vec3(1.,.48,.82), vec3(.56,.69,1.), vec3(1.,.48,.29), vec3(.55,1.,.48), vec3(1.,.76,.29), vec3(1.,.30,.18)}; // marcas: 10 pintura principal, 11 secundaria, 12 luz
void vertex() {
	vo = VERTEX; no = normal_(CUSTOM0.y); vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = mat3(MODEL_MATRIX) * (no / vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2])));
	float m = CUSTOM0.z > 200.0 ? 2.0 : floor(CUSTOM0.z + .5); vec3 c = crudo(CUSTOM0.x); lu = pow(LUZ[int(INSTANCE_CUSTOM.a)], vec3(2.2)) * (.06 + 1.1 * fract(INSTANCE_CUSTOM.a)); // índice + brillo
	vc = vec4(m == 10.0 ? c * COLOR.rgb : (m == 11.0 ? c * INSTANCE_CUSTOM.rgb : c), m); }
void fragment() {
	float m = floor(vc.a + .5); vec3 o = normalize(no);
	if (m > 11.5) { float f = max(dot(normalize(vn), normalize(CAMERA_POSITION_WORLD - vw)), 0.0); ALBEDO = sal_(min(lu * (1.05 + .55 * f) + vec3(.10) * f * dot(lu, vec3(.33)), vec3(1.0))); }
	else if (m > 8.5 && m < 9.5) { ALBEDO = sal_(min(vc.rgb * 1.5, vec3(1.0))); }
	else {
		bool pin = m > 9.5; vec2 tb; vec3 r = relieve(vo, o, pin ? 7.0 : m, 2.4, pin ? .3 : .42, tb); vec3 alb = vc.rgb * tb.x; float br = tb.y;
		if (pin) { vec3 a = abs(o); vec2 u = (a.y > max(a.x, a.z) ? vo.xz : (a.x > a.z ? vo.zy : vo.xy)) * 1.7 + 3.1; float g = texture(mugre, u).r; float k = smoothstep(.40, .33, g); alb = mix(alb, vec3(.30, .27, .24), k); alb *= .78 + .36 * g; br = mix(.55, .75, k); } // pintura saltada en los golpes
		ALBEDO = sal_(alumbraG(alb, vw, normalize(normalize(vn) + mat3(MODEL_MATRIX) * (r - o) * .8), br, 0.0, CAMERA_POSITION_WORLD)); } }
