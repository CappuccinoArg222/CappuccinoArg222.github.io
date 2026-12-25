extends RefCounted
## Lugares fuera del local: expediciones armadas al azar por módulos de 3 × 3 m, y el refugio de arriba. Sin gráficos: mundo.gd dibuja "piezas".
const E := preload("res://src/extra.gd"); const Datos := preload("res://src/datos.gd")
const Robot := preload("res://src/robot.gd"); const M := 3.0; const C := .5; const VEC := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const TINTE := {"farmacia": [Color(.86, .95, .90), Color(.75, .8, .74), Color(.55, 1.0, .75)], "subte": [Color(.92, .84, .62), Color(.72, .68, .6), Color(1.0, .72, .35)], "deposito": [Color(.62, .68, .5), Color(.7, .7, .64), Color(1.0, .3, .2)], "fabrica": [Color(.72, .74, .72), Color(.62, .6, .56), Color(1.0, .55, .2)], "puerto": [Color(.55, .66, .74), Color(.6, .6, .6), Color(.4, .7, 1.0)], "cenit": [Color(.95, .92, .88), Color(.95, .93, .9), Color(1.0, .3, .45)], "sotano": [Color(.78, .82, .66), Color(.6, .62, .55), Color(1.0, .8, .4)], "pesadilla": [Color(.6, .5, .75), Color(.5, .45, .6), Color(.7, .3, 1.0)], "feria": [Color(1.0, .62, .5), Color(.95, .8, .55), Color(1.0, .75, .4)], "sucursal": [Color(.86, .92, .84), Color(.9, .88, .8), Color(1.0, .85, .6)], "refugio": [Color(.95, .78, .56), Color(.9, .72, .52), Color(1.0, .72, .42)]}
const MUEB := { # contra la pared: [pieza, profundidad ocupada en celdas además del borde, se puede revisar]
	"farmacia": [["k_estante", 0, 0], ["k_estante", 0, 1], ["k_botiquin", 0, 1], ["k_mostrador", 1, 1], ["k_camilla", 1, 0], ["k_cajas", 0, 1], ["k_escombro", 1, 0]],
	"subte": [["k_banco", 0, 0], ["k_maquina", 0, 1], ["k_valija", 0, 1], ["k_molinete", 1, 0], ["k_escombro", 1, 0], ["k_cajas", 0, 1], ["k_tacho", 0, 1]],
	"deposito": [["k_estante", 0, 1], ["k_casillero", 0, 1], ["k_cajon", 0, 1], ["k_bolsas", 1, 0], ["k_barril", 0, 0], ["k_escritorio", 1, 1], ["k_cajas", 0, 1]],
	"fabrica": [["k_cinta", 1, 1], ["k_tanque", 1, 0], ["k_estante", 0, 1], ["k_cajon", 0, 1], ["k_barril", 0, 0], ["k_cajas", 0, 1], ["k_casillero", 0, 1]],
	"puerto": [["k_conten", 1, 1], ["k_conten", 1, 0], ["k_cajon", 0, 1], ["k_bolsas", 1, 0], ["k_barril", 0, 0], ["k_cajas", 0, 1], ["k_valija", 0, 1]],
	"cenit": [["mueble.gondola", 0, 1], ["mueble.gondola", 0, 1], ["mueble.heladera", 0, 1], ["mueble.freezer", 1, 1], ["k_mostrador", 1, 1], ["k_cajas", 0, 1], ["mueble.cartel", 0, 0]],
	"sotano": [["k_litera", 1, 0], ["k_estante", 0, 1], ["k_casillero", 0, 1], ["k_cajon", 0, 1], ["k_escritorio", 1, 1], ["k_botiquin", 0, 1], ["k_tanque", 1, 0]]}
const REPISAS := 12
var s; var k: String; var G := AStarGrid2D.new(); var mods := {}; var piezas := {}; var cofres := []; var foes := []; var mochila := []; var luces := []; var salida := Vector3.ZERO; var yo := Vector2.ZERO; var ruido := 0.0; var tiene := false; var t := 0.0; var ganado := {"chat": 0, "vendas": 0, "nafta": 0}; var caido := false; var golpes := 0; var paz := false; var agach := false; var aliados := []; var vecinos := []; var jefe = null; var bot := 3; var vistas := {}

func _init(sim, lugar: String) -> void:
	s = sim; k = lugar
	paz = k in ["refugio", "feria", "sucursal"]
	if k == "ruta": return
	if k == "refugio": _refugio()
	elif k in ["feria", "sucursal"]: _salon()
	elif k == "pesadilla": _pesadilla()
	else: _expedicion()
