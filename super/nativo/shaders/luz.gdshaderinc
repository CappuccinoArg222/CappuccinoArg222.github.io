// Luz del mundo: sol, lámparas con charcos de luz, neones, óxido, noche, tormenta, alarma, niebla y tono. Port de mundo.js.
global uniform sampler2D mugre : filter_linear_mipmap, repeat_enable;
global uniform vec4 ambiente; // tiempo, noche, tormenta, destello
global uniform sampler2DArray detalle : filter_linear_mipmap_anisotropic, repeat_enable; // relieves.py: una capa por material
global uniform vec4 local_; // ancho, fondo, alarma, -
global uniform vec4 modo; // en otro lugar, apagón, barrio recuperado (0 a 1), luz de fondo del lugar
global uniform vec4 linterna_p; global uniform vec4 linterna_d; // posición y potencia; dirección
global uniform vec4 neon0; global uniform vec4 neon1; global uniform vec4 neon2; global uniform vec4 neon3; // xyz + potencia
global uniform vec4 tinte0; global uniform vec4 tinte1; global uniform vec4 tinte2; global uniform vec4 tinte3;
// En modo compatibilidad Godot trabaja en sRGB: se pasa a lineal al leer y se vuelve al escribir.
vec3 lin(vec3 c) { return c * (c * (c * 0.305306 + 0.682171) + 0.0125229); }
vec3 sal(vec3 c) { return max(1.055 * pow(max(c, vec3(0.0)), vec3(0.4166667)) - 0.055, vec3(0.0)); }
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
vec3 tres(float f) { return vec3(floor(f / 65536.0), mod(floor(f / 256.0), 256.0), mod(f, 256.0)); }
vec3 crudo(float f) { return pow(tres(f) / 255.0, vec3(2.2)) * 2.0; } // CUSTOM0 = color con gamma (hasta 2), normal y marca, empaquetados
vec3 normal_(float f) { return tres(f) / 127.0 - 1.0; }
vec3 horizonte() { return mix(mix(mix(vec3(.80, .52, .27), vec3(.74, .66, .52), modo.z), vec3(.10, .10, .17), ambiente.y), vec3(.42, .52, .20), ambiente.z * .8); }
vec3 tono(vec3 c) { // el mismo "neutral" de la versión web
	c = max(c * 1.02, vec3(0.0)); float x = min(c.r, min(c.g, c.b)); float o = x < .08 ? x - 6.25 * x * x : .04; c -= o; float p = max(c.r, max(c.g, c.b)); if (p < .76) return c;
	float d = .24; float n = 1.0 - d * d / (p + d - .76); c *= n / p; float g = 1.0 - 1.0 / (.15 * (p - n) + 1.0); return mix(c, vec3(n), g); }
vec3 gana(vec3 w, vec4 n, vec4 t) { vec3 d = w - n.xyz; return t.rgb * n.w / (1.0 + dot(d, d) * 1.5); }
// relieve del material sobre la posición propia del objeto: devuelve la normal inclinada, el tono y el brillo
vec3 relieve(vec3 p, vec3 n, float capa, float esc, float fu, out vec2 tb) {
	vec3 a = abs(n); vec3 q = p * esc; vec2 u = a.y > max(a.x, a.z) ? q.xz : (a.x > a.z ? q.zy : q.xy); vec4 t = texture(detalle, vec3(u, capa)); vec2 g = (t.rg - .5) * 2.0 * fu; tb = vec2(t.b * 2.0, t.a);
	return normalize(n - (a.y > max(a.x, a.z) ? vec3(g.x, 0.0, g.y) : (a.x > a.z ? vec3(0.0, g.y, g.x) : vec3(g.x, g.y, 0.0)))); }
vec3 linterna(vec3 w, vec3 n, vec3 v, float br) { // la luz que lleva el jugador
	vec3 d = linterna_p.xyz - w; float l2 = dot(d, d); vec3 k = d * inversesqrt(l2 + 1e-4); float c = dot(-k, linterna_d.xyz); float f = (smoothstep(.80, .97, c) + .06 * smoothstep(.2, .9, c)) * linterna_p.w / (1.0 + l2 * .055); return vec3(1.0, .93, .78) * f * (max(dot(n, k), 0.0) * 1.7 + .12 + pow(max(dot(n, normalize(k + v)), 0.0), mix(8.0, 60.0, br)) * br * 1.6); }
