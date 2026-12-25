extends RefCounted
## Personas, robots, enemigos y mascota. Acá se calculan las articulaciones; la placa dobla los cuerpos (gente.gdshader).
## Cortar una parte es poner sus articulaciones en cero: la malla se cierra sola y la parte sale volando como un "suelto".
const Lote := preload("res://src/lote.gd")
const FILAS := 96; const ART := 16; const COLS := 56
const CORTES := [[7, 8], [9, 11, 13], [10, 12, 14], [2, 4], [3, 5], [11, 13], [12, 14], [4], [5]] # cabeza, brazos, piernas, antebrazos, canillas
const TOCON := [1.15, 1.1, 1.1, 1.65, 1.65, .9, .9, 1.2, 1.2]
class Cuerpo: # estado visual de una persona; x, z siguen a la simulación con suavidad
	var x := 0.0; var z := 0.0; var fila := 0; var px := 0.0; var pz := 0.0; var v := 0.0; var a := 0.0; var l := 0.0; var f := 0.0; var s := 0.0; var h := 1.72; var sig := -1; var partes := []; var visto := 0; var cut := 0; var sg := 0.0; var M := {}; var lado := 1.0; var ar := 0.0; var pe := 0.0; var tic := 0.0; var tx := 0.0; var tz := 0.0
var lotes := {}; var sombra: Lote; var H := PackedVector4Array(); var img: Image; var tex: ImageTexture; var libres := []; var firma := -1; var cuadro := 0; var t := 0.0; var activos := {}; var sueltos := []; var tocones: Lote; var sangra := Callable(); var gore := true; static var fecha := "" # en las fechas la gente se viste distinto
var SK; var HA; var SH; var PA; var ME; var BO; var RC := {}; const W := Color(1, 1, 1); const ADORNOS := ["acc.canasto", "acc.hombrera", "acc.mochila", "acc.antiparras", "acc.puas"] # de lejos no se notan

static func rnd(s: float) -> float: var x := sin(s * 127.1) * 43758.5453; return x - floorf(x)
static func cols(l: Array) -> Array: return l.map(func(h): return Color(h).srgb_to_linear())
func _init(padre: Node, mallas: Dictionary, mat: ShaderMaterial, matS: Material, quad: Mesh, matT: Material) -> void:
	SK = cols(["#eabf9f", "#d9a57e", "#bd8660", "#99663f", "#6d452e", "#a9b57a", "#e4c6ae"]); HA = cols(["#2a1c14", "#4a2f1c", "#7a4a26", "#a8834a", "#1a1a1e", "#8d8d86", "#8a3d24"]); SH = cols(["#8f6353", "#667d76", "#a48f62", "#6c7658", "#776a7c", "#b0a68c", "#5a686f", "#806654", "#5f7f7a", "#94795f"]); PA = cols(["#454e5c", "#524840", "#6b6652", "#76603f", "#36342f", "#54434a"]); ME = cols(["#b9b39c", "#5f8f88", "#b0563a", "#c79a3a"]); BO = cols(["#4a3423", "#2e2a26", "#5c4632"])
	for e in [["cajero", "#b8842f"], ["repositor", "#458990"], ["limpieza", "#7a963f"], ["guardia", "#525c3c"], ["compras", "#8a423a"]]: RC[e[0]] = cols([e[1]])[0]
	H.resize(FILAS * COLS); img = Image.create_from_data(COLS, FILAS, false, Image.FORMAT_RGBAF, H.to_byte_array()); tex = ImageTexture.create_from_image(img); mat.set_shader_parameter("huesos", tex)
	for k in mallas:
		if k.begins_with("acc.") or k.begins_with("cuerpo."): lotes[k] = Lote.new(padre, mallas[k], mat)
	sombra = Lote.new(padre, quad, matS); tocones = Lote.new(padre, mallas["acc.munon"], matT)
	for i in FILAS: libres.append(FILAS - 1 - i)