func azar() -> float: return s.rnd()
func uno(a: Array) -> Variant: return a[mini(a.size() - 1, int(azar() * a.size()))]
func cap() -> int: return 12 + 4 * s.pa.nivel("mochila")
func pon(n: String, x: float, y: float, z: float, r := 0.0, c := Color.WHITE, e := Vector3.ONE) -> void:
	if not piezas.has(n): piezas[n] = []
	piezas[n].append([Transform3D(Basis(Vector3.UP, r) * Basis.from_scale(e), Vector3(x, y, z)), c])
static func cel(x: float, z: float) -> Vector2i: return Vector2i(floori(x / C), floori(z / C))
static func pto(c: Vector2i) -> Vector2: return Vector2((c.x + .5) * C, (c.y + .5) * C)
func libre(x: float, z: float) -> bool: var c := cel(x, z); return G.is_in_boundsv(c) and not G.is_point_solid(c)
func camino(a: Vector2, b: Vector2) -> Array:
	var i := cel(a.x, a.y); var j := cel(b.x, b.y)
	return G.get_id_path(i, j, true) if G.is_in_boundsv(i) and G.is_in_boundsv(j) else []
func ve(a: Vector2, b: Vector2) -> bool: # nada tapa la vista
	var n := ceili(a.distance_to(b) / .25)
	for i in range(1, n):
		var p := a.lerp(b, i / float(n))
		if not libre(p.x, p.y): return false
	return true

# ---------- armado ----------
func _grilla() -> void:
	var a := Vector2i(999, 999); var b := -a
	for m in mods: a = a.min(m); b = b.max(m)
	G.region = Rect2i(a.x * 6 - 4, a.y * 6 - 4, (b.x - a.x + 1) * 6 + 8, (b.y - a.y + 1) * 6 + 8); G.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; G.update(); G.fill_solid_region(G.region, true)
func _cierra(m: Vector2i, d: Vector2i, puerta: bool) -> void: # borde con pared: esa fila de celdas no se pisa, salvo la puerta
	for i in 6:
		if puerta and i in [2, 3]: continue
		G.set_point_solid(m * 6 + (Vector2i(5 if d.x > 0 else 0, i) if d.x else Vector2i(i, 5 if d.y > 0 else 0)), true)
