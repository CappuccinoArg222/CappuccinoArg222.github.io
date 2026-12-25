extends RefCounted
## Personas, robots, saqueadores y bichos. Port de super/src/gente.js: acá se calculan las articulaciones y la placa mueve los vértices.
const Lote := preload("res://src/lote.gd")
const FILAS := 80; const ART := 16
class Cuerpo: # estado visual de una persona; x, z siguen a la simulación con suavidad
	var x := 0.0; var z := 0.0; var fila := 0; var px := 0.0; var pz := 0.0; var v := 0.0; var a := 0.0; var l := 0.0; var f := 0.0; var s := 0.0; var h := 1.72; var sig := -1; var partes := []; var visto := 0
var lotes := {}; var sombra: Lote; var H := PackedVector4Array(); var img: Image; var tex: ImageTexture; var libres := []; var firma := -1; var cuadro := 0; var t := 0.0; var activos := {}
var SK; var HA; var SH; var PA; var ME; var RD; var RC := {}; const W := Color(1, 1, 1)

static func rnd(s: float) -> float: var x := sin(s * 127.1) * 43758.5453; return x - floorf(x)
static func cols(l: Array) -> Array: return l.map(func(h): return Color(h).srgb_to_linear())
func _init(padre: Node, mallas: Dictionary, mat: ShaderMaterial, matS: Material, quad: Mesh) -> void:
	SK = cols(["#e2b594", "#d09a72", "#b27a52", "#8f5c3c", "#6b422c", "#9fb06a", "#dcb8a0"]); HA = cols(["#2a1c14", "#4a2f1c", "#7a4a26", "#a8834a", "#1a1a1e", "#8d8d86", "#8a3d24"]); SH = cols(["#8a4a34", "#4f6b62", "#a8843c", "#5e6b3f", "#6e5a72", "#a89a78", "#3f4a52", "#7a5238", "#3f7a74", "#8f6a4a"]); PA = cols(["#3f4550", "#4a4038", "#5e5a48", "#6b5238", "#2e2c28", "#4a3a40"]); ME = cols(["#b9b39c", "#5f8f88", "#b0563a", "#c79a3a"]); RD = cols(["#9c3a24"])[0]
	for e in [["cajero", "#a8762c"], ["repositor", "#3f7a80"], ["limpieza", "#6f8a3a"], ["guardia", "#4a5236"], ["compras", "#7a3a34"]]: RC[e[0]] = cols([e[1]])[0]
	H.resize(FILAS * ART * 3); img = Image.create_from_data(ART * 3, FILAS, false, Image.FORMAT_RGBAF, H.to_byte_array()); tex = ImageTexture.create_from_image(img); mat.set_shader_parameter("huesos", tex)
	for k in mallas:
		if k.begins_with("gente."): lotes[k.substr(6)] = Lote.new(padre, mallas[k], mat)
	sombra = Lote.new(padre, quad, matS)
	for i in FILAS: libres.append(FILAS - 1 - i)

