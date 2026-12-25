extends SceneTree
## Reglas básicas y una campaña jugada por un robot. Uso: godot --headless --path . -s pruebas/sim.gd [-- campana]
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
const Viaje := preload("res://src/viaje.gd"); const Ciudad := preload("res://src/ciudad.gd"); const Moch := preload("res://src/moch.gd"); const Mundo := preload("res://src/mundo.gd")
const E := preload("res://src/extra.gd")
const H := preload("res://src/historia.gd")
var mal := 0
func ok(v: bool, t: String) -> void:
	if not v: mal += 1; printerr("FALLA: " + t)

func _initialize() -> void:
	Datos.cargar(); ok(Datos.PROD.size() >= 90 and Datos.LIC.size() == 17, "catálogo")
	for p in Datos.PROD:
		for f in Datos.FURN.values():
			if f.get("keep") == p.keep: ok(Datos.layout(p, f.slots[0])[3] >= 2, p.id); break
	reglas(); asalto(false); asalto(true); cortes(); patrona(); paramo(); trueque(); casa(); noches(); ciudad(); robots(); viejas(); vida()
	var larga := OS.get_cmdline_user_args().has("campana"); campana(7, 260 if larga else 12, larga)
	print("Todo bien" if not mal else "%d fallas" % mal); quit(1 if mal else 0)

func llenar(s: Sim) -> Dictionary:
	var g: Dictionary = s.S.furn[1]; var ids := ["arroz", "fideos", "yerba", "aceite"]
	for k in 4:
		while s.put(g, k, ids[k]): pass
	return g
func reglas() -> void:
	var s := Sim.new(null, 3); var g: Dictionary = s.S.furn[1]
	ok(s.put(g, 0, "arroz") and not s.put(g, 0, "fideos") and not s.put(g, 1, "leche") and s.stockOf("arroz") == 1, "reponer")
	for f in s.S.furn:
		for k in f.get("slots", []).size(): ok(s.stand(f, k) != null, "espacio inicial inalcanzable")
	llenar(s); s.open(); var r: Dictionary = s.regs()[0]; var t := 0
	while t < 6000 and not r.get("_c"): s.tick(.05); t += 1
	ok(r.get("_c") != null, "nadie llegó a la caja")
	if not r.get("_c"): return
	var m: int = s.S.money
	for i in r._items.size(): s.scan(r, i, true)
	var p: Dictionary = r._pay; var T: int = p.total
	if p.card: p.typed = T + 1; ok(s.charge(r) != "", "importe mal"); p.typed = T
	else: p.back = -1; ok(s.charge(r) != "", "vuelto mal"); p.back = p.due
	ok(s.charge(r) == "" and s.S.money == m + T, "cobro")
	ok(not ("\"_" in str(s.guardar())), "no se guardan datos de la sesión"); s.S.furn[0]._q = [{"reg": s.S.furn[0]}]; s.guardar() # un ciclo no la cuelga
	s.S.furn[0]._q = []; s.take(s.S.boxes[0]); var b := Sim.new(bytes_to_var(var_to_bytes(s.guardar())), 1)
	ok(b.S.money == s.S.money and b.S.boxes.all(func(x): return x.at == "f"), "guardar")
	ok(s.canPlace("gondola", 4, -.25, 0) != "" and s.canPlace("gondola", 1, -7.75, 0) != "", "canPlace")
	var th := s.spawn(); th.st = "flee"; ok(s.catchThief(th), "ladrón")
func asalto(pelea: bool) -> void:
	var s := Sim.new(null, 5); llenar(s); s.S.lvl = 12; s.S.raidBoss = true; s.open(); var m: int = s.S.money; s.startRaid(); var n := 0
	while s.raid and n < 6000:
		n += 1; s.tick(.05)
		if pelea and n % 5 == 0:
			for f in s.foes:
				if f.st != "down": s.hit(f); break
	ok(s.raid == null, "el asalto no termina")
	if pelea: ok(s.S.st.get("raids", 0) == 1, "asalto rechazado")
	else: ok(s.S.st.get("stolen", 0) > 0 and s.S.money < m, "asalto perdido")

func pega(s: Sim) -> void:
	for f in s.foes:
		if f.st != "down": s.hit(f, 1.0, "brazoL" if f.get("j") == "patrona" and not f.cut & 2 else s.uno_()); return