func _expedicion() -> void:
	var L: Dictionary = E.lugar(k); var N: int = L.n + 3 + mini(5, s.S.lvl / 8) if k != "sotano" else 5 + 3 * mini(3, s.pa.X.sot); var orden := [Vector2i.ZERO]; var pasos := {}; mods = {Vector2i.ZERO: 0}
	while mods.size() < N:
		var m: Vector2i = orden[-1] if azar() < .55 else uno(orden); var d: Vector2i = uno(VEC); var q := m + d
		if mods.has(q) or q.y > 0 or (k == "subte" and absi(q.x) > 1) or absi(q.x) > 4:
			if azar() < .3: orden.append(uno(mods.keys())); continue
		else: mods[q] = mods[m] + 1; orden.append(q); pasos[[m, q]] = 1 if azar() < .55 else 2
	_grilla(); var T: Array = TINTE[k]
	for m in mods: G.fill_solid_region(Rect2i(m * 6, Vector2i(6, 6)), false)
	var pared := {}
	for m in mods:
		var c := Vector3((m.x + .5) * M, 0, (m.y + .5) * M); pon("k_piso", c.x, 0, c.z, int(azar() * 4) * PI / 2, T[1]); pon("k_techo", c.x, 2.9, c.z, int(azar() * 4) * PI / 2, T[1]); pared[m] = []
		for d in VEC:
			var q: Vector2i = m + d; var p: int = pasos.get([m, q], pasos.get([q, m], 0))
			if mods.has(q) and p == 0 and azar() < .22: p = 2; pasos[[m, q]] = 2; pasos[[q, m]] = 2
			var a := atan2(-d.x, -d.y); var w := c + Vector3(d.x, 0, d.y) * M / 2
			if p == 1: continue
			_cierra(m, d, p == 2); pon("k_marco" if p == 2 else ("k_pared" if azar() < .7 else "k_pared2"), w.x, 0, w.z, a, T[0])
			if p == 0: pared[m].append(d)
	for v in _esquinas(): pon("k_pilar", v.x * M, 0, v.y * M, 0, T[0])
	var lejos: Vector2i = mods.keys().reduce(func(a, b): return b if mods[b] > mods[a] else a); var d0: Vector2i = pared[Vector2i.ZERO][0] if pared[Vector2i.ZERO].size() else Vector2i(0, 1); var c0 := Vector2(1.5, 1.5); salida = Vector3(c0.x + d0.x * 1.36, 0, c0.y + d0.y * 1.36); pon("k_salida", salida.x, 0, salida.z, atan2(-d0.x, -d0.y)); pared[Vector2i.ZERO].erase(d0); luces.append([Vector3(1.5 + d0.x, 2.3, 1.5 + d0.y), Color(.4, 1, .55), 1.1])
	for m in mods:
		var c := Vector2((m.x + .5) * M, (m.y + .5) * M)
		if mods[m] and azar() < .33: var rojo := azar() < .5; luces.append([Vector3(c.x, 2.6, c.y), T[2] if not rojo else Color(1, .25, .12), .8]); pon("k_lampara", c.x, 2.9, c.y, azar() * TAU, (T[2] if not rojo else Color(1, .25, .12)))
		elif azar() < .3: pon("k_cano", c.x, 2.62, c.y, int(azar() * 2) * PI / 2)
		for d in pared[m]:
			if azar() > .82: continue
			var e: Array = uno(MUEB[k]); var o := c + Vector2(d) * (M / 2 - .1); var ant := []; var pz := c + Vector2(d) * (M / 2 - .75)
			if e[1]: # las cosas hondas ocupan una fila más, si no cortan el paso
				for i in [1, 2, 3, 4]:
					var g: Vector2i = m * 6 + (Vector2i(4 if d.x > 0 else 1, i) if d.x else Vector2i(i, 4 if d.y > 0 else 1))
					if not G.is_point_solid(g): G.set_point_solid(g, true); ant.append(g)
				if not _entero():
					for g in ant: G.set_point_solid(g, false)
				if not _entero() or ant.is_empty() or not G.is_point_solid(ant[0]): continue
				pz = c + Vector2(d) * (M / 2 - 1.25)
			var a := atan2(-d.x, -d.y)
			if e[0].begins_with("mueble."): o -= Vector2(d) * .3
			pon(e[0], o.x, 0, o.y, a)
			if e[2] and mods[m] + int(m != Vector2i.ZERO): cofres.append({"id": s.nid(), "n": e[0], "x": o.x - d.x * .25, "z": o.y - d.y * .25, "px": pz.x, "pz": pz.y, "a": a, "h": 1.0 if e[0] in ["k_cajas", "k_valija", "k_cajon", "k_tacho", "k_mostrador", "k_escritorio"] else 1.7, "ab": 0.0, "bot": _botin()})
			elif azar() < .3: pon("k_telar", o.x, 2.5, o.y, a)
		if azar() < .35: pon("k_basura", c.x + azar() - .5, .004, c.y + azar() - .5, azar() * TAU)
	var oc := Vector2((lejos.x + .5) * M, (lejos.y + .5) * M); pon("k_mesa", oc.x, 0, oc.y); cofres.append({"id": s.nid(), "n": "obj", "x": oc.x, "z": oc.y, "px": oc.x, "pz": oc.y + .7, "a": 0.0, "h": 1.3, "ab": 0.0, "bot": {"@": k}}); luces.append([Vector3(oc.x, 2.3, oc.y), Color(1, .85, .5), 1.0])
	var g0 := cel(oc.x, oc.y)
	for i in 2:
		for j in 2: G.set_point_solid(g0 + Vector2i(i - 1, j - 1), true)
	if not _entero():
		for i in 2:
			for j in 2: G.set_point_solid(g0 + Vector2i(i - 1, j - 1), false)
	var ms: Array = mods.keys().filter(func(m): return mods[m] > 1)
	if k == "cenit": jefe = _enemigo("boss", oc.x + 1.0, oc.y + 1.0)
	for i in (3 + s.S.lvl / 9 + L.n / 3 if k != "sotano" else 2 + s.pa.X.sot * 2):
		if ms.size(): var m: Vector2i = uno(ms); _enemigo(uno(L.ene), (m.x + .5) * M + azar() * 1.4 - .7, (m.y + .5) * M + azar() * 1.4 - .7)
func _paredes(T: Array, piso: String) -> void: # un salón abierto: paredes solo en el borde
	_grilla()
	for m in mods:
		G.fill_solid_region(Rect2i(m * 6, Vector2i(6, 6)), false); var c := Vector3((m.x + .5) * M, 0, (m.y + .5) * M); pon(piso, c.x, 0, c.z, 0, T[1]); pon("k_techo", c.x, 2.9, c.z, 0, T[1])
		for d in VEC:
			if not mods.has(m + d): _cierra(m, d, false); var w := c + Vector3(d.x, 0, d.y) * M / 2; pon("k_pared2", w.x, 0, w.z, atan2(-d.x, -d.y), T[0])
