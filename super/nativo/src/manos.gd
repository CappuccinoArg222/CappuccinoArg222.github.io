extends RefCounted
## Lo que se hace con el cuerpo: agarrar y revolear, pegar, tirar cosas, comer, vendarse y hacer señas.
const Datos := preload("res://src/datos.gd"); const E := preload("res://src/extra.gd"); const Mundo := preload("res://src/mundo.gd")
const NO_SE_COME := ["limpieza", "perfumeria", "bazar", "mascotas"]
var g; var acc; var vel := [Vector3.ZERO, Vector3.ZERO]; var cuerpo := Vector3.FORWARD; var agarre := [null, null]; var volando := []; var saludos := []; var boca_t := 0.0
var _ant := [Vector3.INF, Vector3.INF]; var _arr := [0.0, 0.0]; var _dos := 0.0; var _cree := 0.0; var _ola := [[0.0, 0, 0.0], [0.0, 0, 0.0]]; var _pu := 0.0; var _voz := 0.0; var dicho := {}
func _init(main, a) -> void: g = main; acc = a
func fuerza() -> float: return (1.6 if acc.pa.X.mut.has("brazo") else 1.0) * (1.3 if g.robot.tiene("servos") else 1.0)
func rap(p) -> float: return vel[p.i].length()
func una_vez(k: String, t: String) -> void:
	if not dicho.has(k): dicho[k] = 1; g.toast(t)

func enemigo_a_mano(p) -> bool: # con la mano vacía se lo agarra de la ropa
	if p.hold != null: return false
	for f in acc.enemigos():
		if f.kind in ["raider", "palido"] and f.st != "down" and not f.has("_ag") and not f.has("_inm") and not f.has("sombra") and Vector2(f.x - p.pos.x, f.z - p.pos.z).length() < .42 and p.pos.y - f.get("y", 0.0) > .5 and p.pos.y - f.get("y", 0.0) < 1.95: return _agarra(p, f)
	return false
func sube(p) -> bool:
	if agarre[p.i] != null: _suelta_enemigo(p); return true
	return false

# ---------- agarrar y revolear a alguien ----------
func _agarra(p, f: Dictionary) -> bool:
	f._ag = str(g.red.yo); f.aim = false; f.work = false; agarre[p.i] = {"f": f, "t": 0.0}; g.snd.suena("golpe"); p.vibra(1, 80); una_vez("ag", "¡Lo tenés! Revolealo contra algo o contra otro"); return true
func _suelta_enemigo(p) -> void:
	var f: Dictionary = agarre[p.i].f; agarre[p.i] = null; f.erase("_ag"); f.hurt = .8; var v: Vector3 = vel[p.i] * fuerza(); v.y = 0
	if v.length() > 1.2: volando.append([f, v.limit_length(6), .5]); g.snd.suena("tajo"); g.sim.stat("revoleos")
	else: acc._empuja(f, p.d, .4)
func _libre(x: float, z: float, f: Dictionary) -> bool: return acc.sitio.libre(x, z) if acc.sitio else (g.ciu.libre(x, z, f.l) if f.has("l") else g.sim.walk(x, z) and g._region(x, z) == g._region(f.x, f.z))
func _agarrados(dt: float) -> void:
	for p in g.P:
		var a = agarre[p.i]
		if a == null: continue
		var f: Dictionary = a.f; a.t += dt; var v: Vector3 = p.pos - g.cabeza; v.y = 0; v = p.pos + (v.normalized() if v.length() > .05 else g.mira) * .3
		if f.st == "down" or f.gone or not p.on: agarre[p.i] = null; f.erase("_ag"); continue
		if _libre(v.x, v.z, f): f.x = v.x; f.z = v.z
		f.ang = atan2(g.cabeza.x - f.x, g.cabeza.z - f.z)
		if a.t > 3.5 * fuerza(): agarre[p.i] = null; f.erase("_ag"); acc.pa.golpea(5); g.toast("¡Se soltó!")
	for w in volando.duplicate():
		var f: Dictionary = w[0]; w[2] -= dt; var x: float = f.x + w[1].x * dt; var z: float = f.z + w[1].z * dt; var otro = null
		for e in acc.enemigos():
			if not is_same(e, f) and e.st != "down" and e.kind != "bug" and Vector2(e.x - x, e.z - z).length() < .55: otro = e
		if otro != null or not _libre(x, z, f):
			volando.erase(w); g.snd.suena("golpe"); g.mundo.chispazo(Vector3(f.x, f.get("y", 0.0) + 1, f.z), 12, Color(.8, .7, .5), 3); acc._pega(f, 2.6 * fuerza(), "torso", w[1].normalized(), false)
			if otro != null: acc._pega(otro, 2.2, "torso", w[1].normalized(), false); otro.hurt = 1.0
		else:
			f.x = x; f.z = z; f.hurt = .5
			if w[2] <= 0 or f.st == "down": volando.erase(w)
