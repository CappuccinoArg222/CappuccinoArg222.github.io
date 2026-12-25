extends RefCounted
## Armas de verdad: balas contadas, cargadores que se cambian con la mano, corredera, retroceso, casquillos y peso.
## d = {arma, balas, mag (tiene cargador), ab (corredera trabada atrás, o escopeta quebrada)}. En la cintura y el pecho van tres; las balas, en la panza.
const Gente := preload("res://src/gente.gd"); const E := preload("res://src/extra.gd")
const CAP := {"pistola": 12, "fusil": 30, "recortada": 2, "rayos": 20}
const TIRO := { # cadencia, daño, retroceso, dispersión, ruido, sonido
	"pistola": [.16, 1.35, .16, .008, 1.0, "pistola"], "fusil": [.105, 1.1, .075, .016, 1.0, "fusil"], "recortada": [.28, 1.15, .42, .075, 1.0, "escopeta"], "rayos": [.24, 1.25, .05, .004, .6, "laser"]}
const BOCA := {"pistola": Vector3(0, .046, -.165), "fusil": Vector3(0, .04, -.63), "recortada": Vector3(0, .032, -.37), "rayos": Vector3(0, .03, -.27)}
const POZO := {"pistola": Vector3(0, -.1, .035), "fusil": Vector3(0, -.03, -.1), "recortada": Vector3(0, .03, -.08), "rayos": Vector3(0, -.05, -.1)} # por dónde entra la munición
const ATRAS := {"pistola": Vector3(0, .05, 0), "fusil": Vector3(.03, .052, -.05)}; const FRENTE := {"fusil": Vector3(0, .03, -.3), "recortada": Vector3(0, .02, -.17)}
var g; var acc; var fogon := 0.0; var fogonP := Vector3.ZERO; var fogonC := Color.WHITE; var humo := []; var _z := ["", ""]
func _init(main, a) -> void: g = main; acc = a
func R(): return g.robot
func de(p) -> String: return p.hold.arma if p.hold and p.hold.has("arma") else ""
static func nueva(k: String, n := 0) -> Dictionary: return {"arma": k, "balas": mini(n, CAP.get(k, 0)), "mag": n > 0 or not k in ["pistola", "fusil", "rayos"], "ab": false}

# ---------- fundas y balas en el cuerpo ----------
func zonas() -> Array: # [id, lugar, qué dice]
	var s := -1.0 if g.opt.zurdo else 1.0; var q: Vector3 = acc.mn.cuerpo; var r := q.cross(Vector3.UP) * s; var c: Vector3 = g.cabeza; var y := Vector3.UP; var o := []; var L := ["Cintura", "Cintura", "Pecho"]
	var P := [c + r * .23 - y * .56 + q * .06, c - r * .23 - y * .56 + q * .06, c - r * .02 - y * .47 + q * .13]
	for i in 3: o.append([i, P[i], E.ARMAS[R().arm[i].arma] if R().arm[i] else L[i]])
	for p in g.P:
		var k := de(p)
		if CAP.has(k) and R().mun[k] > 0: o.append(["mun", c - y * .54 + q * .2, "%d balas" % R().mun[k], k]); break
	if g.sim.pa.X.vendas > 0 and g.sim.pa.X.vida < 100: o.append(["venda", c + r * .12 - y * .46 + q * .18, "Venda"])
	return o
func en(p, d := .15) -> Variant:
	var m = null
	for z in zonas(): var l: float = p.pos.distance_to(z[1]); if l < d: d = l; m = z
	return m
func saca(p) -> bool: # apretar con la mano vacía en el cuerpo
	var z = en(p)
	if z == null: return false
	if z[0] is int:
		if R().arm[z[0]] == null: return false
		var d: Dictionary = R().arm[z[0]]; R().arm[z[0]] = null; p.hold = d; g.snd.suena("desenfunda"); p.vibra(.6, 40); _ensena(d.arma); return true
	if z[0] == "mun":
		var k: String = z[3]; var n: int = mini(R().mun[k], CAP[k]); R().mun[k] -= n; p.hold = {"cargador": k, "n": n}; g.snd.suena("take"); p.vibra(.4, 30); return true
	g.sim.pa.X.vendas -= 1; p.hold = {"vd": 0.0}; g.snd.suena("take"); return true