func _vecino(x: float, z: float) -> void: vecinos.append({"id": s.nid(), "kind": "amigo", "seed": int(azar() * 900000), "x": x, "z": z, "ang": azar() * TAU, "st": "", "t": azar() * 4, "cam": [], "mov": false, "say": ""})
func _salon() -> void: # la feria y la sucursal
	var fe := k == "feria"
	for x in (4 if fe else 3):
		for z in 2: mods[Vector2i(x, -z)] = x + z
	_paredes(TINTE[k], "k_tablas" if fe else "k_piso"); var W := 12.0 if fe else 9.0; salida = Vector3(W - .14, 0, 1.5); pon("k_salida", salida.x, 0, salida.z, -PI / 2)
	if fe:
		for q in [["f_tiro", 2.2, -2.8, 0.0], ["f_latas", 6.2, -2.8, 0.0], ["f_maquina", 9.6, -2.5, 0.0], ["f_premios", 3.6, 2.8, PI], ["b_cantero", 10.6, 2.5, PI]]: pon(q[0], q[1], 0, q[2], q[3])
		for i in 3: pon("b_guirnalda", 1.6 + i * 4.0, 2.75, -.2, 0)
		for r in [Rect2i(1, -6, 8, 3), Rect2i(10, -6, 6, 3), Rect2i(18, -6, 3, 3), Rect2i(4, 4, 7, 2), Rect2i(19, 4, 4, 2)]: G.fill_solid_region(r.intersection(G.region), true)
		luces = [[Vector3(2.2, 2.3, -1.6), Color(1, .55, .3), 2.0], [Vector3(6.2, 2.3, -1.6), Color(1, .8, .4), 2.0], [Vector3(9.6, 1.8, -1.6), Color(.4, .8, 1), 1.8], [Vector3(4.5, 2.4, 1.5), Color(1, .5, .7), 1.6]]
	else:
		for q in [["mueble.gondola", 2.0, -2.68, 0], ["mueble.gondola", 4.5, -2.68, 0], ["mueble.heladera", 7.0, -2.65, 0], ["mueble.doble", 3.0, 0, 1], ["mueble.doble", 5.2, 0, 1], ["mueble.caja", 7.2, 1.2, 1], ["mueble.verduleria", 1.6, 2.3, 2]]: pon(q[0], q[1], 0, q[2], q[3] * PI / 2)
		for r in [Rect2i(1, -6, 15, 2), Rect2i(5, -2, 2, 4), Rect2i(9, -2, 3, 4), Rect2i(13, 0, 3, 4), Rect2i(1, 4, 5, 2)]: G.fill_solid_region(r.intersection(G.region), true)
		luces = [[Vector3(2, 2.5, -1), Color(1, .85, .6), 1.8], [Vector3(5, 2.5, 1.5), Color(1, .85, .6), 1.8], [Vector3(7.5, 2.5, -1), Color(.7, .9, 1), 1.8], [Vector3(7.5, 2.5, 1.5), Color(1, .8, .5), 1.4]]
	for i in 3: _vecino(1.7 + i * 3.0, .9)
func _pesadilla() -> void: # un pasillo que no termina, un teléfono y sombras que miran
	for z in 8: mods[Vector2i(0, -z)] = z
	_paredes(TINTE.pesadilla, "k_piso"); salida = Vector3(1.5, 0, 2.86); pon("k_salida", 1.5, 0, 2.86, PI)
	for z in range(1, 7):
		for e in [-1, 1]:
			pon("mueble.gondola", 1.5 + e * 1.12, 0, -z * M + 1.5, -e * PI / 2, Color(.55, .45, .75), Vector3(1.3, 1.0 + z * .09, 1.0))
			for i in 6: G.set_point_solid(Vector2i(0 if e < 0 else 5, -z * 6 + i), true); G.set_point_solid(Vector2i(1 if e < 0 else 4, -z * 6 + i), true)
		if z % 2:
			var f = _enemigo("palido", 1.4 + (z % 4) * .1, -z * M + .4)
			if f: f.sombra = 1
	pon("k_mesa", 1.5, 0, -20.0); G.fill_solid_region(Rect2i(2, -41, 2, 2), true); cofres.append({"id": s.nid(), "n": "tel", "x": 1.5, "z": -20.0, "px": 1.5, "pz": -19.0, "a": 0.0, "h": 1.3, "ab": 0.0, "bot": {}})
	luces = [[Vector3(1.5, 1.7, -19.6), Color(1, .2, .2), 2.2], [Vector3(1.5, 2.5, -3), Color(.5, .3, 1), .9], [Vector3(1.5, 2.5, -9), Color(.4, .3, 1), .8], [Vector3(1.5, 2.5, -15), Color(.8, .25, .7), .8]]
func _esquinas() -> Array:
	var v := {}
	for m in mods:
		for i in 2:
			for j in 2: v[m + Vector2i(i, j)] = 1
	return v.keys()
func _entero() -> bool: # se puede llegar a todos los módulos
	for m in mods:
		if m != Vector2i.ZERO and _centro(m) != null and G.get_id_path(_centro(Vector2i.ZERO), _centro(m)).is_empty(): return false
	return true