func cortes() -> void: # desmembrar cambia la pelea
	var s := Sim.new(null, 9); s.open(); s.S.lvl = 20; s.startRaid(3); var a := s.addFoe("raider"); a.hp = 50.0; a.max = 50.0; s.hit(a, 21, "piernaL", Vector3.RIGHT, true); ok(a.cut & 8 and a.cojo and a.st != "down", "corta una pierna y se arrastra")
	s.hit(a, 21, "brazoR", Vector3.RIGHT, true); ok(a.cut & 4 and a.st == "run", "sin el brazo del arma, huye"); var b := s.addFoe("raider"); b.hp = 6.0; b.max = 6.0; s.hit(b, 9, "cabeza", Vector3.RIGHT, true); ok(b.st == "down" and b.cut & 1, "decapita")
	s.raid.j = "patrona"; var p := s.addFoe("boss"); var h: float = p.hp
	for i in 20: s.hit(p, 1)
	ok(p.hp > h * .7 and p.st != "down", "el escudo de La Patrona frena los tiros"); s.hit(p, 40, "brazoL", Vector3.RIGHT, true); ok(p.st == "run" or p.cut & 2, "sin brazo no hay escudo"); s.hit(p, 99); ok(p.st == "run" and s.raid.has("huyo"), "La Patrona escapa herida")
	for f in s.foes: s.hit(f, 99)
	for i in 100: s.tick(.05)
	s.raid.left = 0
	s.raid.boss = false
	for f in s.foes: s.hit(f, 99)
	for i in 600:
		if s.raid: s.tick(.05)
	ok(s.raid == null and s.pa.flag("huyo") and s.pa.X.fin == "", "hay que ir a buscarla al Cenit"); s.S.lvl = 30; cenit(s)
	ok(s.pa.charla != null and s.pa.charla.ops.size() == 4, "final de la historia"); s.pa.despues(); s.S.phase = "closed"; s.endDay(); ok(s.pa.charla != null and s.S.raidAt != 720, "si no eligió, se lo vuelve a preguntar"); s.pa.charla.ops[3][1].call(); ok(s.pa.X.fin == "barrio", "elige el final")
	for j in ["caldera", "martillo", "mecha", "enjambre"]:
		s = Sim.new(null, 4); llenar(s); s.S.lvl = 15; s.open(); s.S.raidBoss = true; s.pa.X.jefe = ["caldera", "mecha", "martillo", "enjambre"].find(j); s.pa._fabrica("barr"); s.pa._fabrica("puas"); s.pa._fabrica("minas"); s.pa._fabrica("cerco"); s.startRaid(); ok(s.raid.j == j, "jefe " + j); var n := 0; var cosas := {}
		while s.raid and n < 9000:
			n += 1
			s.tick(.05)
			for e in s.ev: cosas[e[0]] = 1
			if n % 60 == 0: pega(s)
			s.ev.clear()
		ok(s.raid == null and cosas.has("barr") and cosas.has("mina") and cosas.has({"mecha": "molotov", "enjambre": "cria"}.get(j, "barr")), "%s usa lo suyo y las trampas andan: %s" % [j, cosas.keys()])
func cenit(s: Sim) -> void: # entrar a su súper y terminar la pelea
	var c := Ciudad.new(s, {}); var p: Dictionary = c.nace_enemigo("boss", Vector3.ZERO, 0, "patrona"); ok(p.j == "patrona", "La Patrona espera adentro"); s.hit(p, 999, "brazoL", Vector3.RIGHT, true); s.hit(p, 9999, "piernaL"); ok(p.st == "down", "cae La Patrona"); s.pa.gano()
func patrona() -> void: # si gana ella, no vuelve todos los días
	var s := Sim.new(null, 9); llenar(s); s.S.lvl = 33; s.pa.X.flags.final = 1; s.pa.X.np.quiroga = {"paso": 3, "dia": 1}; s.open(); s.S.raidBoss = true; s.startRaid(); ok(s.raid.j == "patrona", "viene La Patrona"); var n := 0
	while s.raid and n < 9000: n += 1; s.tick(.05)
	ok(s.raid == null and not s.pa.flag("final") and s.pa.X.np.quiroga.paso == 2 and s.pa.X.fin == "", "si se escapa, hay revancha")
func charlar(s: Sim, v: Dictionary, que := -1) -> void: # elige la primera respuesta posible
	v.st = "espera"; s.pa.hablar(v); var g := 0
	while s.pa.charla and g < 6:
		g += 1; var o: Array = s.pa.charla.ops.filter(func(q): return q[2]); (o[que] if que >= 0 and g == 1 and que < o.size() else o[0])[1].call()
	s.pa.despues(); v.st = "out"
func vecinos(s: Sim) -> void: # un jugador atento: charla, enciende el generador, cierra la persiana, pone baldes
	var p = s.pa
	for v in p.amigos:
		if v.st == "espera": charlar(s, v)
	if p.charla and p.charla.v.np == "fin": p.charla.ops[0][1].call()
	if p.apagon > 0:
		p.arranca(.1)
		if p.X.nafta < 1 and p.X.chat >= 5: p.fabrica(E.TALLER.filter(func(e): return e[0] == "nafta")[0])
	if p.pico > 0 and not p.cerrado: p.persiana()
	if p.golpes: p.traba(.08)
	for g in p.X.gote:
		if not g.b or g.n > 20: p.balde(g)
	for q in p.fuegos.duplicate(): p.apaga(q, .1)