vec3 alumbraG(vec3 alb, vec3 w, vec3 n, float br, float sucio, vec3 cam) {
	vec3 v = cam - w; float dist = length(v); v /= max(dist, .001);
	if (sucio > 0.0) { vec3 a = abs(n); vec2 u = a.y > max(a.x, a.z) ? w.xz : (a.x > a.z ? w.zy : w.xy); float g = texture(mugre, u * .43).r; alb *= mix(vec3(1.0), vec3(.62, .42, .27), smoothstep(.50, .34, g) * .75 * sucio) * (.82 + .36 * g); }
	vec3 ne = gana(w, neon0, tinte0) + gana(w, neon1, tinte1) + gana(w, neon2, tinte2) + gana(w, neon3, tinte3);
	if (modo.x > .5) { // expedición: casi a oscuras, con linterna y las pocas luces que quedan
		vec3 c = alb * ((vec3(.055, .065, .075) + vec3(.40, .30, .20) * modo.w) * (n.y * .35 + .85) + ne * .55 + linterna(w, n, v, br)); float d = dist * .06 * (1.0 - modo.w); return tono(mix(vec3(.012, .014, .016), c, exp(-d * d))); }
	float sol = 1.5 - ambiente.y * .9; vec3 ls = vec3(.271, .723, .633); vec3 c = alb * (mix(vec3(.48, .38, .26), vec3(1.0, .90, .74), n.y * .5 + .5) * (2.2 - ambiente.y * .15) + vec3(1.0, .72, .39) * sol * max(0.0, dot(n, ls))) * .3183;
	float ins = step(-5.02, w.x) * step(w.x, local_.x + .02) * step(-local_.y - .02, w.z) * step(w.z, .03) * step(w.y, 3.3);
	vec2 q = w.xz - vec2(.5, -3.5); vec2 cel = floor(q / 3.0); vec2 lp = q - cel * 3.0 - 1.5; float hh = azar(cel); float fl = hh > .8 ? .55 + .45 * step(.12, fract(sin(floor(ambiente.x * 11.0) * (hh * 9.0)) * 91.7)) : 1.0;
	float pool = exp(-dot(lp, lp) * .55) * fl * (1.0 - local_.z * .55) * (1.0 - modo.y); vec3 ld = normalize(vec3(-lp.x, max(.35, 2.6 - w.y), -lp.y)); float nd = dot(n, ld); float dl = .62 + .62 * smoothstep(-.35, .95, nd);
	vec3 li = mix(vec3(.47, .62, .62) * (1.0 - modo.y * .86), vec3(1.66, 1.27, .82) * dl, pool) * mix(1.12, .92, ambiente.y) + vec3(.9, .06, .02) * local_.z * (.35 + .35 * sin(ambiente.x * 7.0 + w.x * .6));
	vec3 lo = mix(mix(vec3(1.08, .98, .84), vec3(.36, .40, .56), ambiente.y), vec3(.62, .80, .44), ambiente.z * .75) + ambiente.w * vec3(.8, 1.1, .7);
	c *= mix(lo, li, ins) + ne * mix(mix(.25, 1.5, ambiente.y), 1.0, ins);
	float pw = mix(7.0, 70.0, br); float si = pow(max(dot(n, normalize(ld + v)), 0.0), pw) * pool * 1.3 + .10 * (1.0 - modo.y); float so = pow(max(dot(n, normalize(ls + v)), 0.0), pw) * (1.0 - ambiente.y * .8) * (1.0 - ambiente.z * .7) + .10; float bo = 1.0 - max(dot(n, v), 0.0); bo *= bo;
	c += mix(so, si, ins) * br * br * (vec3(.35, .29, .2) + alb * .5) * (1.0 + bo * 2.0) + alb * bo * .10; if (linterna_p.w > 0.0) c += alb * linterna(w, n, v, br) * .7;
	float d = dist * (.011 + ambiente.z * .014) * (1.0 - modo.z * .35); return tono(mix(horizonte(), c, exp(-d * d))); }
vec3 alumbraL(vec3 alb, vec3 w, vec3 nn, float sucio, vec3 cam) { return alumbraG(alb, w, normalize(nn), .15, sucio, cam); }
vec3 alumbra(vec3 alb, vec3 w, vec3 nn, float sucio, vec3 cam) { return sal(alumbraL(alb, w, nn, sucio, cam)); }