func _centro(m: Vector2i) -> Variant:
	for c in [Vector2i(2, 2), Vector2i(3, 3), Vector2i(2, 3), Vector2i(3, 2), Vector2i(1, 3), Vector2i(4, 2), Vector2i(3, 1), Vector2i(2, 4), Vector2i(1, 1), Vector2i(4, 4)]:
		if not G.is_point_solid(m * 6 + c): return m * 6 + c
	return null
func _botin() -> Dictionary:
	var L: Dictionary = E.lugar(k); var q := azar(); var N: int = s.S.lvl
	if q < .5: # mercadería: de lo que ya se puede vender, lo más caro
		var ps: Array = s.products().filter(func(p): return L.lic.has(p.lic))
		if ps.is_empty(): ps = s.products()
		var p: Dictionary = uno(ps); return {"p": p.id, "n": clampi(roundi((3200 + N * 420) / float(p.cost)), 1, 24)}
	if q < .62: return {"o": uno(E.OBJ.keys())}
	if q < .74: return {"s": uno(E.SEMI.keys()), "n": 2 + int(azar() * 3)}
	if q < .77: return {"mod": uno(Robot.MODS.keys())} if azar() < .4 else {"vendas": 1}
	if q < .92: return {"pila": "comun" if azar() < .62 else ("reforzada" if azar() < .75 else "atomica")}
	if q < .94: return {"yodo": 1}
	if q < .97: return {"nafta": 1}
	return {"chat": 5 + int(azar() * 6) + N / 6}
func _enemigo(kind: String, x: float, z: float) -> Variant:
	var p := pto(cel(x, z)); var boss := kind == "boss"
	if not libre(p.x, p.y):
		if not boss: return null
		for r in range(1, 6):
			for e in [[r, 0], [-r, 0], [0, r], [0, -r], [r, r], [-r, r]]:
				if not libre(p.x, p.y) and libre(x + e[0] * C, z + e[1] * C): p = pto(cel(x + e[0] * C, z + e[1] * C))
	var N: int = s.S.lvl; var hp: float = 1.0 if kind == "bug" else (((14 + N / 2) * 1.6 if boss else 3.0 + N / (14.0 if kind == "palido" else 12.0)) * s.pa.vi.k_hp()); var tira: bool = boss or (kind == "raider" and azar() < .45)
	foes.append({"id": s.nid(), "exp": 1, "seed": int(azar() * 900000), "kind": kind, "x": p.x, "z": p.y, "ang": azar() * TAU, "hp": hp, "max": hp, "st": "vaga", "t": 0.0, "hurt": 0.0, "gone": false, "work": false, "mov": false, "loot": [], "cut": 0, "pz": {}, "caida": 0.0, "hunde": 0.0, "golpe": 0.0, "aim": false, "tira": tira, "to": null, "cam": [], "rec": azar(), "sv": 0.0, "ult": Vector2.ZERO})
	if boss: foes[-1].j = "patrona" if s.pa.X.fin == "" else ["caldera", "martillo", "enjambre"][int(azar() * 3)]; foes[-1].tira = foes[-1].j == "patrona"
	return foes[-1]

# ---------- refugio: cocina-comedor, dormitorio y el estante de los recuerdos ----------
func _refugio() -> void:
	for x in 3:
		for z in 2: mods[Vector2i(x, -z)] = x + z
	_grilla(); var T: Array = TINTE.refugio
	for m in mods:
		G.fill_solid_region(Rect2i(m * 6, Vector2i(6, 6)), false); var c := Vector3((m.x + .5) * M, 0, (m.y + .5) * M); pon("k_tablas", c.x, 0, c.z, 0, T[1]); pon("k_techo", c.x, 2.9, c.z, 0, T[1])
		for d in VEC:
			if not mods.has(m + d): _cierra(m, d, false); var w := c + Vector3(d.x, 0, d.y) * M / 2; pon("k_ventana" if d.y < 0 and m.x != 1 else "k_pared2", w.x, 0, w.z, atan2(-d.x, -d.y), T[0])
	for q in [["r_cama", 7.9, -2.3, -PI / 2], ["r_sofa", 4.5, 2.35, PI], ["r_alfombra", 4.5, .6, 0.0], ["r_mesa", 4.5, .7, 0.0], ["r_cocina", .55, -1.4, PI / 2], ["r_radio", 1.6, 2.6, PI], ["r_repisa", 4.5, -2.8, 0.0], ["r_plantas", 8.5, 1.8, -PI / 2], ["k_salida", 8.86, .4, -PI / 2]]: pon(q[0], q[1], 0, q[2], q[3])
	for r in [Rect2i(13, -6, 5, 5), Rect2i(7, 3, 4, 3), Rect2i(0, -6, 2, 5), Rect2i(6, -6, 6, 1)]: G.fill_solid_region(r.intersection(G.region), true)
	luces = [[Vector3(4.5, 2.2, .5), Color(1, .72, .4), 2.0], [Vector3(7.8, 1.4, -2.2), Color(1, .6, .35), 1.2], [Vector3(1.0, 2.0, -1.4), Color(1, .8, .5), 1.4], [Vector3(4.5, 2.2, -2.2), Color(1, .85, .6), 1.3]]; salida = Vector3(8.86, 0, .4)
