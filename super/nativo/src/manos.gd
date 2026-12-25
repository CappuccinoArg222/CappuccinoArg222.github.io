extends RefCounted
## Lo que se hace con el cuerpo: sacar armas de la cintura o la espalda, recargar, agarrar y revolear, tirar cosas, comer, vendarse y hacer señas.
const Datos := preload("res://src/datos.gd"); const E := preload("res://src/extra.gd"); const Mundo := preload("res://src/mundo.gd")
const NO_SE_COME := ["limpieza", "perfumeria", "bazar", "mascotas"]
var g; var acc; var vel := [Vector3.ZERO, Vector3.ZERO]; var cuerpo := Vector3.FORWARD; var proy := []; var agarre := [null, null]; var volando := []; var saludos := []; var boca_t := 0.0
var _ant := [Vector3.INF, Vector3.INF]; var _h := [null, null]; var _desde := [0.0, 0.0]; var _ya := [false, false]; var _arr := [0.0, 0.0]; var _dos := 0.0; var _cree := 0.0; var _ola := [[0.0, 0, 0.0], [0.0, 0, 0.0]]; var _zona := ["", ""]; var _pu := 0.0; var _paz := 0.0; var _voz := 0.0; var dicho := {}
func _init(main, a) -> void: g = main; acc = a
func fuerza() -> float: return (1.6 if acc.pa.X.mut.has("brazo") else 1.0) * (1.3 if g.robot.tiene("servos") else 1.0)
func rap(p) -> float: return vel[p.i].length()
func una_vez(k: String, t: String) -> void:
	if not dicho.has(k): dicho[k] = 1; g.toast(t)

# ---------- cinturón ----------
func zonas() -> Array: # [qué hay, dónde, cartelito]
	if not g.opt.fund or not acc.hay_pelea(): return []
	var X: Dictionary = acc.pa.X; var s := -1.0 if g.opt.zurdo else 1.0; var r := cuerpo.cross(Vector3.UP) * s; var c: Vector3 = g.cabeza; var y := Vector3.UP; var o := [["rayos", c + r * .25 - y * .52 + cuerpo * .1, "Lanzarrayos"]]
	if X.armas.has("recortada"): o.append(["recortada", c - r * .25 - y * .52 + cuerpo * .1, "Recortada"])
	if X.armas.has("machete"): o.append(["machete", c + r * .24 - y * .04 - cuerpo * .04, "Machete"])
	if acc.tiros < 2 and _tiene("recortada"): o.append(["cart", c - y * .5 + cuerpo * .22, "Cartuchos"])
	if acc.peligro() and acc.sitio.bot > 0: o.append(["bot", c - r * .13 - y * .42 + cuerpo * .2, "Botella: tirala para distraer"])
	if X.vendas > 0 and X.vida < 100: o.append(["venda", c + r * .13 - y * .36 + cuerpo * .19, "Venda: frotala en el otro brazo"])
	return o
func _tiene(k: String) -> bool: return g.P.any(func(p): return p.arma == k)
func en_zona(p) -> Variant:
	for z in zonas():
		if p.pos.distance_to(z[1]) < .15: return z
	return null
func _toma(p, z: Array) -> void:
	var o = g.P[1 - p.i]
	match z[0]:
		"cart": p.hold = {"cart": 1}; p.arma = ""
		"bot": acc.sitio.bot -= 1; p.hold = {"bot": 1}; p.arma = ""
		"venda": p.hold = {"vd": 0.0}; p.arma = ""
		_:
			if p.arma == z[0]: p.arma = "" # la guarda
			else:
				if o.arma == z[0]: o.arma = ""
				p.arma = z[0]; acc.pa.X.arma = z[0]
				if z[0] == "recortada": una_vez("rec", "Dos tiros. Los cartuchos están en tu panza:\nagarralos con la otra mano y llevalos al caño")
				if z[0] == "machete": una_vez("mac", "Movelo rápido para cortar")
	g.snd.suena("click" if z[0] in ["cart", "venda", "bot"] else "take"); p.vibra(.7, 40)

# ---------- apretar y soltar ----------
func baja(p) -> bool:
	var H = p.hold; var z = en_zona(p)
	if z != null and H == null: _toma(p, z); return true
	if H != null and (H.has("cam") or H.has("rod") or H.has("cua")) and p.pos.distance_to(g.cabeza - Vector3(0, .5, 0) + cuerpo * .1) < .2: return soltar(p) # contra el cuerpo se guarda
	if H == null and p.arma == "" and acc.hay_pelea():
		for f in acc.enemigos():
			if f.kind in ["raider", "palido"] and f.st != "down" and not f.has("_ag") and not f.has("_inm") and not f.has("sombra") and Vector2(f.x - p.pos.x, f.z - p.pos.z).length() < .5 and p.pos.y > .4 and p.pos.y < 2: return _agarra(p, f)
	return false
