extends RefCounted
## La mochila: se agarra por encima del hombro, se trae al frente y se abre. Arriba, la pila puesta, el cargador, los repuestos y las mejoras; abajo, lo que se junta explorando.
const Robot := preload("res://src/robot.gd"); const Datos := preload("res://src/datos.gd")
const FIJAS := [["puesta", -1, Vector3(-.17, .056, .008)], ["carga", -1, Vector3(-.17, -.056, .008)], ["pilas", 0, Vector3(-.005, .056, .008)], ["pilas", 1, Vector3(.087, .056, .008)], ["pilas", 2, Vector3(.179, .056, .008)], ["pilas", 3, Vector3(-.005, -.056, .008)], ["pilas", 4, Vector3(.087, -.056, .008)], ["pilas", 5, Vector3(.179, -.056, .008)], ["mods", 0, Vector3(-.16, .235, -.022)], ["mods", 1, Vector3(0, .235, -.022)], ["mods", 2, Vector3(.16, .235, -.022)]]
var BAH := FIJAS.duplicate(); var g; var estado := ""; var T := Transform3D.IDENTITY; var quien := 0; var lab := Label3D.new(); var tit := Label3D.new(); var bot := Label3D.new(); var _toca := [-1, -1]; var _hombro := [-9.0, -9.0]; var _zona := [false, false]; var _tb := 0.0 # "" en la espalda, "mano", "aire"; T es relativa al jugador
func _init(main) -> void:
	g = main
	for l in [lab, tit, bot]: l.font = g.mundo.fuente; l.font_size = 40; l.pixel_size = .00065; l.outline_size = 14; l.outline_modulate = Color("#2a1f14"); l.modulate = Color("#ffe2a0"); l.no_depth_test = true; l.render_priority = 40; l.outline_render_priority = 39; l.visible = false; g.add_child(l)
	bot.text = "[ DESCARGAR EN EL SÚPER ]"; bot.modulate = Color("#a6f02c")
	for i in 15: BAH.append(["bolsa", i, Vector3(-.2 + (i % 5) * .1, -.19 - (i / 5) * .1, .015)])
func r(): return g.robot
func cap() -> int: return 10 + mini(5, 2 * g.sim.pa.nivel("mochila") + g.sim.pa.nivel("camion"))
func _local(p: Vector3) -> Vector3: # x a la derecha, y arriba, z hacia adelante, desde los ojos
	var c: Vector3 = g.acc.mn.cuerpo; var v: Vector3 = p - g.cabeza; return Vector3(v.dot(c.cross(Vector3.UP)), v.y, v.dot(c))
func atras(p) -> bool: var l := _local(p.pos); return l.z < -.04 and l.y > -.55 and l.y < .32 and absf(l.x) < .42 and l.z > -.6 and (p.pos - g.cabeza).dot(g.mira) < .03
func mundoT() -> Transform3D: return g.rig.global_transform * T
func abierta() -> bool: return estado != "" and _local(mundoT().origin).z > .1
func bahia(b: Array) -> Variant: return r().get(b[0]) if b[1] < 0 else (r().get(b[0])[b[1]] if b[1] < r().get(b[0]).size() else null)
func _pon(b: Array, v: Variant) -> void:
	if b[1] < 0: r().set(b[0], v); return
	while b[0] == "bolsa" and r().bolsa.size() <= b[1]: r().bolsa.append(null)
	r().get(b[0])[b[1]] = v
static func como(b: Array, v: Variant) -> Variant: # lo que hay en una bahía, como cosa de la mano
	return null if v == null else ({"mod": v} if b[0] == "mods" else (v if b[0] == "bolsa" else {"pila": v}))
func _entra(b: Array, d: Dictionary) -> bool: return d.has("mod") if b[0] == "mods" else (b[1] < cap() and guardable(d) if b[0] == "bolsa" else d.has("pila"))
static func guardable(d: Dictionary) -> bool: return not (d.has("box") or d.has("obj") or d.has("lam") or d.has("mat") or d.has("rod") or d.has("cam") or d.has("cua") or d.has("cargador") or d.has("vaina"))
func _cerca(p: Vector3, d = null, radio := .065) -> int: # la bahía más próxima; con algo en la mano, solo donde entra
	var k := -1; var m := radio; var M := mundoT()
	for i in BAH.size():
		if d != null and not _entra(BAH[i], d): continue
		var e: float = (M * BAH[i][2]).distance_to(p)
		if e < m: m = e; k = i
	return k
func encima(p) -> bool: var l: Vector3 = mundoT().affine_inverse() * p.pos; return estado != "" and absf(l.x) < .34 and l.y > -.48 and l.y < .38 and absf(l.z) < .13
func alternar() -> void:
	if estado == "": _frente(); g.snd.suena("take")
	else: guardar()
func _frente() -> void: estado = "aire"; T = g.rig.global_transform.affine_inverse() * _mirando(g.cabeza + g.mira * .46 + Vector3(0, -.34, 0)); g.cerrar_tableta(); _una()
func _mirando(p: Vector3) -> Transform3D: var z: Vector3 = (g.cabeza - p).normalized(); var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x, z.cross(x), z), p)
func guardar() -> void:
	if estado != "": estado = ""; g.snd.suena("put"); r().guardar()