static func J(p: Transform3D, x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D: return p * Transform3D(Basis.from_euler(Vector3(rx, ry, rz), EULER_ORDER_XYZ), Vector3(x, y, z))
func pon(o: int, m: Transform3D) -> void:
	var b := m.basis; var q := m.origin; H[o] = Vector4(b.x.x, b.y.x, b.z.x, q.x); H[o + 1] = Vector4(b.x.y, b.y.y, b.z.y, q.y); H[o + 2] = Vector4(b.x.z, b.y.z, b.z.z, q.z)
func cero(o: int, q: Vector3) -> void: H[o] = Vector4(0, 0, 0, q.x); H[o + 1] = Vector4(0, 0, 0, q.y); H[o + 2] = Vector4(0, 0, 0, q.z)
func color(o: int, i: int, c: Color) -> void: H[o + 48 + i] = Vector4(c.r, c.g, c.b, 0)

func cuadrar(sim, dt: float, ojo: Vector3, mira: Vector3, extra := []) -> void: # sim = null: solo "extra" (fuera del local)
	t += dt; cuadro += 1; sombra.begin(); tocones.begin(); var fir := 17; var lista := []
	if sim:
		for c in sim.cust: fir = _uno(c, "", dt, ojo, mira, lista, fir)
		for s in sim.S.staff: fir = _uno(s, s.role, dt, ojo, mira, lista, fir)
		for f in sim.foes: fir = _uno(f, "", dt, ojo, mira, lista, fir)
	for f in extra: fir = _uno(f, f.get("role", ""), dt, ojo, mira, lista, fir)
	for s in sueltos: _suelto(s, dt); fir = fir * 31 + s.fila; lista.append(s)
	sombra.end(); tocones.end(); img.set_data(COLS, FILAS, false, Image.FORMAT_RGBAF, H.to_byte_array()); tex.update(img)
	if fir != firma:
		firma = fir
		for k in lotes: lotes[k].begin()
		for g in lista:
			for p in g.partes: p[0].buf.append_array(p[1])
		for k in lotes: lotes[k].end()
		for f in activos.keys(): # el que se fue devuelve su lugar
			if activos[f].visto != cuadro: activos.erase(f); libres.append(f)
	for s in sueltos.filter(func(s): return s.t > s.fin): sueltos.erase(s); libres.append(s.fila); firma = -1
func _uno(c: Dictionary, role: String, dt: float, ojo: Vector3, mira: Vector3, lista: Array, fir: int) -> int:
	var g: Cuerpo = c.get("_g")
	if g == null or activos.get(g.fila) != g:
		if libres.is_empty(): return fir
		g = Cuerpo.new(); g.fila = libres.pop_back(); g.x = c.x; g.z = c.z; g.px = c.x; g.pz = c.z; g.a = c.ang; g.f = rnd(c.seed) * 6; g.lado = 1.0 if int(c.seed) % 2 else -1.0; c._g = g; activos[g.fila] = g
	var kind: String = c.get("kind", ""); var bicho := kind == "bug"; var suave := minf(1, dt * 20) if absf(c.x - g.x) + absf(c.z - g.z) < 1 else 1.0; g.x += (c.x - g.x) * suave; g.z += (c.z - g.z) * suave; g.visto = cuadro; var dx := g.x - ojo.x; var dz := g.z - ojo.z; var D := sqrt(dx * dx + dz * dz); var y0: float = c.get("y", 0.0)
	var sw := .6 if bicho or kind == "mascota" else (1.2 if kind == "boss" else .8); sombra.push(Transform3D(Basis.from_scale(Vector3(sw, 1, sw)), Vector3(g.x, y0 + .012, g.z)))
	var atras := D > 1.6 and dx * mira.x + dz * mira.z < .12 * D # detrás del jugador no se anima ni se dibuja
	if D > 26 or atras: return fir * 31 + 7
	var cada := 1 if D < 5 else (2 if D < 10 else 3) # lejos se anima menos veces por segundo
	if (cuadro + g.fila) % cada == 0:
		if bicho: _bicho(c, g, dt, D)
		elif kind == "mascota": _mascota(c, g, dt, ojo, D)
		elif kind in ["palido", "reptil", "raider", "boss"]: # los enemigos se mueven a saltitos, como en una consola vieja: 15 poses por segundo
			g.pe += dt * cada
			if g.pe > .066: _persona(c, g, role, g.pe, ojo, D); g.pe = 0.0
		else: _persona(c, g, role, dt * cada, ojo, D)
	lista.append(g); return fir * 31 + g.fila * 4096 + g.sig

func _partes(g: Cuerpo, sig: int, l: Array, lejos: bool) -> void: # l: [malla, articulación, color]
	g.sig = sig; g.partes = l.map(func(e): return [lotes[e[0] + (".l" if lejos else "")], Lote.fila(Transform3D.IDENTITY, e[2].r, e[2].g, e[2].b, g.fila, e[1], 1.0 if e[0].begins_with("cuerpo") else 0.0)])

## Cómo es cada uno: {cuerpo, piel, ropa, pan, bota, pelo, l: accesorios}. Los personajes de la historia traen su propio "look".
func aspecto(c: Dictionary, role: String) -> Dictionary:
	var s: int = c.seed; var kind: String = c.get("kind", ""); var gg := s >> 9; var muj := (s >> 2) % 2 == 1; var A := {"cuerpo": "mujer" if muj else ("grande" if (s >> 4) % 5 == 0 else "hombre"), "piel": SK[s % 7], "ropa": SH[(s >> 5) % 10], "pan": PA[(s >> 7) % 6], "bota": BO[s % 3], "pelo": HA[(s >> 3) % 7], "l": [], "barba": 0.0 if muj else [0.0, .5, 1.0, .25][(s >> 6) % 4], "ojos": 1.0 if s % 5 == 0 else 0.0}; var l: Array = A.l
	var pelo: String = "acc.pelo%d" % ([1, 4, 5, 1, 3][(s >> 8) % 5] if muj else [0, 2, 5, 0, 3][(s >> 8) % 5])
	if c.has("look"):
		var L: Dictionary = c.look
		for k in L:
			if k == "l":
				for e in L.l: l.append(["acc." + e[0], e[1], Color(e[2]).srgb_to_linear() if e.size() > 2 else W])
			else: A[k] = Color(L[k]).srgb_to_linear() if L[k] is String and L[k].begins_with("#") else L[k]
		for e in l:
			if e[0].begins_with("acc.pelo"): e[2] = A.pelo
		return A
	if kind == "palido" or kind == "reptil": A.merge({"cuerpo": "palido", "piel": [Color(.17, .175, .14), Color(.20, .175, .155), Color(.14, .16, .155)][s % 3] if kind == "palido" else Color(.20, .11, .09), "pan": Color(.07, .055, .05) if kind == "palido" else Color(.19, .105, .085), "ropa": Color(.19, .105, .085) if kind == "reptil" else SH[(s >> 5) % 10] * .45, "ojos": 2.0, "barba": 0.0}, true); return A
	if kind == "raider" or kind == "boss":
		A.ropa = [Color(.22, .07, .045), Color(.11, .10, .09), Color(.19, .13, .07)][s % 3]; A.pan = PA[4]; var j: String = c.get("j", "")
		match j:
			"caldera": A.cuerpo = "grande"; l.append_array([["acc.caldera", 6, W], ["acc.yelmo", 7, W], ["acc.cano", 12, W], ["acc.puas", 9, W, 1], ["acc.puas", 10, W]])
			"martillo": A.cuerpo = "grande"; l.append_array([["acc.craneo", 7, W], ["acc.martillo", 12, W], ["acc.puas", 9, W, 1], ["acc.puas", 10, W]])
			"enjambre": A.cuerpo = "mujer"; A.ropa = Color(.12, .15, .05); l.append_array([["acc.mascara", 7, W], ["acc.capucha", 7, Color(.16, .19, .07)], ["acc.mochila", 6, W], ["acc.cano", 12, W]])
			"mecha": A.cuerpo = "hombre"; A.ropa = Color(.3, .10, .03); l.append_array([["acc.mascara", 7, W], ["acc.casco", 7, Color(.45, .12, .04)], ["acc.mochila", 6, W], ["acc.molotov", 12, W]])
			"patrona": A.cuerpo = "mujer"; A.ropa = Color(.05, .05, .06); l.append_array([["acc.yelmo", 7, Color(1.1, .9, .7)], ["acc.escudo", 11, W], ["acc.rifle", 14, W], ["acc.puas", 9, Color(.9, .7, .3), 1], ["acc.puas", 10, Color(.9, .7, .3)], ["acc.bufanda", 8, Color(.45, .03, .02)]])
			_:
				l.append(["acc.craneo", 7, W] if s % 3 else (["acc.capucha", 7, Color(.10, .08, .07)] if s % 2 else [pelo, 7, A.pelo])); l.append(["acc.cano", 12, W]); l.append_array([["acc.puas", 10, W]] if gg % 2 else [["acc.puas", 9, W, 1], ["acc.hombrera", 10, Color(.35, .12, .06)]])
				if s % 3 == 0 and s % 2 == 0: l.append(["acc.bufanda", 8, Color(.25, .03, .02)])
		return A
	if fecha and (role or s % 3 or c.has("lleva")) and kind in ["", "amigo"] and role != "guardia":
		l.append({"navidad": ["acc.gorro_nav", 7, W], "carnaval": ["acc.antifaz", 7, SH[s % 10] * 2.0], "invierno": ["acc.bufanda", 8, SH[(s >> 4) % 10]]}[fecha]); l.append([pelo, 7, A.pelo])
		if role: A.ropa = Color(.62, .55, .42); l.append(["acc.delantal", 6, RC[role]])
		if fecha == "carnaval" and not role: A.ropa = [Color(.5, .05, .25), Color(.05, .3, .5), Color(.55, .35, .02), Color(.25, .06, .45)][s % 4]
		return A
	if role:
		A.ropa = RC.guardia if role == "guardia" else Color(.62, .55, .42)
		if role == "guardia": l.append_array([["acc.casco", 7, RC.guardia], ["acc.hombrera", 9, Color(.30, .34, .22), 1], ["acc.hombrera", 10, Color(.30, .34, .22)], ["acc.rifle", 14, W]])
		else: l.append_array([["acc.delantal", 6, RC[role]], ["acc.gorra", 7, RC[role]]])
		if muj and role != "guardia": l.append([pelo, 7, A.pelo])
		return A
	match gg % 7:
		0: l.append_array([["acc.mascara", 7, W], ["acc.capucha", 7, A.ropa]])
		1: l.append_array([["acc.capucha", 7, SH[(s >> 11) % 10]]])
		2: l.append_array([["acc.sombrero", 7, SH[7]]])
		3: l.append_array([[pelo, 7, A.pelo], ["acc.antiparras", 7, W]])
		4: l.append_array([["acc.casco", 7, SH[(s >> 11) % 10]]])
		_: l.append([pelo, 7, A.pelo])
	if gg % 7 > 1 and s % 2: l.append(["acc.bufanda", 8, SH[(s >> 12) % 10]])
	if gg % 3 == 0: l.append(["acc.mochila", 6, W])
	if gg % 5 == 2: l.append_array([["acc.hombrera", 9, Color(.17, .11, .07), 1], ["acc.hombrera", 10, Color(.17, .11, .07)]])
	return A

func _persona(c: Dictionary, g: Cuerpo, role: String, dt: float, ojo: Vector3, D: float) -> void:
	var s: int = c.seed; var st: String = c.get("st", ""); var kind: String = c.get("kind", ""); var foe := kind != "" and kind != "amigo"; var boss := kind == "boss"; var rep := kind == "reptil"; var pal := kind == "palido" or rep; var caza := st == "caza"; var bot := kind == "" and not c.has("look") and s % 11 == 0; var h := float(c.get("alto", 1.22 if boss else (1.09 if kind == "palido" else 1.03 if foe else .95 + rnd(s) * .1)))
	var v := Vector2(g.x - g.px, g.z - g.pz).length() / maxf(dt, .001); g.px = g.x; g.pz = g.z; g.v = lerpf(g.v, minf(v, 3.4), 1 - exp(-dt * 10)); g.a = lerp_angle(g.a, c.ang, 1 - exp(-dt * 9)); g.h = 1.72 * h
	var w := minf(1, g.v / 1.1); var run := clampf((g.v - 1.5) / .8, 0, 1); g.f += g.v * dt * (4.3 - run) / h; var cut: int = c.get("cut", 0); var cojo := cut & 0b110011000 != 0; var caido := st == "down"; var dn := minf(1, float(c.get("caida", 0.0)) * 2.4) if caido else 0.0; dn = dn * dn * (3 - 2 * dn)
	g.ar = lerpf(g.ar, 1.0 if cojo and not caido and not rep else 0.0, 1 - exp(-dt * 5)); var ar := g.ar
	g.tic -= dt # espasmos: la cabeza y el torso saltan de golpe
	if pal and g.tic < 0: g.tic = randf_range(.12, .4) if randf() < .55 else randf_range(1.2, 3.6); g.tx = randf_range(-1, 1) * (1.0 if g.tic < .5 else .3); g.tz = randf_range(-1, 1) * (1.0 if g.tic < .5 else .35)
	g.s = lerpf(g.s, 1.0 if c.get("fear", false) else 0.0, 1 - exp(-dt * 7)); var sc := g.s; var hurt: float = maxf(0, c.get("hurt", 0.0)) * 2; var sn := sin(g.f); var cs := cos(g.f); var br := sin(t * 1.6 + s); g.sg = maxf(g.sg, minf(1, 1.0 - float(c.get("hp", 1.0)) / maxf(.01, float(c.get("max", 1.0))))) if gore and foe else 0.0
	var root := Transform3D(Basis(Vector3.UP, g.a) * Basis.from_scale(Vector3(h, h, h)), Vector3(g.x, float(c.get("y", 0.0)) - maxf(0, float(c.get("hunde", 0.0))), g.z)); var espalda := g.lado > 0
	if dn: root = root * Transform3D(Basis(Vector3.RIGHT, dn * (-1.5 if espalda else 1.5)) * Basis(Vector3.UP, g.lado * dn * .35), Vector3(0, .1 * dn, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, -.12 * dn, 0))
	elif rep: root = root * Transform3D(Basis(Vector3.RIGHT, 1.18 + sin(g.f * 2) * .06 * w), Vector3(0, -.30 + absf(sn) * .04 * w, -.42))
	elif ar > .02: root = root * Transform3D(Basis(Vector3.RIGHT, ar * 1.42), Vector3(0, .12 * ar, -.6 * ar))
	var look := sin(t * .55 + s) * .35 * (1 - w); var gx := sin(t * .8 + s * 2) * .5
	if D < 3.4 and not caido:
		var d := wrapf(atan2(ojo.x - g.x, ojo.z - g.z) - g.a, -PI, PI)
		if absf(d) < 1.6: look = clampf(d * .8, -1.1, 1.1); gx = clampf((d - g.l) * 1.6, -1, 1)
	g.l = lerpf(g.l, look, 1 - exp(-dt * 5)); var o := g.fila * COLS; var carga: bool = c.get("_b") != null; var bolsa: bool = c.get("bag", false); var canasta: bool = c.has("cart") and st != "out" and st != "pay" and not c.has("look"); var trabaja: bool = c.get("work", false); var lejos := D > 3.4; var M := g.M
	var sig := (1 if bolsa else 0) | (2 if canasta else 0) | (4 if lejos else 0) | (8 if gore else 0) | (1 << 24 if D > 7.5 else 0) | (s % 97) << 4 | cut << 12
	if bot:
		var k := J(root, 0, sin(t * 3 + s) * .008, 0, w * .06); var b := J(k, 0, .52, 0, w * .05, sn * .05 * w); pon(o, k); pon(o + 18, b); pon(o + 21, J(b, 0, .55, 0, 0, g.l * 1.2 + (sin(t * .9 + s) * .3 if w < .1 else 0.0)))
		for i in [-1, 1]:
			var ax: float = -.25 - i * sn * .2 * w; var ex := -.9
			if carga: ax = -.7
			elif st == "pick" or trabaja: ax = -1.0 - maxf(0, sin(t * 5 + i)) * .5; ex = -.4
			if sc > .1: ax = -2.4; ex = -.8
			var a := J(b, i * .25, .42, 0, ax, 0, i * .12); var fo := J(a, 0, -.27, 0, ex); var q := 0 if i < 0 else 3; pon(o + 27 + q, a); pon(o + 33 + q, fo)
			if i < 0: pon(o + 39, J(fo, 0, .12, 0, -ax - ex))
		if g.sig != sig:
			var col: Color = RC[role] if role else ME[(s >> 3) % 4]; var l := [["acc.rfalda", 0, col], ["acc.rtorso", 6, col], ["acc.rcabeza", 7, col], ["acc.rojo", 7, Color(1.4, 1.0, .35)], ["acc.rbrazo", 9, W], ["acc.rbrazo", 10, W], ["acc.rgarra", 11, col], ["acc.rgarra", 12, col]]
			if bolsa: l.append(["acc.bolsa", 13, W])
			if canasta: l.append(["acc.canasto", 13, W])
			_partes(g, sig, l, lejos)
		return
	var bob := absf(cs) * .03 * w - .015 * w - sc * .4 + (absf(sin(t * 3 + s)) * .012 if foe and w < .02 else 0.0); var pel := J(root, 0, .885 + bob * (1 - dn), 0, 0, sn * .1 * w, (1 - w) * sin(t * .5 + s) * .02); M[0] = pel; M[1] = J(pel, 0, .07, 0)
	var warn: bool = c.get("warn", false)
	for e in [-1, 1]:
		var th: float = -e * sn * (.5 + run * .35) * w; var kn: float = (.12 + maxf(0, e * cs) * (.95 + run * .5)) * w; th = th * (1 - sc) - 1.12 * sc; kn = kn * (1 - sc) + 2.0 * sc
		if warn and st == "queue" and e > 0 and w < .1: th -= maxf(0, sin(t * 9)) * .06
		if rep: th = -1.9 - e * sin(g.f * 1.6) * .75 * w; kn = 1.7 + e * cos(g.f * 1.6) * .6 * w
		elif pal: th -= .28; kn += .45 + (sin(t * 21 + s) * .1 if g.tic < .4 else 0.0)
		if c.get("monta", false): th = -1.25; kn = 1.35
		if ar > .02: th = lerpf(th, .1 - e * sin(g.f * 1.3) * .35, ar); kn = lerpf(kn, .5 + e * sin(g.f * 1.3) * .5, ar)
		if dn: th = lerpf(th, (.25 if e == int(g.lado) else -.12) * (1.0 if espalda else .4), dn); kn = lerpf(kn, .9 if e == int(g.lado) else .15, dn)
		var a := J(pel, e * .08, -.02, 0, th, 0, e * (.03 + dn * .16 + (.55 if rep and not dn else 0.0))); var q := 0 if e < 0 else 1; M[2 + q] = a; M[4 + q] = J(a, 0, -.42, 0, kn)
	var habla: bool = c.get("say", "") != "" or c.get("habla", false); var lean := .05 * w + run * .22 + sc * .5 - hurt * .5 + (.12 if st == "pick" else 0.0) + ((.42 + g.tx * .16) if pal and not rep else 0.0) - ar * .35 - dn * .1; var tor := J(pel, 0, .06, 0, lean + br * .012, -sn * .16 * w + (sin(t * 40) * .1 if hurt and not caido else 0.0), sin(t * 9 + s) * .1 if pal and w > .1 else 0.0); M[6] = tor
	M[7] = J(tor, 0, .52, .01, (-1.25 + g.tx * .3 if rep and not dn else 0.0) - lean * .7 + sc * .5 - ar * .7 + dn * .25 + (sin(t * 9) * .05 if habla else 0.0), (g.l + sn * .1 * w) * (1 - dn) + dn * g.lado * .7, sin(t * .8 + s) * .04 + ((g.tz * .75) if pal else 0.0)); M[8] = J(tor, 0, .49, 0)
	var bk := canasta and not role and not foe; var cruza := not foe and st == "queue" and warn and w < .1; var apunta: bool = c.get("aim", false); var j: String = c.get("j", ""); var golpe: float = maxf(0, c.get("golpe", 0.0))
	for e in [-1, 1]:
		var q: float = e * sn; var ax := q * (.45 + run * .5) * w + br * .02; var az: float = e * (.09 + run * .05); var ex := -.22 - .25 * w - run * .9; var ay := 0.0
		if carga: ax = -.62; ex = -.95; az = -e * .02
		elif c.get("ofrece", false) and e > 0: ax = -.75; ex = -.75
		elif st == "pick" and e > 0: var r := .5 + .5 * sin(t * 6 + s); ax = -.75 - r * .75; ex = -1.1 + r * .85
		elif apunta and (role == "guardia" or j == "patrona"): ax = -1.35; ex = -.12; az = -e * (.02 if e > 0 else .32)
		elif trabaja and not foe: var r := sin(t * 6 + e * 1.5); ax = -.85 - r * .3; ex = -.75 + r * .35; ay = -e * .2
		elif cruza: ax = -.55; ex = -1.75; ay = -e * .9
		elif st == "pay" and e > 0 and w < .2: ax = -.95; ex = -.35 + sin(t * 2) * .05
		elif (st == "out" and habla and e > 0) or c.get("saluda", false) and e > 0: ax = -2.5; ex = -.35; az = .25 + sin(t * 9) * .3
		elif habla and w < .1: ax = -.45 - sin(t * 3.1 + e) * .2; ex = -.9 + sin(t * 4.3 + e * 2) * .3
		elif (bolsa or bk) and e < 0: ax *= .25; ex = -.12
		if rep: ax = -2.75 + e * sin(g.f * 1.6) * .8 * w - golpe * .6 * maxf(0, e); ex = -.35 - absf(cos(g.f * 1.6 + e)) * .5; az = e * (.55 - golpe * .4) # los brazos hacen de patas delanteras
		elif pal and caza: ax = -1.5 + sin(t * 9 + e * 1.4 + s) * .28 - golpe * 1.1; ex = -.35 - sin(t * 11 + e) * .3; az = e * (.12 + g.tz * .2)
		elif pal: ax = -.25 + sin(t * 2.2 + e + s) * .14 + g.tx * .2; ex = -.28; az = e * .06 # quieto, con los brazos colgando
		elif foe and j != "patrona":
			if e > 0: var r := sin(t * 8) if trabaja else sin(g.f * .5); ax = -1.3 - r * .55 - golpe * 1.3; ex = -.7
			if st == "run": ax = -2.4 + q * .5; ex = -.6
		if c.get("monta", false): ax = -1.05 if e < 0 or not c.golpe > 0 else -1.4; ex = -.25; az = e * .25
		elif j == "patrona" and e < 0: ax = -.7; ex = -.75; ay = -.35
		if ar > .02: var r := sin(g.f * 1.3 + (0.0 if e > 0 else PI)); ax = lerpf(ax, -2.5 - r * .45, ar); ex = lerpf(ex, -.5 + r * .45, ar); az = lerpf(az, e * .35, ar)
		if sc > .05: ax = ax * (1 - sc) - 2.55 * sc + sin(t * 24) * .04 * sc; ex = ex * (1 - sc) - 1.5 * sc; az = az * (1 - sc) - e * .25 * sc
		if dn: ax = lerpf(ax, -.5 * g.lado * e, dn); az = lerpf(az, e * (.9 + .5 * rnd(s + e)), dn); ex = lerpf(ex, -.5, dn)
		var a := J(tor, e * .185, .415, 0, ax, ay, az); if pal: a.basis = a.basis.scaled_local(Vector3(.9, 1.22 if not rep else 1.34, .9))
		var fo := J(a, 0, -.27, 0, ex); var k := 0 if e < 0 else 1; M[9 + k] = a; M[11 + k] = fo
		if e > 0: M[14] = J(fo, 0, 0, 0, 1.47 if apunta else -.5)
		else: M[13] = J(fo, 0, 0, 0, -ax - ex - lean, 0, -az)
	if g.sig != sig:
		var A := aspecto(c, role); var l := [["cuerpo." + A.cuerpo, 0, W]]; l.append_array(A.l)
		if bk: l.append(["acc.canasto", 13, W])
		if bolsa: l.append(["acc.bolsa", 13, W])
		if c.has("lleva"): l.append(["acc." + c.lleva, 12, W])
		if D > 7.5: l = l.filter(func(e): return not e[0] in ADORNOS)
		_partes(g, sig, l, lejos); color(o, 0, A.piel); color(o, 1, A.ropa); color(o, 2, A.pan); color(o, 3, A.bota); color(o, 6, A.pelo); g.set_meta("barba", A.barba); g.set_meta("ojos", A.ojos); g.set_meta("espejo", l.any(func(e): return e.size() > 3))
	for i in 15:
		if M.has(i): pon(o + i * 3, M[i])
	if g.get_meta("espejo", false): pon(o + 45, M[9] * Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO))
	var pe := fmod(t + rnd(s) * 9, 3.4 + rnd(s + 1) * 2); H[o + 52] = Vector4(1.0 if caido else (1 - absf(pe - .09) / .09 if pe < .18 else .12 + sc * -.12), (.35 + .45 * absf(sin(t * 11 + sin(t * 5.3) * 2)) if habla else (.7 if sc > .5 else (1.35 if pal and (caza or golpe > 0) else (.55 if pal else 0.0)))), 1.0 if foe or warn else -sc * .6, maxf(g.sg, .42 if pal and gore else 0.0)); H[o + 53] = Vector4(gx, clampf((ojo.y - 1.6 * h) * .6, -1, 1) if D < 3.4 else 0.0, g.get_meta("barba", 0.0), g.get_meta("ojos", 0.0))
	if cut != g.cut and gore:
		for i in 9:
			if cut & ~g.cut & (1 << i): _separa(c, g, i, D)
	g.cut = cut
	for i in 9:
		if gore and cut & (1 << i):
			var q: Vector3 = M[CORTES[i][0]].origin
			for k in CORTES[i]: cero(o + k * 3, q)
			if not (i > 4 and cut & (1 << (i - 4))): _tocon(M[CORTES[i][0]], i, i > 0)