func paramo() -> void: # todas las charlas de todos los personajes, con todas sus decisiones
	for id in H.P:
		for i in H.P[id].pasos.size():
			var p: Dictionary = H.P[id].pasos[i]
			for o in (p.ops.size() if p.has("ops") else (2 if p.has("alt") else 1)):
				var s := Sim.new(null, 1); s.S.lvl = p.lvl; s.S.day = 50; s.S.money = 99999999; s.pa.X.chat = 999; s.pa.X.np[id] = {"paso": i, "dia": 0}
				for f in p.get("req", []): s.pa.X.flags[f] = 1
				for q in [p.get("pide", {}), p.get("alt", {})]:
					for k in q:
						if k == "%": s.S.furn.append({"id": 9, "k": "cocina", "x": 5.0, "z": -5.0, "r": 0, "_stand": {}, "pl": [0, 9]})
						elif k.begins_with("@"): s.pa.X.obj[k.substr(1)] = 1
						elif Datos.BY.has(k): s.dropBox(k, q[k]); ok(Datos.lic(Datos.BY[k].lic).lvl <= p.lvl + 1 or o == 1 or p.has("alt"), "%s pide %s antes de tiempo" % [id, k])
						else: ok(k in ["$", "#"], "pide algo que no existe: " + k)
				s.pa.llega(id); var v: Dictionary = s.pa.amigos[0]; ok(s.pa.paso(id) != null, "no viene " + id); charlar(s, v, o); var fin: int = s.pa.X.np[id].paso
				ok(fin == i + 1 or p.get("ops", [[0, 0, {}]])[mini(o, p.get("ops", [0]).size() - 1)][2].has("repite") , "%s %d no avanza" % [id, i]); s.guardar()
	var s := Sim.new(null, 1); s.S.lvl = 10
	for q in ["bando", "buho", "trueque"]: s.S.money = 9999999; s.pa.llega(q); charlar(s, s.pa.amigos[-1])
	ok(s.pa.X.pedF != null, "encargo de un bando")
	for i in 9: s.dropBox(s.pa.X.pedF.p, 9)
	ok(s.pa.entrega() and s.pa.X.pedF == null, "entrega el encargo"); s.S.lvl = 50; s.S.money = 1 << 40; s.pa.X.chat = 9999
	for i in 6: ok(s.pa.obra(), "obra del barrio")
	ok(not s.pa.obra(), "no hay más obras")
	for q in E.TALLER: ok(s.pa.fabrica(q) or s.pa.tope(q), "taller " + q[0])
	ok(s.ev.any(func(e): return e[0] == "fabricado" and e[1] == "machete"), "el taller entrega el machete en la mano")
	for i in 60: s.S.phase = "closed"; s.pa.golpes = null; s.raid = null; s.endDay(); s.ev.clear() # los días del rival y los bandos no rompen nada
func trueque() -> void:
	var s := Sim.new(null, 2); var c := {}
	for i in 30:
		s.pa.amigos = []; s.pa.llega("trueque"); var v: Dictionary = s.pa.amigos[0]; v.st = "espera"; s.dropBox(v.p, 40); s.pa.hablar(v); s.pa.mira(v, 1.4); s.pa.mira(v, 1.4); var n: int = s.pa.X.mios.size(); var o: Array = s.pa.charla.ops
		(o[2] if v.f else o[0])[1].call(); ok(s.pa.X.mios.size() == n + (0 if v.f else 1), "trato"); c[v.f] = 1; s.S.boxes = []
	ok(c.size() == 2, "hay originales y truchos"); var x: String = s.pa.X.mios[0]; var m: int = s.S.money; s.pa.vende(x); ok(s.S.money > m, "vende la antigüedad")