func _una() -> void: g.acc.mn.una_vez("moch", "La pila puesta es la del aro de luz.\nAbajo va lo que juntás explorando")

func mete(d: Dictionary) -> bool: # directo a su lugar: balas a la panza, pilas a las bahías, lo demás al fondo
	if not guardable(d): return false
	if d.has("mun"): r().mun[d.mun] += d.n; g.toast("+%d balas" % d.n)
	elif d.has("vd"): g.sim.pa.X.vendas += 1
	elif d.has("pila") and r().guarda(d.pila): pass
	else:
		var k := -1
		for i in cap():
			var v = r().bolsa[i] if i < r().bolsa.size() else null
			if v == null: k = i if k < 0 else k
			elif d.has("chat") and v.has("chat") and v.chat < 40: v.chat += d.chat; r().guardar(); return true
			elif d.has("p") and v.get("p", "") == d.p and v.n < 6: v.n += d.n; r().guardar(); return true
		if k < 0: g.snd.suena("error"); g.toast("La mochila está llena:\ndescargala en el súper"); return false
		_pon(["bolsa", k], d)
	r().guardar(); return true
func baja(p) -> bool:
	if estado == "":
		if not atras(p): return false
		estado = "mano"; quien = p.i; g.cerrar_tableta(); g.snd.suena("take"); p.vibra(.8, 60); return true
	if not encima(p): return false
	var i := _cerca(p.pos)
	if i >= 0 and bahia(BAH[i]) != null and abierta():
		var d: Dictionary = como(BAH[i], bahia(BAH[i])); _pon(BAH[i], null); p.hold = d; p.set_meta("bah", i); g.snd.suena("take"); p.vibra(.5, 30); return true
	estado = "mano"; quien = p.i; return true
func sube(p) -> bool: # suelta la mochila entera
	if estado != "mano" or quien != p.i: return false
	if atras(p) or _local(p.pos).z < .06: guardar()
	else: estado = "aire"; _una()
	return true
func deja(p) -> bool: # suelta algo en una bahía, en un compañero o atrás del hombro
	var d: Dictionary = p.hold; var i: int = p.get_meta("bah", -1); p.set_meta("bah", -1)
	if abierta():
		var k := _cerca(p.pos, d, .1)
		if k >= 0:
			var b: Array = BAH[k]; var v = como(b, bahia(b)); _pon(b, d.mod if b[0] == "mods" else (d if b[0] == "bolsa" else d.pila)); p.hold = null; g.snd.suena("recarga" if b[0] == "puesta" else "put"); p.vibra(.9 if b[0] == "puesta" else .4, 40)
			if v != null: # se cambian de lugar
				if i >= 0 and i != k and _entra(BAH[i], v) and bahia(BAH[i]) == null: _pon(BAH[i], v.mod if BAH[i][0] == "mods" else (v if BAH[i][0] == "bolsa" else v.pila))
				elif not mete(v): g.fis.crea(v, Transform3D(Basis.IDENTITY, p.pos))
			if b[0] == "puesta" and k != i: g.toast("%s puesta: %d %%" % [Robot.PILAS[r().puesta.t][0], roundi(r().puesta.c * 100)])
			r().guardar(); return true
	if d.has("pila") and g.red.hay():
		var o: int = g.red.quien(p.pos)
		if o >= 0: g.red.da_pila(o, d.pila); p.hold = null; g.snd.suena("put"); p.vibra(1, 60); g.toast("Le diste una pila a " + g.red.otros[o].nombre); r().guardar(); return true
	if estado == "" and atras(p) and guardable(d):
		if d.has("p") and d.p == "pilas" and not g.lejos:
			if r().guarda(Robot.nueva("comun")): d.n -= 1; g.snd.suena("put"); g.toast("Pila guardada"); r().guardar(); if d.n < 1: p.hold = null; return true
		var n: String = g.fis.nombre(d).split("\n")[0]
		if mete(d): p.hold = null; g.snd.suena("cierre"); p.vibra(.7, 60); g.toast("A la mochila: " + n); return true
	return false
func descarga() -> void: # en el súper, cada cosa va a donde sirve
	var X: Dictionary = g.sim.pa.X; var n := 0; var que := {}
	for i in r().bolsa.size():
		var d = r().bolsa[i]
		if d == null: continue
		if d.has("chat"): X.chat += d.chat
		elif d.has("semi"): X.semi[d.semi] += d.n
		elif d.has("ant"): X.mios.append(d.ant)
		elif d.has("nafta"): X.nafta += 1
		elif d.has("yodo"): X.yodo += 1
		elif d.has("mis"):
			if d.mis != "sotano": X.obj[d.mis] = X.obj.get(d.mis, 0) + 1
		elif d.has("p"): que[d.p] = que.get(d.p, 0) + d.n
		elif d.has("mod"):
			if not r().suma_mod(d.mod): X.chat += 4
		else: continue # armas y botellas se quedan con uno
		r().bolsa[i] = null; n += 1
	for id in que: g.sim.dropBox(id, que[id])
	if n: g.snd.suena("goal"); g.toast("Descargaste %d cosas en el súper" % n); g.sim.emit("boxes"); g.sim.stat("botines", n); g.sim.gain(n * 4); g.sim.checkGoals(); r().guardar()
	else: g.toast("No hay nada para descargar")