func enfunda(p) -> bool: # soltar en el cuerpo
	var H = p.hold; var z = en(p, .2)
	if H == null or z == null: return false
	if H.has("cargador"): R().mun[H.cargador] += H.n; p.hold = null; g.snd.suena("put"); return true
	if H.has("arma") and z[0] is int:
		var otra = R().arm[z[0]]; H.erase("_s"); R().arm[z[0]] = H; p.hold = null; g.snd.suena("enfunda"); p.vibra(.5, 40)
		if otra: g.fis.crea(otra, Transform3D(Basis.IDENTITY, p.pos))
		R().guardar(); return true
	return false
func _ensena(k: String) -> void:
	match k:
		"pistola": acc.mn.una_vez("pis", "El cargador nuevo está en tu panza:\nmetelo por abajo y tirá de la corredera")
		"recortada": acc.mn.una_vez("rec", "Dos tiros. B o Y la abre: poné los cartuchos\ny cerrala con un golpe de muñeca")
		"fusil": acc.mn.una_vez("fus", "Pesa: agarralo con las dos manos")
		"machete", "cano": acc.mn.una_vez("mac", "Movelo con fuerza para pegar")

# ---------- cómo queda en la mano ----------
func pose(p, M: Transform3D, otra) -> Transform3D:
	var d: Dictionary = p.hold; var b: Basis = p.mando.global_basis.orthonormalized() if not p.es_mano else p.giro(); var o: Vector3 = p.pos; var f = p.fis
	if f.has("dos") and f.dos:
		if not otra.on or not otra.press_g or otra.hold != null: f.dos = false
		else: var v: Vector3 = otra.pos - o + Vector3(0, .02, 0); if v.length() > .08: b = b.slerp(Basis.looking_at(v.normalized(), b.y), .85)
	f.kick = lerpf(f.get("kick", 0.0), 0.0, 1 - exp(-g.dt * (11.0 if d.arma != "recortada" else 7.0))); var k: float = f.kick
	b = b * Basis(Vector3.RIGHT, k * .9) * Basis(Vector3.UP, f.get("lat", 0.0) * k); return Transform3D(b, o + b.z * k * .16)
func punta(p) -> Vector3: return p.fis.T * BOCA.get(p.hold.arma, Vector3(0, 0, -.4))
func dibuja(d: Dictionary, T: Transform3D) -> void:
	var m = g.mundo; var k: String = d.arma; var s: float = move_toward(d.get("_s", 0.0), 1.0 if d.get("ab", false) else 0.0, g.dt * 14); d._s = s
	match k:
		"pistola":
			m.cosa("arma.pistola", T); m.cosa("a_corredera", T * Transform3D(Basis.IDENTITY, Vector3(0, 0, s * .034)))
			if d.get("mag", true): m.cosa("a_cargador", T)
		"fusil":
			m.cosa("arma.fusil", T); m.cosa("a_cerrojo", T * Transform3D(Basis.IDENTITY, Vector3(0, 0, s * .05)))
			if d.get("mag", true): m.cosa("a_cargadorf", T)
		"recortada": m.cosa("arma.recortada", T); m.cosa("a_canos", T * Transform3D(Basis(Vector3.RIGHT, -s * .75), Vector3(0, .032, -.062)))
		"rayos":
			m.cosa("arma." + ("dorada" if g.sim.pa.X.prem.has("dorada") else "rayos"), T)
			if d.get("mag", true): m.cosa("a_celda", T)
		"cano": m.cosa("c_cano", T)
		_: m.cosa("arma." + k, T)
func dibuja_municion(d: Dictionary, T: Transform3D) -> void:
	if d.cargador == "recortada":
		for i in d.n: g.mundo.cosa("a_cartucho", T * Transform3D(Basis.IDENTITY, Vector3(i * .024 - .012, 0, 0)))
	else: g.mundo.cosa({"pistola": "a_cargador", "fusil": "a_cargadorf", "rayos": "a_celda"}[d.cargador], T)
func dibuja_cuerpo() -> void:
	if g.moch.abierta(): return
	var q: Vector3 = acc.mn.cuerpo; var s := -1.0 if g.opt.zurdo else 1.0
	for z in zonas():
		if z[0] is int:
			var d = R().arm[z[0]]
			if d == null: continue
			var b := Basis.looking_at(Vector3(0, -1, 0) + q * .22, q) if z[0] < 2 else Basis.looking_at((q.cross(Vector3.UP) * -s * .55 + Vector3(0, -1, 0)).normalized(), q); dibuja(d, Transform3D(b, z[1]))
		elif z[0] == "mun": dibuja_municion({"cargador": z[3], "n": mini(2, R().mun[z[3]])}, Transform3D(Basis(Vector3.UP, atan2(q.x, q.z)), z[1]))
		else: g.mundo.cosa("venda", Transform3D(Basis(Vector3.UP, atan2(q.x, q.z)), z[1]))