func casa() -> void: # huerta, cocina y mascota
	var s := Sim.new(null, 2); s.S.exp = 6; s.layoutChanged(); s.S.lvl = 20; s.S.money = 99999999; var h = poner(s, "huerta"); var c = poner(s, "cocina"); ok(h != null and c != null and poner(s, "taller") != null, "entran los muebles nuevos"); s.pa.X.semi.papa = 2
	ok(s.pa.siembra(h, 0) == "" and s.pa.X.semi.papa == 1, "siembra")
	for i in 9000: s.pa._plantas(.1); s.pa.cantero(h, 0).w = 1.0
	var r = s.pa.cosecha(h, 0); ok(r != null and r.p == "papa" and r.n == 4, "cosecha"); s.pa.olla(c)
	ok(s.pa.echa(c, "fideos") and s.pa.echa(c, "fideos") and not s.pa.echa(c, "fideos") and s.pa.echa(c, "tomatelata") and c.oll.t > 0, "cocina una receta")
	for i in 400: s.pa._cocina(.1)
	ok(c.pl == [0, 6], "salen seis platos"); s.pa.come(); ok(c.pl[1] == 5 and s.S.st.platos == 1, "los venden"); s.pa.da({"masc": "perro"}); var th := s.spawn(); th.st = "flee"; th.x = 4.0; th.z = -4.0; s.pa.X.masc.am = 90; s.pa.yo = Vector2(4, 1)
	for i in 200:
		if th.st == "flee": s.pa.tick(.05)
	ok(th.st == "out", "el perro atrapa al ladrón"); var b := Sim.new(bytes_to_var(var_to_bytes(s.guardar())), 1); ok(b.pa.mascota != null and b.pa.X.semi.papa == s.pa.X.semi.papa, "se guarda el páramo")
func noches() -> void:
	var s := Sim.new(null, 2); s.S.lvl = 12; s.pa.corta(); ok(s.pa.apagon > 0, "apagón"); s.pa.arranca(3); ok(s.pa.apagon == 0 and s.pa.X.nafta == 0, "arranca el generador"); s.S.phase = "closed"; s.pa.golpes = {"t": 0.0, "ag": 0.0, "pul": 0.0}
	for i in 90: s.pa.traba(.1); s.tick(.1)
	ok(s.pa.golpes == null and s.S.st.persiana == 1 and s.raid == null, "aguanta la persiana")
	s.pa.golpes = {"t": 0.0, "ag": 0.0, "pul": 0.0}
	for i in 200: s.tick(.1)
	ok(s.raid != null, "si no aguanta, entran")
	s = Sim.new(null, 2)
	llenar(s)
	s.S.event = {"storm": 1.0, "m": {}}
	s.open()
	for i in 300: s.tick(.1)
	var r0: float = s.S.rep
	s.pa.llega("pico")
	s.pa.persiana()
	ok(s.pa.cerrado, "baja la persiana")
	for i in 900: s.tick(.1)
	ok(not s.pa.cerrado and s.S.st.get("refugio", 0) == 1 and s.S.rep > r0, "refugia a la gente"); ok(s.pa.X.gote.size() > 0, "goteras"); var g: Dictionary = s.pa.X.gote[0]; s.pa.balde(g); s.pa._goteras(9.0); s.pa.balde(g); ok(s.S.st.get("baldes", 0) == 1, "vacía el balde")
func ciudad() -> void: # armada al azar, siempre se puede llegar a todo
	var a: Array = Mundo.leer("ciudad"); var med := {}
	for k in a[0]: med[k] = Mundo.malla(a[0][k], a[1]).get_aabb()
	var tot := {}; var peor := 0
	for i in 14:
		var s := Sim.new(null, 100 + i); s.S.lvl = 1 + i * 3; var c := Ciudad.new(s, med)
		for t in ["casa", "plaza", "avenida", "casas", "hospital", "mercado", "subte", "shopping", "cuartel", "cenit", "fabrica", "puerto", "bosque", "torres"]:
			var v = c.donde(t); ok(v != null, "falta " + t); if v == null: continue
			var t0 := Time.get_ticks_msec(); var b := Ciudad.Manzana.new(); b.i = v.x; b.j = v.y; c.armar(b); peor = maxi(peor, Time.get_ticks_msec() - t0); var ve := _llega(b); var cua := 0; var mal := 0
			for e in b.edif:
				for q in e.get("cu", []):
					if q.t in ["escalera", "puerta"] or q.has("sec"): continue
					cua += 1; var ll := false
					for x in range(q.r.position.x, q.r.end.x):
						for z in range(q.r.position.y, q.r.end.y): ll = ll or ve.has(Vector3i(x, q.l, z))
					if not ll: mal += 1; print("   cerrado: %s %s piso %d %s" % [t, q.t, q.l, q.r])
			if t in ["casa", "subte"]:
				for q in b.botin:
					var z: Vector3 = q.p - Ciudad.origen(v) if q.has("p") else Vector3.ZERO; var ll := false
					for x in range(-7, 8):
						for w in range(-7, 8): ll = ll or ve.has(Vector3i(floori(z.x / .5) + x, Ciudad.nivel(z.y), floori(z.z / .5) + w))
					if not ll: mal += 1; print("   lejos: ", t, q)
			ok(mal == 0, "%s %d: %d inalcanzables, %d cuartos" % [t, i, mal, cua])
			for q in b.secretos: ok(b.G[q.l].is_in_bounds(q.h[2] if q.h[0] == 0 else q.h[1], q.h[1] if q.h[0] == 0 else q.h[2]), "el secreto está en una pared")
			ok(b.botin.map(func(q): return q.id).reduce(func(o, q): o[q] = 1; return o, {}).size() == b.botin.size(), "cada cosa tiene su número"); var n: Array = tot.get(t, [0, 0, 0, 0]); tot[t] = [n[0] + b.botin.size(), n[1] + b.cofres.size(), n[2] + b.nidos.size(), n[3] + cua]
	print("cada manzana, en promedio [cosas a la vista, muebles que se abren, enemigos, cuartos]: ", tot.keys().map(func(k): return "%s %s" % [k, tot[k].map(func(n): return n / 14)])); print("la que más tardó: %d ms" % peor)
	var s := Sim.new(null, 7); var c1 := Ciudad.new(s, med); s.pa.X.ciu.tom["x"] = 1; var s2 := Sim.new(bytes_to_var(var_to_bytes(s.guardar())), 9); var c2 := Ciudad.new(s2, med); ok(c1.semilla == c2.semilla and s2.pa.X.ciu.tom.has("x"), "la ciudad se guarda"); ok(range(-9, 9).all(func(x): return c1.tipo(Vector2i(x, 5)) == c2.tipo(Vector2i(x, 5))), "y sigue siendo la misma, sin fin")
	var su := Viaje.new(s); su.yo = Vector2(1.5, 1.2); for i in 200: su.tick(.1)
	ok(su.libre(1.6, 1.2) and su.piezas.size() > 3 and su.foes.size() >= 2, "la pesadilla se arma"); ok(Moch.guardable({"chat": 1}) and not Moch.guardable({"box": {}}), "una caja no entra en la mochila")