func _tocon(m: Transform3D, i: int, vuelta: bool) -> void: tocones.push(Transform3D(m.basis.orthonormalized() * (Basis(Vector3.RIGHT, PI) if vuelta else Basis.IDENTITY) * Basis.from_scale(Vector3.ONE * TOCON[i]), m.origin))
func _separa(c: Dictionary, g: Cuerpo, i: int, D: float) -> void: # la parte cortada pasa a tener su propia fila y su propio vuelo
	var m0: Transform3D = g.M[CORTES[i][0]]; var de: Vector3 = c.get("_de", Vector3(0, 0, 1)); sangra.call(m0.origin, (de + Vector3(0, .8, 0)) * 1.6, 34)
	if libres.size() < 6 or sueltos.size() > 14: return
	var s := {"fila": libres.pop_back(), "rel": {}, "m": m0, "v": de * randf_range(1.2, 2.6) + Vector3(randf() - .5, randf_range(1.6, 3.0), randf() - .5), "w": Vector3(randf() - .5, randf() - .5, randf() - .5) * 16, "t": 0.0, "fin": 14.0, "i": i, "partes": [], "piso": float(c.get("y", 0.0)), "quieto": false, "goteo": 0.0}
	for k in CORTES[i]:
		if g.M.has(k) and not (i > 4 and k > 12): s.rel[k] = m0.affine_inverse() * g.M[k]
	var a := g.fila * COLS; var b: int = s.fila * COLS
	for k in 8: H[b + 48 + k] = H[a + 48 + k]
	H[b + 52] = Vector4(1.0 if i == 0 else 0.0, .5, 0, .8)
	for p in g.partes: # se lleva lo que tenía puesto en esa parte
		var f: PackedFloat32Array = p[1]
		if f[18] > .5 or s.rel.has(int(f[17])): f = f.duplicate(); f[16] = s.fila; s.partes.append([p[0], f])
	sueltos.append(s)