func sube(p) -> bool:
	if _ya[p.i]: _ya[p.i] = false; return true # el botón de soltar ya la tiró: no se va otra al levantarlo
	if agarre[p.i] != null: _suelta_enemigo(p); return true
	var H = p.hold
	if H and (H.has("n") or H.has("bot") or H.has("pel")) and rap(p) > (1.7 if acc.hay_pelea() or not H.has("n") else 2.8) and g.t - _desde[p.i] > .3: tira(p); return true
	return false
func soltar(p) -> bool: # el botón de soltar, o guardar lo que se tiene
	var H = p.hold
	if H == null: return false
	if (H.has("n") or H.has("bot") or H.has("pel")) and rap(p) > (1.3 if acc.hay_pelea() or not H.has("n") else 2.4): tira(p); _ya[p.i] = not p.es_mano; return true
	for k in ["cart", "bot", "pel", "vd", "cam", "rod", "cua"]:
		if H.has(k):
			if k == "bot" and acc.sitio: acc.sitio.bot += 1
			if k == "cua": g.deco.devuelve(H.cua)
			p.hold = null; g.snd.suena("put"); return true
	return false

# ---------- agarrar y revolear a alguien ----------
func _agarra(p, f: Dictionary) -> bool:
	f._ag = str(g.red.yo); f.aim = false; f.work = false; agarre[p.i] = {"f": f, "t": 0.0}; g.snd.suena("golpe"); p.vibra(1, 80); una_vez("ag", "¡Lo tenés! Revolealo contra algo o contra otro"); g.boca.grita("raider", "¡Soltame!", 1) if f.kind == "raider" else null; return true
func _suelta_enemigo(p) -> void:
	var f: Dictionary = agarre[p.i].f; agarre[p.i] = null; f.erase("_ag"); f.hurt = .8; var v: Vector3 = vel[p.i] * fuerza(); v.y = 0
	if v.length() > 1.2: volando.append([f, v.limit_length(6), .5]); g.snd.suena("tajo"); g.sim.stat("revoleos")
	else: acc._empuja(f, p.d, .4)
func _libre(x: float, z: float, f: Dictionary) -> bool: return acc.sitio.libre(x, z) if acc.sitio else (g.sim.walk(x, z) and g._region(x, z) == g._region(f.x, f.z))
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
			volando.erase(w); g.snd.suena("golpe"); g.mundo.chispazo(Vector3(f.x, 1, f.z), 12, Color(.8, .7, .5), 3); acc._pega(f, 2.6 * fuerza(), "torso", w[1].normalized(), false)
			if otro != null: acc._pega(otro, 2.2, "torso", w[1].normalized(), false); otro.hurt = 1.0
		else:
			f.x = x; f.z = z; f.hurt = .5
			if w[2] <= 0 or f.st == "down": volando.erase(w)
func _punos(dt: float) -> void: # a mano limpia
	_pu -= dt
	if _pu > 0 or not acc.hay_pelea(): return
	for p in g.P:
		if not p.on or not p.vivo or p.arma != "" or p.hold != null or agarre[p.i] != null or rap(p) < 2.3 or (not g.opt.fund and acc.habil(p)): continue
		for e in acc.enemigos().duplicate():
			if e.st == "down" or e.kind == "bug" or e.has("sombra") or Vector2(e.x - p.pos.x, e.z - p.pos.z).length() > .4 or p.pos.y < .5 or p.pos.y > 1.95: continue
			_pu = .32; g.snd.suena("golpe"); p.vibra(1, 60); acc._pega(e, .8 * fuerza(), "cabeza" if p.pos.y > 1.42 else "torso", vel[p.i].normalized(), false); acc._empuja(e, vel[p.i].normalized(), .18 * fuerza()); return

# ---------- tirar cosas ----------
func tira(p) -> void:
	var H: Dictionary = p.hold; var v: Vector3 = vel[p.i] * 1.35 * fuerza() + Vector3(0, .6, 0); var q := {"p": p.pos, "v": v, "t": 0.0, "g": randf() * TAU, "k": "bot" if H.has("bot") else ("pel" if H.has("pel") else "prod")}
	if H.has("n"):
		q.id = H.p; H.n -= 1
		if H.n < 1: p.hold = null
	else: p.hold = null
	_desde[p.i] = g.t; proy.append(q); g.snd.suena("tajo"); p.vibra(.4, 25)