static func J(p: Transform3D, x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D: return p * Transform3D(Basis.from_euler(Vector3(rx, ry, rz), EULER_ORDER_XYZ), Vector3(x, y, z))
func pon(o: int, m: Transform3D) -> void:
	var b := m.basis; var q := m.origin; H[o] = Vector4(b.x.x, b.y.x, b.z.x, q.x); H[o + 1] = Vector4(b.x.y, b.y.y, b.z.y, q.y); H[o + 2] = Vector4(b.x.z, b.y.z, b.z.z, q.z)

func cuadrar(sim, dt: float, ojo: Vector3, mira: Vector3) -> void:
	t += dt; cuadro += 1; sombra.begin(); var fir := 17; var lista := []
	for c in sim.cust: fir = _uno(c, "", dt, ojo, mira, lista, fir)
	for s in sim.S.staff: fir = _uno(s, s.role, dt, ojo, mira, lista, fir)
	for f in sim.foes: fir = _uno(f, "", dt, ojo, mira, lista, fir)
	sombra.end(); img.set_data(ART * 3, FILAS, false, Image.FORMAT_RGBAF, H.to_byte_array()); tex.update(img)
	if fir != firma:
		firma = fir
		for k in lotes: lotes[k].begin()
		for g in lista:
			for p in g.partes: p[0].buf.append_array(p[1])
		for k in lotes: lotes[k].end()
		for f in activos.keys(): # el que se fue devuelve su lugar
			if activos[f].visto != cuadro: activos.erase(f); libres.append(f)
func _uno(c: Dictionary, role: String, dt: float, ojo: Vector3, mira: Vector3, lista: Array, fir: int) -> int:
	var g: Cuerpo = c.get("_g")
	if g == null or activos.get(g.fila) != g:
		if libres.is_empty(): return fir
		g = Cuerpo.new(); g.fila = libres.pop_back(); g.x = c.x; g.z = c.z; g.px = c.x; g.pz = c.z; g.a = c.ang; g.f = rnd(c.seed) * 6; c._g = g; activos[g.fila] = g
	var sua := minf(1, dt * 20) if absf(c.x - g.x) + absf(c.z - g.z) < 1 else 1.0; g.x += (c.x - g.x) * sua; g.z += (c.z - g.z) * sua; g.visto = cuadro; var bicho: bool = c.get("kind", "") == "bug"; var jefe: bool = c.get("kind", "") == "boss"; var dx := g.x - ojo.x; var dz := g.z - ojo.z; var D := sqrt(dx * dx + dz * dz)
	var sw := .6 if bicho else (1.2 if jefe else .8); sombra.push(Transform3D(Basis.from_scale(Vector3(sw, 1, sw)), Vector3(g.x, .012, g.z)))
	var atras := D > 1.6 and dx * mira.x + dz * mira.z < -.25 * D # detrás del jugador no se anima ni se dibuja
	if D > 26 or atras: return fir * 31 + 7
	if D < 9 or (cuadro + g.fila) % 2 == 0:
		if bicho: _bicho(c, g, dt)
		else: _persona(c, g, role, dt if D < 9 else dt * 2, ojo, D)
	lista.append(g); return fir * 31 + g.fila * 4096 + g.sig

func _partes(g: Cuerpo, sig: int, l: Array) -> void: # l: [pieza, articulación, color]
	g.sig = sig; g.partes = l.map(func(e): return [lotes[e[0]], Lote.fila(Transform3D.IDENTITY, e[2].r, e[2].g, e[2].b, g.fila, e[1], 1.0 if e[0] == "reye" else 0.0)])

func _persona(c: Dictionary, g: Cuerpo, role: String, dt: float, ojo: Vector3, D: float) -> void:
	var s: int = c.seed; var st: String = c.get("st", ""); var foe: bool = c.has("kind"); var boss: bool = foe and c.kind == "boss"; var bot := not foe and s % 11 == 0; var h := 1.32 if boss else (1.03 if foe else .94 + rnd(s) * .12)
	var v := Vector2(g.x - g.px, g.z - g.pz).length() / maxf(dt, .001); g.px = g.x; g.pz = g.z; g.v = lerpf(g.v, minf(v, 3), 1 - exp(-dt * 10)); g.a = lerp_angle(g.a, c.ang, 1 - exp(-dt * 9)); g.h = 1.72 * h
	var w := minf(1, g.v / 1.1); var run := clampf((g.v - 1.5) / .8, 0, 1); g.f += g.v * dt * (4.3 - run) / h; var dn := minf(1, (1.6 - c.t) * 2.6) if foe and st == "down" else 0.0
	g.s = lerpf(g.s, 1.0 if c.get("fear", false) else 0.0, 1 - exp(-dt * 7)); var sc := g.s; var hurt: float = maxf(0, c.get("hurt", 0.0)) * 2; var sn := sin(g.f); var cs := cos(g.f); var br := sin(t * 1.6 + s)
	var root := Transform3D(Basis(Vector3.UP, g.a) * Basis.from_scale(Vector3(h * (1 + (rnd(s + 2) - .5) * .14), h, h)), Vector3(g.x, 0, g.z))
	if dn: root = root * Transform3D(Basis(Vector3.RIGHT, -dn * dn * 1.5), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -dn * .1))
	var look := sin(t * .55 + s) * .35 * (1 - w)
	if D < 2.8 and not foe:
		var d := wrapf(atan2(ojo.x - g.x, ojo.z - g.z) - g.a, -PI, PI)
		if absf(d) < 1.5: look = d * .85
	g.l = lerpf(g.l, look, 1 - exp(-dt * 5)); var o := g.fila * ART * 3; var carga: bool = c.get("_b") != null; var bolsa: bool = c.get("bag", false); var canasta: bool = c.has("cart") and st != "out" and st != "pay"; var trabaja: bool = c.get("work", false); var cerca := D < 9
	var sig := (1 if bolsa else 0) | (2 if canasta else 0) | (4 if cerca else 0) | (s % 97) << 4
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
			var col: Color = RC[role] if role else ME[(s >> 3) % 4]; var l := [["rskirt", 0, col], ["rbody", 6, col], ["rhead", 7, col], ["reye", 7, Color(1.4, 1.0, .35)], ["rarm", 9, W], ["rarm", 10, W], ["rclaw", 11, col], ["rclaw", 12, col]]
			if bolsa: l.append(["bag", 13, W])
			if canasta: l.append(["basket", 13, W])
			_partes(g, sig, l)
		return
	var bob := absf(cs) * .03 * w - .015 * w - sc * .4 + (absf(sin(t * 3 + s)) * .012 if foe and w < .02 else 0.0); var pel := J(root, 0, .885 + bob, 0, 0, sn * .1 * w, (1 - w) * sin(t * .5 + s) * .02); pon(o, pel); pon(o + 3, J(pel, 0, .07, 0))
	var warn: bool = c.get("warn", false)
	for e in [-1, 1]:
		var th: float = -e * sn * (.5 + run * .35) * w; var kn: float = (.12 + maxf(0, e * cs) * (.95 + run * .5)) * w; th = th * (1 - sc) - 1.12 * sc; kn = kn * (1 - sc) + 2.0 * sc
		if warn and st == "queue" and e > 0 and w < .1: th -= maxf(0, sin(t * 9)) * .06
		var a := J(pel, e * .08, -.02, 0, th, 0, e * .03); var q := 0 if e < 0 else 3; pon(o + 6 + q, a); pon(o + 12 + q, J(a, 0, -.42, 0, kn))
	var habla: bool = c.get("say", "") != ""; var lean := .05 * w + run * .22 + sc * .5 - hurt * .7 + (.12 if st == "pick" else 0.0); var tor := J(pel, 0, .06, 0, lean + br * .012, -sn * .16 * w + (sin(t * 40) * .1 if hurt else 0.0), 0); pon(o + 18, tor)
	pon(o + 21, J(tor, 0, .52, .01, -lean * .7 + sc * .5 + (sin(t * 9) * .05 if habla else 0.0), g.l + sn * .1 * w, sin(t * .8 + s) * .04)); pon(o + 24, J(tor, 0, .49, 0))
	var bk := canasta and not role and not foe; var cruza := not foe and st == "queue" and warn and w < .1; var apunta: bool = c.get("aim", false)
	for e in [-1, 1]:
		var q: float = e * sn; var ax := q * (.45 + run * .5) * w + br * .02; var az: float = e * (.09 + run * .05); var ex := -.22 - .25 * w - run * .9; var ay := 0.0
		if carga: ax = -.62; ex = -.95; az = -e * .02
		elif st == "pick" and e > 0: var r := .5 + .5 * sin(t * 6 + s); ax = -.75 - r * .75; ex = -1.1 + r * .85
		elif role == "guardia" and apunta: ax = -1.35; ex = -.12; az = -e * (.02 if e > 0 else .32)
		elif trabaja: var r := sin(t * 6 + e * 1.5); ax = -.85 - r * .3; ex = -.75 + r * .35; ay = -e * .2
		elif cruza: ax = -.55; ex = -1.75; ay = -e * .9
		elif st == "pay" and e > 0 and w < .2: ax = -.95; ex = -.35 + sin(t * 2) * .05
		elif st == "out" and habla and e > 0: ax = -2.5; ex = -.35; az = .25 + sin(t * 9) * .3
		elif (bolsa or bk) and e < 0: ax *= .25; ex = -.12
		if foe:
			if e > 0: var r := sin(t * 8) if st == "loot" and trabaja else sin(g.f * .5); ax = -1.3 - r * .55; ex = -.7
			if st == "run": ax = -2.4 + q * .5; ex = -.6
		if sc > .05: ax = ax * (1 - sc) - 2.55 * sc + sin(t * 24) * .04 * sc; ex = ex * (1 - sc) - 1.5 * sc; az = az * (1 - sc) - e * .25 * sc
		if dn: ax = -2.2 * dn; az = e * dn
		var a := J(tor, e * .185, .415, 0, ax, ay, az); var fo := J(a, 0, -.27, 0, ex); var k := 0 if e < 0 else 3; pon(o + 27 + k, a); pon(o + 33 + k, fo)
		if e > 0 and role == "guardia": pon(o + 42, J(fo, 0, 0, 0, 1.47 if apunta else -.5))
		if e < 0 and (bk or bolsa): pon(o + 39, J(fo, 0, 0, 0, -ax - ex - lean, 0, -az))
	if g.sig == sig: return
	var sk: Color = SK[s % 7]; var ha: Color = HA[(s >> 3) % 7]; var sh: Color = RD if foe else ((RC.guardia if role == "guardia" else Color(.62, .55, .42)) if role else SH[(s >> 5) % 10]); var pa: Color = PA[(s >> 7) % 6]; var gg := s >> 9
	var l := [["hip", 0, pa], ["thigh", 2, pa], ["thigh", 3, pa], ["shin", 4, pa], ["shin", 5, pa], ["torso", 6, sh], ["head", 7, sk], ["arm", 9, sh], ["arm", 10, sh], ["fore", 11, sh], ["fore", 12, sh]]
	if cerca: l.append_array([["belt", 1, W], ["hand", 11, sk], ["hand", 12, sk]])
	if boss: l.append(["furnace", 6, W])
	elif role and role != "guardia": l.append(["apron", 6, RC[role]])
	elif not role and not foe and gg % 3 == 0: l.append(["pack", 6, W])
	if foe: l.append_array([["skull", 7, W], ["pipe", 12, W], ["spike", 9, Color(.4, .38, .33) if boss else RD], ["spike", 10, Color(.4, .38, .33)]])
	elif role: l.append(["helm" if role == "guardia" else "hat", 7, RC[role]])
	else:
		var k := gg % 7; var pelo := "hair%d" % (s % 3)
		match k:
			0: l.append_array([["gmask", 7, W], ["hood", 7, sh]])
			1: l.append(["hood", 7, SH[(s >> 11) % 10]])
			2: l.append(["hat", 7, SH[7]])
			3: l.append_array([[pelo, 7, ha], ["gogs", 7, W]])
			4: l.append(["helm", 7, SH[(s >> 11) % 10]])
			_: l.append([pelo, 7, ha])
		if k > 1 and s % 2: l.append(["scarf", 8, SH[(s >> 12) % 10]])
	if not foe and (role == "guardia" or gg % 5 == 2): var q := Color(.35, .4, .26) if role else Color(.45, .33, .22); l.append_array([["pad", 9, q], ["pad", 10, q]])
	if role == "guardia": l.append(["rifle", 14, W])
	if bk: l.append(["basket", 13, W])
	if bolsa: l.append(["bag", 13, W])
	_partes(g, sig, l)

func _bicho(c: Dictionary, g: Cuerpo, dt: float) -> void:
	g.a = lerp_angle(g.a, c.ang, 1 - exp(-dt * 12)); var dn: bool = c.st == "down"; var o := g.fila * ART * 3; var root := Transform3D(Basis(Vector3.UP, g.a), Vector3(g.x, .02 if dn else absf(sin(t * 22 + c.seed)) * .012, g.z))
	if dn: root.basis = root.basis * Basis.from_scale(Vector3(1.25, .22, 1.25))
	pon(o, root)
	for i in 6: var e := 1 if i % 2 else -1; pon(o + 3 + i * 3, J(root, e * .11, .1, .13 - (i / 2) * .14, 0, (PI if e < 0 else 0.0) + (0.0 if dn else sin(t * 26 + i * 2.2) * .35), 0))
	if g.sig != 1: _partes(g, 1, [["bug", 0, W], ["bleg", 1, W], ["bleg", 2, W], ["bleg", 3, W], ["bleg", 4, W], ["bleg", 5, W], ["bleg", 6, W]])