func _suelto(s: Dictionary, dt: float) -> void:
	s.t += dt; var m: Transform3D = s.m
	if not s.quieto:
		s.v.y -= 9.5 * dt; m.origin += s.v * dt; var q := m.basis.get_scale(); m.basis = (Basis(s.w.normalized(), s.w.length() * dt) * m.basis.orthonormalized()).scaled_local(q); s.goteo -= dt
		if s.goteo < 0 and s.t < 1.4: s.goteo = .05; sangra.call(m.origin, s.v * .2, 2)
		var r: float = .1 if s.i == 0 else .06
		if m.origin.y < s.piso + r:
			m.origin.y = s.piso + r
			if s.v.y < -1.2: s.v.y *= -.32; s.v.x *= .6; s.v.z *= .6; s.w *= .45; sangra.call(m.origin, Vector3(0, .5, 0), 5)
			else: # se acuesta y queda quieta
				s.v = Vector3.ZERO; s.quieto = true
				if s.i > 0: var d := -m.basis.y; d.y = 0; d = d.normalized() if d.length() > .05 else Vector3.RIGHT; var x := d.cross(Vector3.UP).normalized(); m.basis = Basis(x, -d, x.cross(-d)).scaled_local(q)
	if s.t > s.fin - 1.5: m.origin.y -= dt * .12
	s.m = m; var o: int = s.fila * COLS
	for k in 15:
		if s.rel.has(k): pon(o + k * 3, m * s.rel[k])
		else: cero(o + k * 3, m.origin)
	_tocon(m, s.i, s.i == 0)

