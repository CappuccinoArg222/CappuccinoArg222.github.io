extends RefCounted
## La mochila: se agarra por encima del hombro, se trae al frente y se abre. Adentro están la pila puesta, el cargador, seis repuestos y tres mejoras.
const Robot := preload("res://src/robot.gd")
const BAH := [["puesta", -1, Vector3(-.17, .056, .008)], ["carga", -1, Vector3(-.17, -.056, .008)], ["pilas", 0, Vector3(-.005, .056, .008)], ["pilas", 1, Vector3(.087, .056, .008)], ["pilas", 2, Vector3(.179, .056, .008)], ["pilas", 3, Vector3(-.005, -.056, .008)], ["pilas", 4, Vector3(.087, -.056, .008)], ["pilas", 5, Vector3(.179, -.056, .008)], ["mods", 0, Vector3(-.16, .235, -.022)], ["mods", 1, Vector3(0, .235, -.022)], ["mods", 2, Vector3(.16, .235, -.022)]]
var g; var estado := ""; var T := Transform3D.IDENTITY; var quien := 0; var lab := Label3D.new(); var tit := Label3D.new(); var _toca := [-1, -1]; var _hombro := [-9.0, -9.0]; var _zona := [false, false]; var _rec := 0.0 # "" en la espalda, "mano", "aire"; T es relativa al jugador
func _init(main) -> void:
	g = main
	for l in [lab, tit]: l.font = g.mundo.fuente; l.font_size = 40; l.pixel_size = .00065; l.outline_size = 14; l.outline_modulate = Color("#2a1f14"); l.modulate = Color("#ffe2a0"); l.no_depth_test = true; l.render_priority = 40; l.outline_render_priority = 39; l.visible = false; g.add_child(l)
func r(): return g.robot
func _local(p: Vector3) -> Vector3: # x a la derecha, y arriba, z hacia adelante, desde los ojos
	var c: Vector3 = g.acc.mn.cuerpo; var v: Vector3 = p - g.cabeza; return Vector3(v.dot(c.cross(Vector3.UP)), v.y, v.dot(c))
func atras(p) -> bool: var l := _local(p.pos); return l.z < -.04 and l.y > -.55 and l.y < .32 and absf(l.x) < .42 and l.z > -.6 and (p.pos - g.cabeza).dot(g.mira) < .03
func mundoT() -> Transform3D: return g.rig.global_transform * T
func abierta() -> bool: return estado != "" and _local(mundoT().origin).z > .1
func bahia(b: Array) -> Variant: return r().get(b[0]) if b[1] < 0 else r().get(b[0])[b[1]]
func _mete(b: Array, v: Variant) -> void:
	if b[1] < 0: r().set(b[0], v)
	else: r().get(b[0])[b[1]] = v
func _cerca(p: Vector3, mods: Variant = null, radio := .075) -> int: # la bahía más próxima; mods: solo de mejoras o solo de pilas
	var k := -1; var d := radio; var M := mundoT()
	for i in BAH.size():
		if mods != null and (BAH[i][0] == "mods") != mods: continue
		var e: float = (M * BAH[i][2]).distance_to(p)
		if e < d: d = e; k = i
	return k
func encima(p) -> bool: var l: Vector3 = mundoT().affine_inverse() * p.pos; return estado != "" and absf(l.x) < .34 and l.y > -.2 and l.y < .38 and absf(l.z) < .13
func alternar() -> void:
	if estado == "": _frente(); g.snd.suena("take")
	else: guardar()
func _frente() -> void: estado = "aire"; T = g.rig.global_transform.affine_inverse() * _mirando(g.cabeza + g.mira * .46 + Vector3(0, -.42, 0)); g.cerrar_tableta(); _una()
func _mirando(p: Vector3) -> Transform3D: var z: Vector3 = (g.cabeza - p).normalized(); var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x, z.cross(x), z), p)
func guardar() -> void:
	if estado != "": estado = ""; g.snd.suena("put"); r().guardar()
func _una() -> void: g.acc.mn.una_vez("moch", "Agarrá una pila y ponela en el aro de luz.\nLlevá la mochila atrás para guardarla")

func baja(p) -> bool:
	var H = p.hold
	if H != null and H.has("p") and H.p == "pilas" and (atras(p) or (abierta() and encima(p))): _de_gondola(p); return true
	if H != null: return estado != "" and encima(p) and not H.has("moch") and not H.has("box")
	if estado == "":
		if not atras(p): return false
		estado = "mano"; quien = p.i; g.cerrar_tableta(); g.snd.suena("take"); p.vibra(.8, 60); return true
	if not encima(p): return false
	var i := _cerca(p.pos)
	if i >= 0 and bahia(BAH[i]) != null and abierta():
		p.hold = {"moch": [i, bahia(BAH[i])]}; _mete(BAH[i], null); g.snd.suena("take"); p.vibra(.5, 30); return true
	estado = "mano"; quien = p.i; return true