static func repisa(i: int) -> Vector3: return Vector3(3.36 + (i % 6) * .456, .93 + (i / 6) * .52, -2.74)

# ---------- por paso ----------
func tick(dt: float) -> void:
	t += dt; ruido = maxf(0, ruido - dt); var X: Dictionary = s.pa.X; s.pa.yo = yo
	for f in foes: _enemigo_paso(f, dt)
	foes = foes.filter(func(f): return not f.gone)
	for a in aliados: _aliado(a, dt)
	for c in vecinos: _pasea(c, dt)
	if X.vida <= 0 and not caido: caido = true
func _enemigo_paso(f: Dictionary, dt: float) -> void:
	f.t -= dt; f.hurt = maxf(0, f.hurt - dt); f.golpe = maxf(0, f.golpe - dt * 2.5); f.mov = false
	if s.cae(f, dt) or f.has("_ag"): return
	var p := Vector2(f.x, f.z); s.pa.yo = yo; var u = s.pa.cerca(f.x, f.z, agach); var quien: int = s.pa.blanco; var ag: bool = s.pa.bl_ag; var ob: Vector2 = u if u != null else yo; var al = null
	for a in aliados:
		if a.hp > 0 and p.distance_to(Vector2(a.x, a.z)) + 1 < p.distance_to(ob): ob = Vector2(a.x, a.z); al = a
	var d := p.distance_to(ob); var bug: bool = f.kind == "bug"; f.rec -= dt
	if f.has("sombra"): # las de la pesadilla solo miran, y se deshacen de cerca
		f.ang = lerp_angle(f.ang, atan2(ob.x - f.x, ob.y - f.z), minf(1, dt * 2))
		if p.distance_to(ob) < 2.3: f.gone = true; s.emit("sombra", f)
		return
	if f.st == "vaga":
		if f.rec <= 0:
			f.rec = .4 + azar() * .3
			var de := Vector2(sin(f.ang), cos(f.ang)).dot((ob - p).normalized()); var alc := (2.0 if de < -.2 else 7.5) * (.5 if ag and al == null else 1.0) # de espaldas o agachado, te ve mucho menos
			if d < (alc if ve(p, ob) else (.9 if ag else 1.8)) or (ruido > 0 and d < 12) or f.hurt > 0: f.st = "caza"; f.sv = 0.0; f.ult = ob; s.emit("ruge", f); return
			if f.get("dis", 0.0) <= 0 and azar() < .12: var q := p + Vector2(azar() - .5, azar() - .5) * 4; f.to = pto(cel(q.x, q.y)) if libre(q.x, q.y) and ve(p, q) else null
		if f.get("dis", 0.0) > 0: # va a ver qué fue ese ruido
			f.dis -= dt
			if f.rec <= .1 or f.cam.is_empty(): f.cam = camino(p, f.ult)
			while f.cam.size() and p.distance_to(pto(f.cam[0])) < .3: f.cam.pop_front()
			if f.cam.size(): _anda(f, pto(f.cam[0]), 1.0, dt)
		elif f.to != null: _anda(f, f.to, .5, dt)
		return
	var veo := ve(p, ob)
	if veo: f.sv = 0.0; f.ult = ob
	else:
		f.sv += dt
		if f.sv > 5 and d > 3.5: f.st = "vaga"; f.to = null; f.cam = []; s.emit("perdido", f); return # te escondiste bien
	var cojo: float = .38 if f.get("cojo", false) else 1.0; var ataca := .8 if bug else 1.05; f._cp = f.get("_cp", 0.0) - dt
	if f.tira and d < 8.5 and d > ataca and not f.cut & 68 and veo and f.get("_cree", 0.0) <= t: # se planta y dispara
		f.aim = true; f.ang = lerp_angle(f.ang, atan2(ob.x - f.x, ob.y - f.z), minf(1, dt * 6))
		if f._cp <= 0:
			f._cp = 2.2 + azar(); f.golpe = 1.0
			if al: al.hp -= 1.5; s.emit("shot", {"a": Vector3(f.x, 1.35, f.z), "b": Vector3(al.x, 1.1, al.z)})
			else: s.emit("balazo", {"a": Vector3(f.x, 1.35, f.z), "d": 9 if f.kind == "boss" else 6, "q": quien})
		return
	f.aim = false
	if d < ataca:
		f.ang = lerp_angle(f.ang, atan2(ob.x - f.x, ob.y - f.z), minf(1, dt * 8))
		if f._cp <= 0 and not (f.cut & 6 == 6 and not bug) and f.get("_cree", 0.0) <= t:
			f._cp = 1.3; f.golpe = 1.0
			if al: al.hp -= 1.2
			else: s.pa.golpea({"bug": 4.0, "palido": 9.0, "boss": 15.0}.get(f.kind, 8.0), quien)
		return
	if f.rec <= 0 or f.cam.is_empty(): f.rec = .5 + azar() * .2; f.cam = camino(p, f.ult)
	while f.cam.size() and p.distance_to(pto(f.cam[0])) < .3: f.cam.pop_front()
	if d < 1.6 and veo: _anda(f, ob, (2.1 if bug else 1.5) * cojo, dt)
	elif f.cam.size(): _anda(f, pto(f.cam[0]), (2.1 if bug else (1.25 if f.kind == "palido" else 1.6)) * cojo * (.35 if f.hurt > 0 else 1.0), dt)
	for g in foes: # que no se encimen
		if g != null and not is_same(g, f) and g.st != "down":
			var v := Vector2(f.x - g.x, f.z - g.z); var l := v.length()
			if l < .55 and l > .001:
				v *= (.55 - l) / l * .5
				if libre(f.x + v.x, f.z + v.y): f.x += v.x; f.z += v.y