# ---------- recargar ----------
func boton(p, cual: String) -> bool: # B/Y larga el cargador o abre la escopeta; A/X suelta la corredera o la cierra
	var d = p.hold
	if d == null or not d.has("arma") or not CAP.has(d.arma): return false
	if cual == "b":
		if d.arma == "recortada":
			if d.ab: _cierra(p, d)
			else: _abre(p, d)
		elif d.get("mag", true): _larga(p, d)
	elif d.get("ab", false): _cierra(p, d)
	return true
func _abre(p, d: Dictionary) -> void:
	d.ab = true; g.snd.golpe("quiebra", p.pos)
	for i in d.get("vacias", 0): _vaina(p.fis.T, Vector3(i * .03 - .015, .06, .02), p.fis.T.basis.z * 1.2 + Vector3(0, 1.2, 0), "recortada")
	d.vacias = 0
func _cierra(p, d: Dictionary) -> void: d.ab = false; g.snd.golpe("cerrojo" if d.arma != "recortada" else "quiebra", p.pos); p.vibra(.8, 50)
func _larga(p, d: Dictionary) -> void: # el cargador cae; lo que le quedaba vuelve a la panza
	R().mun[d.arma] += d.balas; d.balas = 0; d.mag = false; g.snd.golpe("cargador", p.pos)
	g.fis.crea({"cargador": d.arma, "n": 0}, p.fis.T * Transform3D(Basis.IDENTITY, Vector3(0, -.06, 0)), -p.fis.T.basis.y * 1.2)
func _recarga(p, o) -> void: # o: la mano que trae la munición
	var d = p.hold; var H = o.hold
	if d == null or H == null or not H.has("cargador") or not d.has("arma") or d.arma != H.cargador or H.n < 1: return
	if (p.fis.T * POZO[d.arma]).distance_to(o.pos) > .11: return
	if d.arma == "recortada":
		if not d.ab: return
		var n: int = mini(H.n, 2 - d.balas); d.balas += n; H.n -= n; d.vacias = 0
		if H.n > 0: R().mun.recortada += H.n
	else:
		if d.get("mag", true): _larga(p, d)
		var vacia: bool = d.balas < 1; d.balas = H.n; d.mag = true; d.ab = vacia and d.arma != "rayos"
	o.hold = null; g.snd.golpe("carga", p.pos); p.vibra(1, 60); o.vibra(1, 60)
func manipula(p, dt: float) -> void: # la otra mano sobre el arma, y el golpe de muñeca
	var d = p.hold
	if d == null or not d.has("arma"): return
	var o = g.P[1 - p.i]
	if not o.on: return
	_recarga(p, o)
	if d.get("ab", false) and o.hold == null and o.press_g and ATRAS.has(d.arma): # tirar de la corredera
		var l: Vector3 = p.fis.T.affine_inverse() * o.pos - ATRAS[d.arma]
		if o.get_meta("tira", false) and l.z > .035: _cierra(p, d); o.set_meta("tira", false)
		elif l.length() < .1: o.set_meta("tira", true)
	elif not o.press_g: o.set_meta("tira", false)
	if d.arma == "recortada" and d.ab and d.balas > 0 and p.fis.w.length() > 9: _cierra(p, d)
func agarra_dos(o) -> bool: # la mano libre sostiene el arma larga de la otra
	var p = g.P[1 - o.i]
	if p.hold == null or not p.hold.has("arma"): return false
	var k: String = p.hold.arma
	if FRENTE.has(k) and (p.fis.T * FRENTE[k]).distance_to(o.pos) < .16: p.fis.dos = true; o.vibra(.5, 40); g.snd.golpe("take", o.pos); return true
	return ATRAS.has(k) and p.hold.get("ab", false) and (p.fis.T * ATRAS[k]).distance_to(o.pos) < .13