func _llega(b) -> Dictionary: # todo lo que se pisa saliendo de la calle, escaleras incluidas
	var ve := {}; var q := [Vector3i(20, 0, 76)]
	while b.G[0].is_point_solid(Vector2i(q[0].x, q[0].z)): q[0].x += 1
	if b.i == 0 and b.j == 0: q.append(Vector3i(4, -1, 68)) # al refugio 9 se baja desde el súper
	for z in q: ve[z] = 1
	var o: Vector3 = Ciudad.origen(Vector2i(b.i, b.j)); var cel := func(p: Vector3, l: int) -> Vector3i: return Vector3i(floori((p.x - o.x) / .5), l, floori((p.z - o.z) / .5))
	var es := {}
	for e in b.esc:
		for d in [[e.a, e.l, e.b, e.l + 1], [e.b, e.l + 1, e.a, e.l]]:
			var x: Vector3i = cel.call(d[0], d[1]); var y: Vector3i = cel.call(d[2], d[3])
			for i in range(-1, 2):
				for j in range(-1, 2): if not es.has(x + Vector3i(i, 0, j)): es[x + Vector3i(i, 0, j)] = y
	while q.size():
		var p: Vector3i = q.pop_back()
		for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)] + ([es[p] - p] if es.has(p) else []):
			var n: Vector3i = p + d
			if ve.has(n) or not b.G.has(n.y) or not b.G[n.y].is_in_bounds(n.x, n.z): continue
			if b.G[n.y].is_point_solid(Vector2i(n.x, n.z)) and absi(d.x) + absi(d.y) + absi(d.z) == 1: continue
			ve[n] = 1; q.append(n)
	return ve