func _vuelo(dt: float) -> void:
	for q in proy.duplicate():
		q.t += dt; q.v.y -= 8.5 * dt; q.p += q.v * dt; q.g += dt * 9; var fin := false; var dio := false
		if acc.feria.pega(q): Mundo.Sim.sacar(proy, q); continue
		for e in acc.enemigos().duplicate():
			if e.st == "down" or e.has("sombra") or Vector2(e.x - q.p.x, e.z - q.p.z).length() > (.45 if e.kind == "boss" else .36) or q.p.y > (.35 if e.kind == "bug" else 1.95): continue
			var peso: float = 1.5 if q.k == "bot" else (.3 if q.k == "pel" else clampf(Datos.BY[q.id].w * Datos.BY[q.id].h * Datos.BY[q.id].d * 420, .5, 2.0)); acc._pega(e, peso * clampf(q.v.length() / 5, .5, 1.6), "cabeza" if q.p.y > 1.45 else "torso", q.v.normalized(), false); e.hurt = maxf(e.hurt, .8); dio = true; fin = true; break
		var b = acc.pa.vi.bes
		if b and not fin and not acc.sitio and absf(q.p.x - b.x) < 3 and absf(q.p.z - Mundo.ZB) < 1.6: acc.pa.vi.hiere(.8); fin = true; dio = true
		if q.p.y < .04 or q.t > 4 or (q.t > .1 and q.p.y < 2.8 and (not acc.sitio.libre(q.p.x, q.p.z) if acc.sitio else (absf(q.p.z) < .12 and (q.p.x < 3 or q.p.x > 5)) or q.p.z < -g.sim.dim().y or q.p.x > g.sim.dim().x and q.p.z < 0)): fin = true
		if not fin: continue
		Mundo.Sim.sacar(proy, q); g.mundo.chispazo(q.p, 14 if q.k == "bot" else 5, Color(.5, .8, .5) if q.k == "bot" else Color(.8, .7, .5), 2)
		if q.k == "bot":
			g.snd.suena("vidrio")
			if acc.sitio: var n: int = acc.sitio.distrae(Vector2(q.p.x, q.p.z)); g.boca.grita("raider", "¿Qué fue ese ruido?", 3) if n else null
		elif q.k == "prod":
			g.snd.suena("box")
			if not dio and not acc.sitio: _repone(q.id, q.p)
func _repone(id: String, p: Vector3) -> void: # lo que cae al piso no se pierde
	var u := {"p": id, "n": 1}; g.sim.restock([u])
	if u.n < 1: g.sucio = 2; return
	for b in g.sim.S.boxes:
		if b.p == id and b.at == "f": b.n += 1; return
	var b: Dictionary = g.sim.dropBox(id, 1); g.sim.putFloor(b, p.x, p.z); g.sucio = 2

# ---------- comer, tomar, vendarse y recargar ----------
func boca() -> Vector3: return g.cabeza + Vector3(0, -.1, 0) + (-g.cam.global_basis.z) * .07
func _uso(p, dt: float) -> void:
	var H = p.hold
	if H == null: return
	var o = g.P[1 - p.i]
	if H.has("cart"):
		if o.arma == "recortada" and p.pos.distance_to(o.pos) < .2: acc.tiros = 2; p.hold = null; g.snd.suena("recarga"); p.vibra(1, 60); o.vibra(1, 60)
	elif H.has("vd"):
		var br: Vector3 = o.J[1] if o.es_mano else o.pos - o.d * .13
		if o.on and p.pos.distance_to(br) < .19:
			H.vd += rap(p) * dt * .9
			if int(g.t / .2) != p.limpio: p.limpio = int(g.t / .2); p.vibra(.3, 20)
			if H.vd >= 1: p.hold = null; acc.pa.venda(); g.toast("Brazo vendado: +40 de vida")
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
				if acc.sitio: f._cree = acc.sitio.t + 4.0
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
	if best.has("sayT") and not acc.sitio and best.has("cart"): g.sim.say(best, "¡Hola, vecino!")
	else: g.boca.grita(voz(best), "¡Hola, vecino!", bd)