func _punos(dt: float) -> void: # a mano limpia; a los bichos, un manotazo o un pisotón
	_pu -= dt
	if _pu > 0: return
	for e in acc.enemigos().duplicate():
		if e.st == "down" or e.has("sombra"): continue
		var y: float = e.get("y", 0.0); var c: Vector3 = g.cabeza
		if e.kind == "bug":
			if absf(y - g.fis.pies) < .6 and Vector2(e.x - c.x, e.z - c.z).length() < .3 or g.P.any(func(p): return p.on and p.vivo and rap(p) > .8 and p.pos.distance_to(Vector3(e.x, y + .15, e.z)) < .3): _pu = .25; g.snd.suena("squish"); acc._pega(e, 9, "torso", Vector3.DOWN, false); return
			continue
		for p in g.P:
			if not p.on or not p.vivo or p.hold != null or agarre[p.i] != null or rap(p) < 2.3 or Vector2(e.x - p.pos.x, e.z - p.pos.z).length() > .4 or p.pos.y - y < .5 or p.pos.y - y > 1.95: continue
			_pu = .32; g.snd.suena("golpe"); p.vibra(1, 60); acc._pega(e, .8 * fuerza(), "cabeza" if p.pos.y - y > 1.42 else "torso", vel[p.i].normalized(), false); acc._empuja(e, vel[p.i].normalized(), .18 * fuerza()); return

# ---------- cosas revoleadas ----------
func _vuelo() -> void: # lo que viene volando y le pega a alguien; las botellas se rompen
	for e in g.fis.lista().duplicate():
		var v: Vector3 = e.get("_v", Vector3.ZERO)
		if e.get("du", 0) != g.red.yo or not e.get("_b") or e._b.sleeping or v.length() < 3.0 or e.d.has("vaina"): continue
		var q := Vector3(e.x, e.y, e.z)
		if e.d.has("pel") and acc.feria.pega({"p": q, "v": v}): e._b.linear_velocity = v * -.2; continue
		for f in acc.enemigos():
			var y: float = q.y - f.get("y", 0.0)
			if f.st == "down" or f.has("sombra") or f.get("_cv", 0.0) > g.t or Vector2(f.x - q.x, f.z - q.z).length() > (.5 if f.kind == "boss" else .38) or y < 0 or y > (.4 if f.kind == "bug" else 1.95): continue
			f._cv = g.t + .4; var m: float = g.fis.medida(e.d)[2]; acc._pega(f, clampf(m * v.length() * .32, .3, 6.0) * (1.8 if e.d.has("bot") else 1.0), "cabeza" if y > 1.45 else "torso", v.normalized(), false); f.hurt = maxf(f.hurt, .8); acc._empuja(f, v.normalized(), minf(.4, m * .12)); g.snd.golpe("golpe", q)
			if e.d.has("bot"): rompe(e, q)
			else: e._b.linear_velocity = v * -.15
			break
func rompe(e: Dictionary, p: Vector3) -> void: # una botella que estalla: hace ruido y corta
	if not g.fis.lista().has(e) and not g.fis.nat.has(e): return
	if e.has("id") and e.id is String: g.sim.pa.X.ciu.tom[e.id] = 1
	g.fis.borra.call_deferred(e); g.snd.golpe("vidrio", p, 1.0); g.mundo.chispazo(p, 18, Color(.5, .8, .5), 3); g.ciu_ruido(p, .8); var n: int = g.ciu.distrae(p) if not g.sim.remoto else 0
	if n: una_vez("dist", "Fueron a mirar qué fue ese ruido")
func _repone(id: String, p: Vector3, n := 1) -> void: # lo que cae al piso del súper no se pierde
	var u := {"p": id, "n": n}; g.sim.restock([u])
	if u.n < 1: g.sucio = 2; return
	for b in g.sim.S.boxes:
		if b.p == id and b.at == "f": b.n += u.n; return
	var b: Dictionary = g.sim.dropBox(id, u.n); g.sim.putFloor(b, p.x, p.z); g.sucio = 2; g.fis.sucia = true

# ---------- comer, tomar, vendarse y recargar ----------
func boca() -> Vector3: return g.cabeza + Vector3(0, -.1, 0) + (-g.cam.global_basis.z) * .07
func _uso(p, dt: float) -> void:
	var H = p.hold
	if H == null: return
	var o = g.P[1 - p.i]
	if H.has("vd"):
		var br: Vector3 = o.J[1] if o.es_mano else o.pos - o.d * .13
		if o.on and p.pos.distance_to(br) < .19:
			H.vd += rap(p) * dt * .9
			if int(g.t / .2) != p.limpio: p.limpio = int(g.t / .2); p.vibra(.3, 20)
			if H.vd >= 1: p.hold = null; acc.pa.X.vendas += 1; acc.pa.venda(); g.toast("Brazo vendado: +40 de vida")
	elif H.has("yodo") and p.pos.distance_to(boca()) < .15 and boca_t <= 0: boca_t = .9; acc.pa.X.yodo += 1; acc.pa.vi.yodo(); p.hold = null; g.snd.suena("traga")
	elif H.has("p") and H.get("n", 0) > 0:
		var q: Dictionary = Datos.BY[H.p]; var toma: bool = q.shape in ["botella", "vino"] or (q.shape == "lata" and q.lic in ["bebidas", "bodega"])
		if toma and not H.get("dest", false) and o.on and o.hold == null and o.pos.distance_to(p.pos + Vector3(0, q.h * .4, 0)) < .12 and rap(o) > .5: H.dest = true; g.snd.suena("destapa"); o.vibra(.8, 40)
		if p.pos.distance_to(boca()) > .15 or boca_t > 0: return
		boca_t = .9
		if q.lic in NO_SE_COME: g.toast("Eso no se come"); g.snd.suena("error"); return
		if toma and not H.get("dest", false): g.toast("Destapala con la otra mano"); return
		H.n -= 1; H.erase("dest"); var X: Dictionary = acc.pa.X; X.vida = minf(100, X.vida + clampf(q.cost / 45.0, 4, 20)); g.snd.suena("traga" if toma else "come"); p.vibra(.4, 60); g.sim.stat("comidas"); g.toast("%s\nVida %d" % [q.name, X.vida])
		if q.id == "marca": acc.pa.vi.radia(X.marca.bri * 7.0)
		if H.n < 1: p.hold = null