func vida() -> void: # la segunda tanda de reglas
	var s := Sim.new(null, 4); llenar(s); s.S.lvl = 30; s.S.money = 1 << 32; var p = s.pa; var vi = p.vi; var X: Dictionary = p.X
	for q in ["regateo", "raro", "mutante", "inspectora", "liberado"]: # cada visita con cada respuesta
		for o in 5:
			p.amigos = []; p.llega(q); var a: Dictionary = p.amigos[0]
			if a.has("p"): s.dropBox(a.p, 60)
			charlar(s, a, o)
			if a.has("ruta"):
				a.st = "ronda"
				for i in 4000:
					if a.st == "ronda": s.nuevos = 0; p._paso_amigo(a, .05)
				ok(a.st == "espera" and p.charla != null, "la inspectora termina la ronda"); p.despues()
			s.S.boxes = []
	ok(X.flags.has("musgo_n"), "presentó al mutante"); s.open()
	for i in 3: # prisioneros
		s.startRaid(1); s.raid.left = 0; var f := s.addFoe("raider"); f.st = "come"; vi.rinde(f); ok(p.amigos[-1].np == "preso" and not s.foes.has(f), "se rinde"); var n: int = s.S.staff.size(); var v: Dictionary = p.amigos[-1]; p.hablar(v); p.charla.ops[i][1].call(); p.despues(); ok(X.pres.size() == 1 if i == 0 else (s.S.staff.size() == n + 1 if i == 2 else true), "destino del prisionero %d" % i); s.raid = null; s.foes = []
	s.S.money = 1 << 32; ok(vi.crear({"tipo": 1, "a": 1, "b": 2, "col": 0, "sab": vi.ideal()[0], "pic": vi.ideal()[1], "bri": vi.ideal()[2], "cal": 2}) and vi.gusto() > .95 and s.products().any(func(q): return q.id == "marca") and s.boxedOf("marca") > 0, "marca propia"); X.marca.sab = (vi.ideal()[0] + 3) % 5; ok(vi.gusto() < .6, "la receta importa")
	for i in 5: vi.radia(120); ok(X.mut.size() == i + 1, "muta")
	X.yodo = 9; ok(vi.desmuta("ojos") and X.mut.size() == 4 and vi.k_gente() < 1, "se cura una mutación")
	for k in E.FECHAS: # fechas: llega el producto, se vende y al final se liquida
		s.S.day = E.FECHAS[k].desde - 1; s.S.phase = "closed"; s.raid = null; p.golpes = null; s.endDay(); ok(vi.fecha() == k and s.boxedOf("fecha") == 12 and s.S.event.t == E.FECHAS[k].t, "fecha " + k); s.S.day = E.FECHAS[k].hasta; s.S.phase = "closed"; s.raid = null; p.golpes = null; s.endDay(); ok(vi.fecha() == "" and s.boxedOf("fecha") == 0, "termina " + k)
	s.S.phase = "closed"; s.raid = null; p.golpes = null; s.foes = []; ok(vi.puede_aguante() == "", "se puede aguantar"); vi.aguanta(); var g := 0; var robado: int = s.stockOf("arroz") + s.stockOf("yerba")
	while vi.agu and g < 40000:
		g += 1; s.tick(.05)
		if g % 6 == 0 and vi.agu and vi.agu.ola < 5: pega(s)
	ok(vi.agu == null and X.agu >= 4 and s.raid == null, "modo aguante: récord %d" % X.agu); ok(s.stockOf("arroz") + s.stockOf("yerba") >= robado - 12, "en el modo aguante no se pierde mercadería")
	vi.llega_bestia(); var b: Dictionary = vi.bes; p.apagon = 99.0; g = 0
	while vi.bes and g < 4000: g += 1; vi.tick(.05); ok(not vi.bes or vi.bes.st == "pasa", "a oscuras y en silencio, la bestia pasa de largo")
	p.apagon = 0; vi.llega_bestia(); b = vi.bes; g = 0
	while vi.bes and vi.bes.st != "ataca" and g < 4000: g += 1; vi.tick(.05)
	ok(b.st == "ataca", "con las luces prendidas, ataca")
	for i in 90: vi.hiere(5)
	ok(b.st == "cae" and s.S.st.bestias == 1, "se la puede derribar"); X.exp.subte = 4; vi.abre_sucursal("subte"); s.S.money = 1 << 32; s.S.staff = []; ok(s.hire("cajero"), "contrata"); vi.encarga(s.S.staff[0].id); vi.surte(50000); s.S.phase = "closed"; s.raid = null; p.golpes = null; vi.bes = null; s.endDay(); ok(X.suc != null and X.suc.ay > 0, "vende la sucursal")
	for i in vi.NENE.size(): X.airD = -1; s.S.day = 60 + i; vi.radio(); p.charla.ops[2][1].call(); p.charla.ops[i % 2][1].call(); p.despues()
	X.airD = 0; vi._aviso(); p.charla.ops[0][1].call(); ok(X.aviso != null, "aviso en la radio")
	X.dif = 2; X.mut = []; p.yo = Vector2(4, -4); X.vida = 100.0; p.golpea(10); ok(absf(X.vida - 83) < .1, "el páramo brutal pega más fuerte"); ok(vi.hereda().plus == 1, "partida nueva plus"); bytes_to_var(var_to_bytes(s.guardar()))