func sube(p) -> bool:
	if p.hold and p.hold.has("moch"): _deja(p); return true
	if estado == "mano" and quien == p.i:
		if atras(p) or _local(p.pos).z < .06: guardar()
		else: estado = "aire"; _una()
		return true
	return false
func _deja(p) -> void: # suelta lo que sacó: en una bahía, en un compañero, o vuelve a su lugar
	var i: int = p.hold.moch[0]; var q: Variant = p.hold.moch[1]; p.hold = null; var es_mod: bool = q is String
	var o: int = g.red.quien(p.pos) if not es_mod and g.red.hay() else -1
	if o >= 0: g.red.da_pila(o, q); g.snd.suena("put"); p.vibra(1, 60); g.toast("Le diste una pila a " + g.red.otros[o].nombre); r().guardar(); return
	var k := _cerca(p.pos, es_mod, .1) if estado != "" else -1
	if k < 0: k = i
	var v: Variant = bahia(BAH[k])
	if v != null and k != i: _mete(BAH[i], v) # se cambian de lugar
	_mete(BAH[k], q); g.snd.suena("recarga" if BAH[k][0] == "puesta" else "put"); p.vibra(.9 if BAH[k][0] == "puesta" else .4, 40); r().guardar()
	if BAH[k][0] == "puesta" and k != i: g.toast("%s puesta: %d %%" % [Robot.PILAS[q.t][0], roundi(q.c * 100)])
func _de_gondola(p) -> void: # las celdas que vende el súper también sirven
	if not r().guarda(Robot.nueva("comun")): g.snd.suena("error"); g.toast("No te entran más pilas"); return
	p.hold.n -= 1; g.snd.suena("put"); p.vibra(.6, 40); g.toast("Pila guardada"); r().guardar()
	if p.hold.n < 1: p.hold = null
func cuadro(dt: float) -> void:
	_rec += dt
	for p in g.P:
		var l := _local(p.pos); var z: bool = p.on and p.vivo and estado == "" and p.hold == null and atras(p)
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
	for i in 2: _toca[i] = _cerca(g.P[i].pos, null if g.P[i].hold == null else (g.P[i].hold.moch[1] is String if g.P[i].hold.has("moch") else null)) if abierta() and g.P[i].on else -1
	_letras()
func _letras() -> void:
	var v := abierta(); tit.visible = v; lab.visible = false
	if not v: return
	var M := mundoT(); var R = r(); tit.global_transform = M * Transform3D(Basis.IDENTITY, Vector3(0, .345, 0)); tit.text = "SIN PILA: %d s" % ceili(R.resto) if R.nivel() <= 0 else "Pila puesta: %d min" % ceili(R.puesta.c * R.dura(R.puesta) / 60); tit.modulate = Color("#ff7a5a") if R.nivel() < .15 else Color("#ffe2a0")
	for i in 2:
		if _toca[i] < 0: continue
		var b: Array = BAH[_toca[i]]; var q: Variant = bahia(b); var x: String = {"puesta": "Pila en uso", "carga": "Cargador", "pilas": "Repuesto", "mods": "Mejora"}[b[0]]
		if q is Dictionary: x += "\n%s · %d %%" % [Robot.PILAS[q.t][0], roundi(q.c * 100)]
		elif q is String: x = "%s\n%s" % [Robot.MODS[q][0], Robot.MODS[q][1]]
		lab.text = x; lab.visible = true; lab.global_transform = M * Transform3D(Basis.IDENTITY, b[2] + Vector3(0, .075, .06))
func dibuja(C) -> void:
	if estado != "":
		var M := mundoT(); var c: Array = C.tinta(r().look)
		if not abierta(): C.pon("mochila", M * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), c)
		else:
			C.pon("abierta", M, c)
			for i in BAH.size():
				var b: Array = BAH[i]; var q: Variant = bahia(b); var e := 1.14 if _toca.has(i) else 1.0; var X := M * Transform3D(Basis.from_scale(Vector3.ONE * e), b[2] + Vector3(0, .004, .014 if _toca.has(i) else 0.0))
				if q is Dictionary: C.pila(q, X)
				elif q is String: C.suelta("modulo", X, Color(Robot.COLORES[Robot.MODS.keys().find(q) * 2]), 6.9)
	for p in g.P:
		if p.hold and p.hold.has("moch"):
			var X := Transform3D(p.giro(), p.pos)
			if p.hold.moch[1] is Dictionary: C.pila(p.hold.moch[1], X)
			else: C.suelta("modulo", X, Color(Robot.COLORES[Robot.MODS.keys().find(p.hold.moch[1]) * 2]), 6.9)