func distrae(p: Vector2) -> int: # un ruido: los que no te vieron van a mirar
	var n := 0
	for f in foes:
		if f.st in ["vaga", "caza"] and not f.has("sombra") and (f.st == "vaga" or f.sv > .6) and Vector2(f.x, f.z).distance_to(p) < 10: f.st = "vaga"; f.dis = 7.0; f.ult = p; f.cam = []; n += 1
	return n
func espalda(f: Dictionary) -> bool: return f.st == "vaga" and Vector2(sin(f.ang), cos(f.ang)).dot((yo - Vector2(f.x, f.z)).normalized()) < .1
func suma(e: Dictionary) -> void: # un empleado que viene de expedición
	var p := pto(_centro(Vector2i.ZERO)); aliados.append({"id": e.id, "seed": e.seed, "role": "guardia", "name": e.name, "x": p.x + .5, "z": p.y, "ang": 0.0, "hp": 8.0 + 4 * e.lvl, "lvl": e.lvl, "st": "", "cam": [], "rec": 0.0, "_cd": 1.0, "aim": false, "mov": false})
func _aliado(a: Dictionary, dt: float) -> void:
	a.mov = false
	if a.hp <= 0:
		if not a.get("fear", false): a.fear = true; a.aim = false; s.emit("herido", a)
		return
	var p := Vector2(a.x, a.z); var e = null; var bd := 9.0; a.rec -= dt; a._cd -= dt
	for f in foes:
		var d := p.distance_to(Vector2(f.x, f.z))
		if f.st == "caza" and d < bd and ve(p, Vector2(f.x, f.z)): bd = d; e = f
	a.aim = e != null
	if e:
		a.ang = lerp_angle(a.ang, atan2(e.x - a.x, e.z - a.z), minf(1, dt * 8))
		if a._cd <= 0: a._cd = 1.9 - a.lvl * .15; s.emit("shot", {"a": Vector3(a.x, 1.3, a.z), "b": Vector3(e.x, .2 if e.kind == "bug" else 1.1, e.z)}); s.hit(e, 1.0 + a.lvl * .15, s.uno_(), Vector3(e.x - a.x, 0, e.z - a.z).normalized())
		return
	if p.distance_to(yo) > 1.7:
		if a.rec <= 0: a.rec = .5; a.cam = camino(p, yo)
		while a.cam.size() and p.distance_to(pto(a.cam[0])) < .3: a.cam.pop_front()
		if a.cam.size(): _anda(a, pto(a.cam[0]), 1.9, dt)
func _pasea(c: Dictionary, dt: float) -> void:
	c.mov = false; c.t -= dt; var p := Vector2(c.x, c.z)
	if c.t <= 0: c.t = 5 + azar() * 9; var q := pto(cel(azar() * 9 * (1.33 if k == "feria" else 1.0), 2.7 - azar() * 5.4)); c.cam = camino(p, q) if libre(q.x, q.y) else []
	while c.cam.size() and p.distance_to(pto(c.cam[0])) < .2: c.cam.pop_front()
	if c.cam.size() and p.distance_to(yo) > .7: _anda(c, pto(c.cam[0]), .8, dt)
func _anda(f: Dictionary, a: Vector2, v: float, dt: float) -> void:
	var d := a - Vector2(f.x, f.z); var l := d.length()
	if l < .05: f.to = null; return
	d *= minf(v * dt, l) / l; f.x += d.x; f.z += d.y; f.ang = atan2(d.x, d.y); f.mov = true