func robots() -> void: # pilas, minuto de gracia, mejoras y rescate
	var Robot := preload("res://src/robot.gd"); var r = Robot.new(); ok(r.puesta != null and r.pilas[0] != null, "el robot arranca con una pila puesta y repuestos")
	var n := 0.0
	while r.puesta.c > 0 and n < 2000: r.tick(.5); n += .5
	ok(absf(n - 480) < 2, "la pila común dura 8 minutos: %d s" % n); var ev := []; n = 0.0
	while not r.apagado and n < 200: ev += r.tick(.5); n += .5
	ok(absf(n - 60) < 1.1 and "apagado" in ev and 10 in ev, "sin pila aguanta un minuto: %.1f s" % n); ok(r.recibe(Robot.nueva("atomica")) and not r.apagado and r.puesta.t == "atomica", "un compañero lo revive con una pila")
	r = Robot.new(); r.puesta = null; r.tick(30); ok(r.resto < 31 and not r.apagado, "sin pila corre el minuto"); r.puesta = Robot.nueva("comun", .5); ok("vuelve" in r.tick(.1) and r.resto == 60, "al poner otra vuelve a tener el minuto entero")
	r.mods = ["tanque", null, null]; r.puesta = Robot.nueva("comun"); r.tick(100); ok(absf(r.puesta.c - (1 - 100 / 672.0)) < .001, "el ahorrador estira la pila"); r.carga = Robot.nueva("comun", 0.0); r.tick(120); ok(absf(r.carga.c - .5) < .01, "el cargador la llena en 4 minutos")
	r.pilas = [null, null, null, null, null, null]; for _i in 6: ok(r.guarda(Robot.nueva("comun")), "entra en la mochila")
	ok(not r.guarda(Robot.nueva("comun")), "con seis repuestos no entra otra"); ok(r.suma_mod("solar") and not r.suma_mod("solar"), "las mejoras no se repiten"); var d: Dictionary = r.datos().duplicate(true); d.pilas = "x"; d.look = {"cuerpo": 77, "luz": "a"}; d.mods = [4, "nada", "solar"]; var q = Robot.new(d); ok(q.look.cuerpo == 2 and q.pilas[0] == null and q.mods == [null, null, "solar"], "un archivo raro no rompe al robot")
	# de a varios: el enemigo elige al más cercano y el golpe es de él
	var s := Sim.new(null, 5); s.pa.yo = Vector2(4, -7); s.otros = [{"id": 9, "p": Vector2(4, -2), "ag": false}]; ok(s.pa.cerca(4, 1) == Vector2(4, -2) and s.pa.blanco == 9, "el más cercano es el compañero"); var v0: float = s.pa.X.vida; s.ev = []; s.pa.golpea(10, 9); ok(s.pa.X.vida == v0 and s.ev[0][0] == "pega", "el golpe le toca a él"); ok(s.pa.cerca(4, -8) == Vector2(4, -7) and s.pa.blanco == 0, "y si estoy más cerca, a mí")
func viejas() -> void: # una partida guardada por la versión anterior sigue abriendo
	var s := Sim.new(null, 3)
	var g: Dictionary = s.guardar()
	g.erase("px")
	g.goals = [0, 1]
	var b := Sim.new(bytes_to_var(var_to_bytes(g)), 1)
	b.open()
	for i in 600: b.tick(.1)
	ok(b.S.goals.has(0) and b.pa.X.chat >= 10, "partida vieja")

func poner(s: Sim, k: String) -> Variant:
	var q := s.dim(); var d: Dictionary = Datos.FURN[k]
	for r in ([3, 1] if d.has("reg") and not d.has("auto") else ([1, 0] if k == "doble" else [0, 1, 3, 2])):
		var z := -q.y + .25
		while z < 0:
			var x := .25
			while x < q.x:
				var p := Sim.snap(k, r, x, z)
				if s.canPlace(k, p.x, p.y, r) == "": return s.buyFurn(k, p.x, p.y, r)
				x += .5
			z += .5
	return null