func ofrece_choque(c: Dictionary) -> void: c._choca = 6.0; c.saluda = true; saludos.append([c, 6.0]); una_vez("choca", "Quiere chocar los cinco: tocale la mano")
func _choca() -> void:
	if acc.sitio: return
	for c in g.sim.cust:
		if c.get("_choca", 0.0) <= 0: continue
		var q: Vector3 = acc.mano_de(c)
		for p in g.P:
			if p.on and p.pos.distance_to(q) < .2: c._choca = 0.0; g.snd.suena("palma"); p.vibra(1, 50); g.mundo.chispazo(q, 10, Color(1, .85, .4), 2); g.sim.happy(.7); g.sim.gain(4); g.sim.stat("choques"); g.sim.say(c, "¡Chocala!"); break
static func voz(c: Dictionary) -> String: return "clienta" if (int(c.seed) >> 2) % 2 == 1 else "cliente" # mismo criterio que gente.gd para el cuerpo

# ---------- por cuadro ----------
func cuadro(dt: float) -> void:
	boca_t -= dt; var inv: Transform3D = g.rig.global_transform.affine_inverse(); var B: Basis = g.rig.global_basis
	for p in g.P:
		var l: Vector3 = inv * p.pos
		if p.on and p.vivo and _ant[p.i].is_finite() and l.distance_to(_ant[p.i]) < .6: vel[p.i] = vel[p.i].lerp(B * (l - _ant[p.i]) / maxf(dt, .001), .55)
		else: vel[p.i] = Vector3.ZERO
		_ant[p.i] = l if p.on and p.vivo else Vector3.INF
		if not is_same(_h[p.i], p.hold): _h[p.i] = p.hold; _desde[p.i] = g.t
		_uso(p, dt)
	cuerpo = cuerpo.lerp(g.mira, 1 - exp(-dt * 3)).normalized() if cuerpo.dot(g.mira) > -.95 else g.mira
	_paz = 0.0 if acc.hay_pelea() else _paz + dt
	if _paz > 2:
		for p in g.P: p.arma = ""
	for z in zonas(): _dibuja_zona(z)
	for p in g.P: # un golpecito cuando la mano llega a algo del cinturón
		var z = en_zona(p) if p.on and p.hold == null else null; var k: String = z[0] if z != null else ""
		if k != _zona[p.i]:
			_zona[p.i] = k
			if k: p.vibra(.35, 25); g.snd.suena("click")
	_agarrados(dt); _punos(dt); _vuelo(dt); _senas(dt); _choca()
	for s in saludos.duplicate():
		s[1] -= dt
		if s[1] <= 0 or s[0].get("_choca", 1.0) <= 0: s[0].saluda = false; saludos.erase(s)
func _dibuja_zona(z: Array) -> void:
	var k: String = z[0]; var q: Vector3 = z[1]; var s := -1.0 if g.opt.zurdo else 1.0; var r := cuerpo.cross(Vector3.UP) * s; var abajo := Basis.looking_at(Vector3(0, -1, 0) + cuerpo * .25, cuerpo)
	if k in ["rayos", "recortada"]:
		if not _tiene(k): g.mundo.cosa("arma." + k, Transform3D(abajo, q))
	elif k == "machete":
		if not _tiene(k): g.mundo.cosa("arma.machete", Transform3D(Basis.looking_at(Vector3(0, -1, 0) - r * .5, -cuerpo), q - cuerpo * .14 - r * .04))
	else: g.mundo.cosa({"cart": "cartuchos", "bot": "botella", "venda": "venda"}[k], Transform3D(Basis(Vector3.UP, atan2(cuerpo.x, cuerpo.z)), q))
func en_mano(p) -> void: # lo que se sostiene y no es mercadería
	var H: Dictionary = p.hold; var b: Basis = p.giro()
	for k in ["cart", "bot", "pel", "vd"]:
		if H.has(k): g.mundo.cosa({"cart": "cartuchos", "bot": "botella", "pel": "pelota", "vd": "venda"}[k], Transform3D(b, p.pos))
func vuelan(D: Dictionary) -> void:
	for q in proy:
		if q.k == "prod": var e: Dictionary = Datos.BY[q.id]; D[e.shape].push(Transform3D(Basis(Vector3(1, .3, .2).normalized(), q.g) * Basis.from_scale(Vector3(e.w, e.h, e.d) * .8), q.p), 1, 1, 1, e.i)
		else: g.mundo.cosa("botella" if q.k == "bot" else "pelota", Transform3D(Basis(Vector3(1, .3, .2).normalized(), q.g), q.p))