func abre(c: Dictionary, dt: float) -> bool: # mantener para revisar
	if c.ab >= 1: return false
	c.ab += dt / (1.6 if c.n == "obj" else 1.0)
	if c.ab < 1: return false
	c.ab = 1.0; var b: Dictionary = c.bot
	if c.n == "tel": s.emit("despierta"); return true
	if b.has("@"): tiene = true
	elif b.has("pila") or b.has("mod"): pass # va a la mochila del robot: lo hace accion.gd con la novedad
	elif b.has("p") or b.has("o") or b.has("s"):
		if mochila.size() >= cap(): c.ab = 0.0; s.emit("llena"); return false
		mochila.append(b)
	else:
		for q in b: ganado[q] = ganado.get(q, 0) + b[q]
	s.gain(4 + s.S.lvl * .4); s.emit("botin", b); return true
func nombre(b: Dictionary) -> String:
	if b.has("@"): return E.lugar(b["@"]).obj
	if b.has("pila"): return Robot.PILAS[b.pila][0]
	if b.has("mod"): return "Mejora: " + Robot.MODS[b.mod][0]
	if b.has("p"): return "%d × %s" % [b.n, Datos.BY[b.p].name]
	if b.has("o"): return E.OBJ[b.o][0]
	if b.has("s"): return "Semillas de %s" % E.SEMI[b.s].to_lower()
	return ", ".join(b.keys().map(func(q): return "%d %s" % [b[q], {"chat": "de chatarra", "vendas": "venda", "nafta": "bidón de nafta", "yodo": "pastilla de yodo"}[q]]))
func volver(bien: bool) -> Dictionary: # reparte lo que se trajo
	var X: Dictionary = s.pa.X; var n := mochila.size()
	if not bien:
		X.vida = 35.0
		if X.dif == 2: mochila = []; ganado = {"chat": 0, "vendas": 0, "nafta": 0}; tiene = false # páramo brutal: se pierde todo
		else: mochila = mochila.filter(func(_b): return azar() < .5)
	for a in aliados:
		for e in s.S.staff:
			if e.id == a.id: e.her = 3 if a.hp <= 0 else e.her
	s.pa.vi.radia(6.0)
	if jefe and jefe.j == "patrona" and jefe.st == "down": s.pa.gano()
	if k == "sotano" and tiene and X.sot < 3:
		X.sot += 1
		if X.sot == 3: X.flags.reactor = s.S.day
	var junto := {}
	for b in mochila:
		if b.has("p"): junto[b.p] = junto.get(b.p, 0) + b.n
		elif b.has("o"): X.mios.append(b.o)
		else: X.semi[b.s] += b.n
	for p in junto: # una caja por producto; si la vereda ya está llena se vende en el camino
		if s.S.boxes.size() < 30: s.dropBox(p, junto[p])
		else: s.earn(roundi(Datos.BY[p].cost * junto[p] * .6), false)
	for q in ganado: X[q] += ganado[q]
	if tiene: X.obj[k] = X.obj.get(k, 0) + 1
	X.salio = s.S.day; X.exp[k] = X.exp.get(k, 0) + 1; s.stat("exped"); s.gain((60 if bien else 20) + s.S.lvl * 6); s.emit("boxes"); s.checkGoals()
	return {"bien": bien, "n": mochila.size(), "perdidos": n - mochila.size(), "g": ganado, "obj": tiene, "k": k, "l": mochila}

# ---------- de a varios: el lugar viaja entero al visor de los demás ----------
func empaca() -> Dictionary:
	var c := PackedByteArray(); var r := G.region; c.resize(r.size.x * r.size.y)
	for i in c.size(): c[i] = int(G.is_point_solid(r.position + Vector2i(i % r.size.x, i / r.size.x)))
	var lis := func(a: Array) -> Array: return a.map(func(e): return s.limpio(e))
	return {"k": k, "mods": mods, "piezas": piezas, "region": r, "celdas": c, "cofres": lis.call(cofres), "foes": lis.call(foes), "aliados": lis.call(aliados), "luces": luces, "salida": salida, "mochila": mochila, "ganado": ganado, "tiene": tiene, "bot": bot}
static func desempaca(sim, d: Dictionary):
	var v = new(sim, "ruta"); v.k = d.k; v.paz = false; v.mods = d.mods; v.piezas = d.piezas; v.G.region = d.region; v.G.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; v.G.update()
	for i in d.celdas.size():
		if d.celdas[i]: v.G.set_point_solid(d.region.position + Vector2i(i % d.region.size.x, i / d.region.size.x))
	for q in ["cofres", "foes", "aliados", "luces", "salida", "mochila", "ganado", "tiene", "bot"]: v.set(q, d[q])
	return v
