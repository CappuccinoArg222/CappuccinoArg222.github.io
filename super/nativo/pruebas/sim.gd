extends SceneTree
## Reglas básicas y una campaña jugada por un robot. Uso: godot --headless --path . -s pruebas/sim.gd [-- campana]
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
var mal := 0
func ok(v: bool, t: String) -> void:
	if not v: mal += 1; printerr("FALLA: " + t)

func _initialize() -> void:
	Datos.cargar(); ok(Datos.PROD.size() >= 90 and Datos.LIC.size() == 17, "catálogo")
	for p in Datos.PROD:
		for f in Datos.FURN.values():
			if f.get("keep") == p.keep: ok(Datos.layout(p, f.slots[0])[3] >= 2, p.id); break
	reglas(); asalto(false); asalto(true)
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
			if g % 9 == 0 and s.foes.size(): s.hit(s.foes[0]) if s.foes[0].st != "down" else s.hit(s.foes[-1])
			if g > 12000: ok(false, "el día %d no termina: %s" % [S.day, s.cust.map(func(c): return c.st)]); return
			s.ev.clear()
		sec += 60; var bots: Array = S.staff.filter(func(x): return x.has("bot")); S.money += bots.size() * 0 + bots.reduce(func(acc, x): return acc + s.wage(x), 0); var r: Dictionary = s.endDay(); s.ev.clear(); administrar(s)
		if S.day % 10 == 1: print("día %d: nivel %d, %d lic, %d ampl, %d muebles, %d empl, caja %s, neto %s, %d cli, perdidos %d, faltan %d, rep %d, %.1f h" % [S.day - 1, S.lvl, S.lic.size(), S.exp, S.furn.size(), S.staff.size() - 2, Datos.pesoK(S.money), Datos.pesoK(r.net), r.cust, r.lost, r.missing, r.rep, sec / 3600])
	print("%d días en %.1f s; el paso más lento tardó %.1f ms" % [S.day - 1, (Time.get_ticks_msec() - t0) / 1000.0, peor / 1000.0])
	if larga: ok(S.won and sec > 30 * 3600, "no llegó al final"); print("Campaña: %d días, %.1f h" % [S.day - 1, sec / 3600])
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