# ---------- señas ----------
func _senas(dt: float) -> void:
	var c: Vector3 = g.cabeza; var alto := [false, false]; _cree -= dt
	for p in g.P:
		alto[p.i] = p.on and p.vivo and p.pos.y > c.y + .03; _arr[p.i] = _arr[p.i] + dt if alto[p.i] else 0.0
		var v: float = vel[p.i].dot(g.mira.cross(Vector3.UP)); var w: Array = _ola[p.i]; w[0] -= dt # saludar: ir y volver con la mano en alto
		if p.on and p.pos.y > c.y - .16 and absf(v) > .35:
			if signf(v) != w[2]: w[1] = w[1] + 1 if w[0] > 0 else 1; w[0] = .55; w[2] = signf(v)
			if w[1] >= 4: w[1] = 0; _saluda()
	_dos = _dos + dt if alto[0] and alto[1] else 0.0
	if _dos > .6 and _cree <= 0 and acc.hay_pelea():
		_cree = 16.0; var n := 0
		for f in acc.enemigos():
			if f.kind != "bug" and f.st != "down" and Vector2(f.x - c.x, f.z - c.z).length() < 10:
				n += 1; f.aim = false; f._cp = 4.0
				f._cree = Time.get_ticks_msec() / 1000.0 + 4.0
				if f.kind == "boss": f._e = 4.0
		if n: g.toast("Se la creen: bajan la guardia\n¡Ahora!"); g.snd.suena("chime")
	var m = acc.pa.mascota
	if m == null or acc.sitio: return
	for i in 2:
		if _arr[i] > .7 and not alto[1 - i] and not acc.hay_pelea(): _arr[i] = -3.0; m.orden = "ven"; m.ot = 8.0; g.snd.suena("silbido"); una_vez("ven", "%s viene cuando levantás una mano.\nEn un asalto, tirá el brazo hacia adelante y ataca" % acc.pa.X.masc.nombre)
		if acc.hay_pelea() and g.P[i].on and g.P[i].hold == null and vel[i].dot(g.mira) > 2.4 and g.P[i].pos.y > c.y - .35 and m.get("orden") != "ataca": m.orden = "ataca"; m.ot = 7.0; g.snd.suena("silbido")
func _saluda() -> void:
	var best = null; var bd := 5.5
	for c in g.sim.cust + acc.pa.amigos if not acc.sitio else acc.sitio.vecinos:
		var v := Vector3(c.x - g.cabeza.x, 0, c.z - g.cabeza.z)
		if v.length() < bd and v.normalized().dot(g.mira) > .7 and not c.has("_hola"): bd = v.length(); best = c
	if best == null: return
	best._hola = 1; best.saluda = true; saludos.append([best, 2.6]); g.sim.happy(.12); g.sim.stat("saludos")
	if best.has("sayT"): g.sim.say(best, "¡Hola, vecino!")
static func voz(c: Dictionary) -> String: return "clienta" if (int(c.seed) >> 2) % 2 == 1 else "cliente" # mismo criterio que gente.gd para el cuerpo

# ---------- por cuadro ----------
func cuadro(dt: float) -> void:
	boca_t -= dt; var inv: Transform3D = g.rig.global_transform.affine_inverse(); var B: Basis = g.rig.global_basis
	for p in g.P:
		var l: Vector3 = inv * p.pos
		if p.on and p.vivo and _ant[p.i].is_finite() and l.distance_to(_ant[p.i]) < .6: vel[p.i] = vel[p.i].lerp(B * (l - _ant[p.i]) / maxf(dt, .001), .55)
		else: vel[p.i] = Vector3.ZERO
		_ant[p.i] = l if p.on and p.vivo else Vector3.INF
		_uso(p, dt)
	cuerpo = cuerpo.lerp(g.mira, 1 - exp(-dt * 3)).normalized() if cuerpo.dot(g.mira) > -.95 else g.mira
	_agarrados(dt); _punos(dt); _vuelo(); _senas(dt)
	for s in saludos.duplicate():
		s[1] -= dt
		if s[1] <= 0: s[0].saluda = false; saludos.erase(s)