func campana(semilla: int, dias: int, larga: bool) -> void:
	var t0 := Time.get_ticks_msec(); var s := Sim.new(null, semilla); var S := s.S; var sec := 0.0; var peor := 0
	for e in [[1, "cajero"], [2, "repositor"]]: S.staff.append({"id": e[0], "role": e[1], "name": "robot", "lvl": 1, "x": 4.0, "z": 1.0, "ang": 0.0, "seed": e[0], "f": null, "bot": true})
	while S.day <= dias and not S.won:
		for p in s.products(): s.setPrice(p.id, s.market(p) * 1.08)
		s.autoOrder(1.6)
		for i in 900: s.tick(.1)
		sec += 150; s.open(); var g := 0
		while S.phase != "closed":
			var a := Time.get_ticks_usec(); s.tick(.1); peor = maxi(peor, Time.get_ticks_usec() - a); sec += .1; g += 1
			if g % 1200 == 0: s.autoOrder(1.2)
			if g % 300 == 0 and S.dirt.size(): s.cleanDirt(S.dirt[0], 9)
			if g % 9 == 0 and s.foes.size(): pega(s)
			if g > 12000: ok(false, "el día %d no termina: %s" % [S.day, s.cust.map(func(c): return c.st)]); return
			vecinos(s); s.ev.clear()
		sec += 60; var bots: Array = S.staff.filter(func(x): return x.has("bot")); S.money += bots.size() * 0 + bots.reduce(func(acc, x): return acc + s.wage(x), 0); var r: Dictionary = s.endDay(); s.ev.clear(); administrar(s)
		if s.pa.X.barrio < 6 and S.money > E.BARRIO[s.pa.X.barrio][2] * 2: s.pa.obra()
		for q in E.TALLER:
			if S.day % 4 == 0: s.pa.fabrica(q)
		if S.day % 3 == 0 and S.lvl >= 3: # sale a buscar cosas cada tres días
			s.stat("exped"); s.pa.X.chat += 14; for k in ["farmacia", "subte", "deposito"].slice(0, 1 + int(S.lvl >= 9) + int(S.lvl >= 16)): s.pa.X.obj[k] = maxi(1, s.pa.X.obj.get(k, 0))
			s.dropBox(s.products()[S.day % s.products().size()].id, 6)
		if s.pa.flag("huyo") and s.pa.X.fin == "" and S.lvl >= 24: cenit(s)
		if s.pa.X.pedF: s.pa.entrega()
		if S.day % 10 == 1: print("día %d: nivel %d, %d lic, %d ampl, %d muebles, %d empl, caja %s, neto %s, %d cli, perdidos %d, faltan %d, rep %d, %.1f h" % [S.day - 1, S.lvl, S.lic.size(), S.exp, S.furn.size(), S.staff.size() - 2, Datos.pesoK(S.money), Datos.pesoK(r.net), r.cust, r.lost, r.missing, r.rep, sec / 3600])
	print("%d días en %.1f s; el paso más lento tardó %.1f ms" % [S.day - 1, (Time.get_ticks_msec() - t0) / 1000.0, peor / 1000.0])
	if larga: ok(s.pa.X.fin != "", "la historia no terminó: " + str(s.pa.X.np) + str(s.pa.X.flags)); ok(S.won and sec > 30 * 3600, "no llegó al final"); print("Campaña: %d días, %.1f h" % [S.day - 1, sec / 3600])
	else: ok(S.lvl >= 4 and S.money > 0, "arranque lento: nivel %d, %d" % [S.lvl, S.money])
func administrar(s: Sim) -> void:
	var S := s.S; var guarda := func() -> int: return s.bills().values().reduce(func(a, b): return a + b, 0) + s.products().size() * 1500
	for _g in 30:
		var left: int = S.money - guarda.call()
		if left < 0: break
		var keeps := {}; var has := {}
		for p in s.products(): keeps[p.keep] = keeps.get(p.keep, 0) + 1
		for f in S.furn:
			if f.has("slots"): has[Datos.FURN[f.k].keep] = has.get(Datos.FURN[f.k].keep, 0) + f.slots.size()
		var falta := ""
		for k in keeps:
			if has.get(k, 0) < keeps[k] * (1 + minf(.8, S.lvl / 45.0)): falta = k; break
		if falta != "":
			var k: String = {"seco": "doble" if S.lvl >= 12 else "gondola", "frio": "heladera", "congelado": "freezer", "fresco": "verduleria"}[falta]
			if Datos.FURN[k].cost > left: break
			if poner(s, k) or s.expand(): continue
			if S.exp < Datos.EXP.size() and S.lvl >= Datos.EXP[S.exp].lvl: break
		if S.lic.size() < Datos.LIC.size() and S.lvl >= Datos.LIC[S.lic.size()].lvl:
			if Datos.LIC[S.lic.size()].cost < left: s.buyLic(Datos.LIC[S.lic.size()].id); continue
			break
		var hecho := false
		for r in Datos.ROLES:
			var R: Dictionary = Datos.ROLES[r]
			if S.lvl >= R.lvl and S.staff.filter(func(x): return x.role == r and not x.has("bot")).size() < mini(R.max, 1 + (S.lvl - R.lvl) / 9) and R.hire * 1.5 < left: hecho = s.hire(r); break
		if hecho: continue
		if s.regs().size() < mini(6, s.cuantos("cajero")) and S.lvl >= 5 and 45000 < left and poner(s, "caja"): continue
		if S.furn.filter(func(f): return f.k == "rack").size() < S.lvl / 5.0 and 9000 < left and poner(s, "rack"): continue
		if s.expand() or (S.dep < Datos.DEPO.size() and s.expandDepo()): continue
		for u in Datos.UPG:
			if s.upgCost(u) * 1.5 < left and s.upg(u) < 5 and S.lvl >= Datos.UPG[u].lvl + s.upg(u) * 3: hecho = s.buyUpg(u); break
		if hecho: continue
		for x in S.staff:
			if x.lvl < 5 and s.trainCost(x) * 2 < left: hecho = s.train(x); break
		if not hecho: break