func _bicho(c: Dictionary, g: Cuerpo, dt: float, D: float) -> void:
	g.a = lerp_angle(g.a, c.ang, 1 - exp(-dt * 12)); var dn: bool = c.st == "down"; var o := g.fila * COLS; var root := Transform3D(Basis(Vector3.UP, g.a), Vector3(g.x, float(c.get("y", 0.0)) + (.02 if dn else absf(sin(t * 22 + c.seed)) * .012) - maxf(0, float(c.get("hunde", 0.0))), g.z)); var lejos := D > 4
	if dn: root.basis = root.basis * Basis.from_scale(Vector3(1.25, .22, 1.25)) if gore else root.basis * Basis(Vector3.BACK, PI)
	pon(o, root)
	for i in 6: var e := 1 if i % 2 else -1; pon(o + 3 + i * 3, J(root, e * .11, .1, .13 - (i / 2) * .14, 0, (PI if e < 0 else 0.0) + (0.0 if dn else sin(t * 26 + i * 2.2) * .35), 0))
	if g.sig != (2 if lejos else 1): _partes(g, 2 if lejos else 1, [["acc.bicho", 0, W]] + range(6).map(func(i): return ["acc.bpata", i + 1, W]), lejos)

## c: {tipo "perro" o "chispa", ladra, feliz, sienta, col}
func _mascota(c: Dictionary, g: Cuerpo, dt: float, ojo: Vector3, D: float) -> void:
	var v := Vector2(g.x - g.px, g.z - g.pz).length() / maxf(dt, .001); g.px = g.x; g.pz = g.z; g.v = lerpf(g.v, minf(v, 3), 1 - exp(-dt * 10)); g.a = lerp_angle(g.a, c.ang, 1 - exp(-dt * 7)); var w := minf(1, g.v / .8); g.f += g.v * dt * 9; var o := g.fila * COLS; var lejos := D > 4; var fe: float = c.get("feliz", 0.0); var y0: float = c.get("y", 0.0)
	var d := wrapf(atan2(ojo.x - g.x, ojo.z - g.z) - g.a, -PI, PI); g.l = lerpf(g.l, clampf(d, -.9, .9) if D < 3 and absf(d) < 1.7 else sin(t * .7) * .3, 1 - exp(-dt * 5))
	if c.tipo == "chispa":
		pon(o, Transform3D(Basis.from_euler(Vector3(w * .3 + (sin(t * 20) * .12 if c.get("ladra", 0.0) > 0 else 0.0), g.a + g.l + fe * t * 6, sin(t * 1.7) * .08)), Vector3(g.x, y0 + .95 + sin(t * 2.1) * .05 + fe * absf(sin(t * 7)) * .15, g.z)))
		if g.sig != (2 if lejos else 1): _partes(g, 2 if lejos else 1, [["acc.chispa", 0, c.get("col", Color(.62, .52, .35))]], lejos)
		return
	g.s = lerpf(g.s, 1.0 if c.get("sienta", false) and w < .15 else 0.0, 1 - exp(-dt * 6)); var si := g.s; var lad: float = c.get("ladra", 0.0); var root := Transform3D(Basis(Vector3.UP, g.a), Vector3(g.x, y0 + .355 + absf(sin(g.f)) * .02 * w - si * .06 + fe * absf(sin(t * 9)) * .06, g.z)); var tor := J(root, 0, 0, 0, -si * .62); pon(o, tor)
	pon(o + 3, J(tor, 0, .19, .27, si * .55 - w * .12 - (maxf(0, sin(t * 16)) * .35 if lad > 0 else 0.0) + (absf(sin(t * 6)) * -.12 if fe > 0 else 0.0), g.l, sin(t * 1.3) * .08)); pon(o + 6, J(tor, 0, .11, .21, .3)); pon(o + 9, J(tor, 0, .05, -.21, -.35 - si * .3, sin(t * (17 if fe > 0 or D < 2.5 else 5)) * (.7 if fe > 0 or D < 2.5 else .3)))
	for i in 4:
		var del := i < 2; var e := 1 if i % 2 else -1; var f := sin(g.f + (0.0 if i == 0 or i == 3 else PI)) * w; var a := J(tor, e * .05, -.04 if del else -.02, .16 if del else -.17, f * .6 + (si * .62 if del else -si * .9), 0, 0); pon(o + 12 + i * 6, a); pon(o + 15 + i * 6, J(a, 0, -.16, -.005 if del else -.01, maxf(0, -f) * .7 + (0.0 if del else si * 1.5 + .12), 0, 0))
	if g.sig != (2 if lejos else 1):
		var co: Color = c.get("col", Color(.42, .24, .11)); var l := [["acc.ptorso", 0, co], ["acc.pcabeza", 1, co], ["acc.pcollar", 2, W], ["acc.pcola", 3, co]]
		for i in 4: l.append_array([["acc.pmuslo", 4 + i * 2, co], ["acc.ppata", 5 + i * 2, co * (1.7 if i % 3 else 1.0)]])
		_partes(g, 2 if lejos else 1, l, lejos)