# ---------- tirar ----------
func gatillo(p, recien: bool) -> void:
	var d: Dictionary = p.hold; var k: String = d.arma
	if not TIRO.has(k) or (not recien and k != "fusil") or g.t < p.get_meta("prox", 0.0): return
	var S: Array = TIRO[k]
	if d.balas < 1 or d.get("ab", false) or not d.get("mag", true):
		if recien: g.snd.golpe("vacia", p.pos); p.vibra(.3, 20); acc.mn.una_vez("vacia", "Vacía. Las balas van en tu panza:\nllevalas al arma con la otra mano" if R().mun[k] > 0 else "No te quedan balas. Buscalas por la ciudad\no comprale al vendedor ambulante")
		return
	p.set_meta("prox", g.t + S[0]); d.balas -= 1; d._s = 1.0; d.vacias = d.get("vacias", 0) + 1
	if d.balas < 1 and k in ["pistola", "fusil"]: d.ab = true
	var f = p.fis; var T: Transform3D = f.T; var o := punta(p); var dir := -T.basis.z; var dos: float = .45 if f.get("dos", false) else 1.0; var gol: float = 1.0
	for i in (9 if k == "recortada" else 1): var q: Vector3 = (dir + (T.basis.x * randfn(0, 1) + T.basis.y * randfn(0, 1)) * S[3]).normalized(); _bala(o, q, S[1] * (1 + .25 * g.sim.pa.nivel("filo")) * (1.3 if k == "rayos" and g.sim.pa.X.prem.has("dorada") else 1.0) * gol, k, i == 0)
	f.kick = f.get("kick", 0.0) + S[2] * dos * (1.4 if not p.es_mano else 1.0); f.lat = randf() - .5; f.T.origin += T.basis.z * S[2] * .10; p.vibra(1.0 if k == "recortada" else .8, 130 if k == "recortada" else 45)
	fogon = .06; fogonP = o; fogonC = Color(1, .72, .32) if k != "rayos" else Color(.4, 1, .35); g.snd.golpe(S[5], o, 1.0)
	if k == "rayos": g.mundo.rayo(o, _fin, Color(.35, 1, .3))
	else:
		g.mundo.chispazo(o + dir * .05, 10 if k != "recortada" else 24, Color(1, .7, .3), 3.5, .22)
		for i in 5 if k != "recortada" else 12: humo.append([o + dir * i * .05, dir * randf_range(.4, 1.3) + Vector3(randf() - .5, randf() * .5, randf() - .5) * .4, 0.0, randf_range(.5, 1.1)])
		if k != "recortada": _vaina(T, Vector3(.02, .05, -.03), T.basis.x * randf_range(1.3, 2.0) + T.basis.y * randf_range(1, 1.7), k)
	g.ciu_ruido(o, S[4]); g.sim.stat("tiros")
func _vaina(T: Transform3D, a: Vector3, v: Vector3, k: String) -> void: g.fis.crea({"vaina": k}, T * Transform3D(Basis(Vector3.RIGHT, PI / 2), a), v, Vector3(randf(), randf(), randf()) * 20)
var _fin := Vector3.ZERO
func _bala(o: Vector3, d: Vector3, dano: float, k: String, primera: bool) -> void:
	var L := 60.0; var h := {}; var suelto := {}
	if not acc.sitio:
		h = g.fis.rayo(o, o + d * L, 1 | 16)
		if h: L = o.distance_to(h.position)
		suelto = g.fis.rayo(o, o + d * L, 2)
	_fin = o + d * L; var m = null; var mt := L; var mp := []
	for e in acc.enemigos():
		if e.st == "down" or e.gone: continue
		var c := Vector3(e.x, float(e.get("y", 0.0)) + (.15 if e.kind == "bug" else 1.0), e.z) - o; var t := c.dot(d)
		if t < 0 or t > mt + .6 or c.length_squared() - t * t > 1.4: continue
		if e.kind == "bug":
			if c.length_squared() - t * t < .07: m = e; mt = t; mp = ["torso", o + d * t, 0.0]
			continue
		var q: Array = Gente.parte(e, o, d)
		if e.get("_g") == null or t > 25: var pt := o + d * t; q = ["cabeza" if pt.y - e.get("y", 0.0) > 1.45 else "torso", pt, 0.0 if Vector2(pt.x - e.x, pt.z - e.z).length() < .24 and pt.y - e.get("y", 0.0) < 1.75 and pt.y > e.get("y", 0.0) else 9.0] # de lejos no está animado
		if q[2] < 1.2 and o.distance_to(q[1]) < mt + .15: m = e; mt = o.distance_to(q[1]); mp = q
	var b = g.sim.pa.vi.bes
	if b != null and b.st != "cae" and not acc.sitio:
		var bb := AABB(Vector3(b.x - 3.4, 0, g.mundo.ZB - 1.7), Vector3(6.8, 5.6, 3.4)); var hh: Variant = bb.intersects_ray(o, d)
		if hh != null and o.distance_to(hh) < mt: g.sim.pa.vi.hiere(dano * .8); g.mundo.sangrar(hh, -d, 6); return
	if g.acc.feria.juego == "tiro": g.acc.feria.tira(o, d)
	if m != null:
		_fin = mp[1]; acc._pega(m, dano * (clampf(1.3 - mt / 14, .25, 1.2) if k == "recortada" else 1.0), mp[0], d, k == "recortada"); acc._empuja(m, d, .05 if k != "recortada" else .12); return
	if suelto and suelto.collider is RigidBody3D and not suelto.collider.freeze: suelto.collider.apply_impulse(d * 1.6, suelto.position - suelto.collider.global_position); _romper(suelto.collider, suelto.position)
	if h: # marca en la pared: polvo, chispas y el rebote
		if primera or randf() < .4: g.mundo.chispazo(h.position, 7, Color(1, .8, .5), 2.4, .25); g.snd.golpe("rebote", h.position, .7)
		for i in 3: humo.append([h.position + h.normal * .03, h.normal * randf_range(.3, .9) + Vector3(randf() - .5, randf() * .4, randf() - .5) * .5, 0.0, randf_range(.6, 1.3)])
		g.mundo.agujero(h.position, h.normal)