func cuadro(dt: float) -> void:
	_tb -= dt
	for p in g.P:
		var l := _local(p.pos); var z: bool = p.on and p.vivo and estado == "" and atras(p) and (p.hold == null or guardable(p.hold))
		if z != _zona[p.i]:
			_zona[p.i] = z
			if z: p.vibra(.35, 25)
		if p.es_mano: # detrás de la cabeza el visor no ve la mano: si se perdió yendo al hombro y vuelve adelante, trajo la mochila
			if p.on and p.vivo:
				if g.t - _hombro[p.i] < 3.0 and _hombro[p.i] < g.t - .35 and l.z > .12 and estado == "" and p.hold == null and _hombro[p.i] > 0: _frente(); g.snd.suena("take")
				_hombro[p.i] = -9.0; if l.z < .16 and l.y > -.3 and l.y < .3 and l.length() < .42: _zona[p.i] = true
			elif _zona[p.i] and _hombro[p.i] < 0: _hombro[p.i] = g.t; _zona[p.i] = false
	if estado == "mano":
		var p = g.P[quien]
		if not p.on: estado = "aire" if _local(mundoT().origin).z > .1 else ""
		else: T = g.rig.global_transform.affine_inverse() * _mirando(p.pos - Vector3(0, .24 if _local(p.pos).z > .1 else .1, 0))
	for i in 2: _toca[i] = _cerca(g.P[i].pos, g.P[i].hold) if abierta() and g.P[i].on else -1
	_letras()
func _letras() -> void:
	var v := abierta(); tit.visible = v; lab.visible = false; bot.visible = v and not g.lejos and g.acc.sitio == null and r().bolsa.any(func(d): return d != null and not d.has("arma") and not d.has("bot"))
	if not v: return
	var M := mundoT(); var R = r(); tit.global_transform = M * Transform3D(Basis.IDENTITY, Vector3(0, .345, 0)); tit.text = "SIN PILA: %d s" % ceili(R.resto) if R.nivel() <= 0 else "Pila puesta: %d min · balas %d / %d / %d / %d" % [ceili(R.puesta.c * R.dura(R.puesta) / 60), R.mun.pistola, R.mun.recortada, R.mun.fusil, R.mun.rayos]; tit.modulate = Color("#ff7a5a") if R.nivel() < .15 else Color("#ffe2a0")
	if bot.visible:
		var q := Vector3(0, -.19 - ceili(cap() / 5.0) * .1 + .03, .03); bot.global_transform = M * Transform3D(Basis.IDENTITY, q)
		if _tb <= 0 and g.P.any(func(p): return p.on and p.hold == null and (M * q).distance_to(p.tip) < .07): _tb = 1.5; descarga()
	for i in 2:
		if _toca[i] < 0: continue
		var b: Array = BAH[_toca[i]]; var d = como(b, bahia(b)); var x: String = {"puesta": "Pila en uso", "carga": "Cargador", "pilas": "Repuesto", "mods": "Mejora", "bolsa": "Lugar libre"}[b[0]]
		if d != null: x = g.fis.nombre(d) if b[0] != "puesta" else x + "\n" + g.fis.nombre(d)
		lab.text = x; lab.visible = true; lab.global_transform = M * Transform3D(Basis.IDENTITY, b[2] + Vector3(0, .065, .07))
func dibuja(C) -> void:
	if estado == "": return
	var M := mundoT(); var c: Array = C.tinta(r().look)
	if not abierta(): C.pon("mochila", M * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), c); return
	C.pon("abierta", M, c); g.mundo.cosa("c_bolsa", M * Transform3D(Basis.from_scale(Vector3(1, ceili(cap() / 5.0) / 3.0, 1)), Vector3(0, -.14, 0)))
	for i in BAH.size():
		var b: Array = BAH[i]
		if b[0] == "bolsa" and b[1] >= cap(): continue
		var d = como(b, bahia(b)); var e := 1.14 if _toca.has(i) else 1.0; var X := M * Transform3D(Basis.from_scale(Vector3.ONE * e), b[2] + Vector3(0, .004, .014 if _toca.has(i) else 0.0))
		if d == null: continue
		if b[0] == "bolsa": var m: Array = g.fis.medida(d); var k: float = .085 / maxf(.05, maxf(m[1].x, maxf(m[1].y, m[1].z))); X = X * Transform3D(Basis.from_euler(Vector3(.3, .7 if not d.has("arma") else PI / 2, 0)) * Basis.from_scale(Vector3.ONE * minf(1, k)), Vector3.ZERO); X.origin -= X.basis * m[0]
		g.fis.dibuja(d, X, g.mundo.dyn)