# ---------- a qué parte del cuerpo le da un rayo o un filo ----------
const TRAMOS := [["cabeza", 7, 7, .13, .13], ["torso", 0, 7, .2, 0.0], ["brazoL", 9, 11, .085, 0.0], ["brazoR", 10, 12, .085, 0.0], ["anteL", 11, 11, .08, -.27], ["anteR", 12, 12, .08, -.27], ["piernaL", 2, 4, .11, 0.0], ["piernaR", 3, 5, .11, 0.0], ["canillaL", 4, 4, .1, -.42], ["canillaR", 5, 5, .1, -.42]]
static func parte(c: Dictionary, o: Vector3, d: Vector3, largo := 99.0) -> Array: # [parte, punto, distancia relativa a su grosor]
	var g: Cuerpo = c.get("_g"); var alto: float = .15 if c.kind == "bug" else 1.15; var r := ["torso", Vector3(c.x, float(c.get("y", 0.0)) + alto, c.z), 9.0]
	if g == null or g.M.is_empty() or c.kind == "bug": return r
	var cut: int = c.get("cut", 0)
	for i in TRAMOS.size():
		var e: Array = TRAMOS[i]
		if not g.M.has(e[1]) or (i == 0 and cut & 1) or (e[0] in ["brazoL", "anteL"] and cut & (34 if e[0] == "anteL" else 2)) or (e[0] in ["brazoR", "anteR"] and cut & (68 if e[0] == "anteR" else 4)) or (e[0] in ["piernaL", "canillaL"] and cut & (136 if e[0] == "canillaL" else 8)) or (e[0] in ["piernaR", "canillaR"] and cut & (272 if e[0] == "canillaR" else 16)): continue
		var a: Vector3 = g.M[e[1]].origin; var b: Vector3 = g.M[e[2]] * Vector3(0, e[4], 0) if e[4] else g.M[e[2]].origin; var es: float = g.M[e[1]].basis.y.length()
		for k in 5:
			var p := a.lerp(b, k / 4.0); var t_ := clampf((p - o).dot(d), 0, largo); var q: float = p.distance_to(o + d * t_) / (e[3] * es)
			if q < r[2]: r = [e[0], p, q]
	if r[2] > 1.7: r[0] = "torso"
	return r
static func punto(c: Dictionary, q: String) -> Vector3: # centro de una parte del cuerpo
	var g: Cuerpo = c.get("_g")
	if g and not g.M.is_empty():
		for e in TRAMOS:
			if e[0] == q and g.M.has(e[1]): var a: Vector3 = g.M[e[1]].origin; var b: Vector3 = g.M[e[2]] * Vector3(0, e[4], 0) if e[4] else g.M[e[2]].origin; return (a + b) / 2
	return Vector3(c.x, 1.15, c.z)