func _romper(b: RigidBody3D, p: Vector3) -> void:
	for e in g.fis.lista() + g.fis.nat:
		if e.get("_b") == b and e.d.has("bot"): acc.mn.rompe(e, p); return

# ---------- pegar con lo que se tiene en la mano ----------
func cuerpo_a_cuerpo(p, dt: float) -> void:
	var d = p.hold
	if d == null or not d.has("arma") or not d.arma in ["machete", "cano"]: return
	var f = p.fis; var T: Transform3D = f.T; var pu: Vector3 = g.rig.to_local(T * Vector3(0, 0, -.5)); var a: Vector3 = f.get("pu", pu); f.pu = pu; var v := (pu - a).length() / maxf(dt, .001)
	if v < 2.2: return
	for e in acc.enemigos().duplicate():
		if e.st == "down" or e.get("_cm", 0.0) > g.t or Vector2(e.x - p.pos.x, e.z - p.pos.z).length() > 1.4 or absf(e.get("y", 0.0) + 1 - p.pos.y) > 1.6: continue
		var q: Array = Gente.parte(e, T.origin, -T.basis.z, .62)
		if q[2] < 1.3 or (e.kind == "bug" and (T * Vector3(0, 0, -.55)).distance_to(Vector3(e.x, e.get("y", 0.0) + .15, e.z)) < .35):
			var co: bool = d.arma == "machete"; e._cm = g.t + .32; g.snd.golpe("tajo" if co else "golpe", q[1]); p.vibra(1, 80); var w: Vector3 = (g.rig.to_global(pu) - g.rig.to_global(a)).normalized(); acc._pega(e, (3.2 if co else 2.0) * (1 + .25 * g.sim.pa.nivel("filo")) * clampf(v / 5, .6, 1.6) * acc.mn.fuerza(), q[0], w, co); acc._empuja(e, w, .12 if co else .22); e.hurt = maxf(e.hurt, .55); f.T.origin -= w * .08; return

func cuadro(dt: float) -> void:
	fogon = maxf(0, fogon - dt)
	for p in g.P: manipula(p, dt); cuerpo_a_cuerpo(p, dt)
	for p in g.P: # un golpecito cuando la mano llega a algo del cuerpo
		var z = en(p) if p.on and p.hold == null else null; var k: String = str(z[0]) if z != null and (not z[0] is int or R().arm[z[0]] != null) else ""
		if k != _z[p.i]: _z[p.i] = k; p.vibra(.3 if k else 0.0, 20)
	dibuja_cuerpo()
	for h in humo: h[2] += dt; h[0] += h[1] * dt; h[1] *= exp(-dt * 2.6); h[1].y += dt * .15
	humo = humo.filter(func(h): return h[2] < h[3])
	if humo.size() > 60: humo = humo.slice(-60)
	g.mundo.dibuja_humo(humo, fogon, fogonP, fogonC, g.cam.global_basis)
