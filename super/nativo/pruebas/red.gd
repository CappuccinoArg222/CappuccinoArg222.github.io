extends SceneTree
## Dos juegos de verdad en dos procesos, uno anfitrión y otro invitado, jugando juntos por la red local de este equipo.
## Uso: godot --headless --path . -s pruebas/red.gd   (el invitado lo abre solo)
const Datos := preload("res://src/datos.gd"); const Sim := preload("res://src/sim.gd"); const Main := preload("res://src/main.gd"); const Robot := preload("res://src/robot.gd"); const Red := preload("res://src/red.gd")
var g; var mal := 0; var inv := false; var hijo := -1; var N := "anfitrión"
func ok(v: bool, t: String) -> void:
	print(("ok    " if v else "FALLA ") + N + ": " + t)
	if not v: mal += 1; printerr("FALLA: " + N + ": " + t)
func _initialize() -> void:
	inv = "invitado" in OS.get_cmdline_user_args(); N = "invitado" if inv else N; var b := "user://red_%d_" % int(inv); Main.PARTIDA = b + "partida.dat"; Main.OPCIONES = b + "opciones.dat"; Robot.ARCHIVO = b + "robot.dat"
	for f in [Main.PARTIDA, Main.OPCIONES, Robot.ARCHIVO] + ([] if inv else ["user://red_listo_0", "user://red_listo_1"]): DirAccess.remove_absolute(f)
	Engine.max_fps = 60; g = Main.new(); g.probando = true; root.add_child(g); g.cam.position = Vector3(0, 1.65, 0)
	if not inv: hijo = OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://") if ProjectSettings.globalize_path("res://") else ".", "-s", "pruebas/red.gd", "--", "invitado"])
	jugar()
func seg(s: float) -> void: await create_timer(s, true, false, true).timeout
func espera(f: Callable, t: String, cuanto := 12.0) -> void: # hasta que pase, o falla
	var h := Time.get_ticks_msec() + cuanto * 1000
	while not f.call() and Time.get_ticks_msec() < h: await process_frame
	ok(f.call(), t)
func juntos(k: String) -> void: # los dos llegan al mismo paso antes de seguir
	var f := FileAccess.open("user://red_paso_%s_%d" % [k, int(inv)], FileAccess.WRITE); f.store_string("x"); f.close(); var h := Time.get_ticks_msec() + 60000; var otro := "user://red_paso_%s_%d" % [k, int(not inv)]
	while not FileAccess.file_exists(otro) and Time.get_ticks_msec() < h: await process_frame
	if not FileAccess.file_exists(otro): ok(false, "el otro no llegó a " + k)
	await seg(.15); DirAccess.remove_absolute(otro)
func poner(x: float, z: float) -> void: g.rig.position += Vector3(x - g.cabeza.x, 0, z - g.cabeza.z); g.cabeza = g.cam.global_position; await process_frame
func plano(k: String) -> String: # la parte k del estado, en texto y ordenada, para comparar entre los dos
	var v: Variant = g.red.enc(g.red.vivo(k), 0, false, k) if not k in Red.LISTAS else g.red.vivo(k).map(func(e): return g.red.enc(e))
	if v is Array: v.sort_custom(func(a, b): return a.id < b.id)
	return JSON.stringify(_red(v), "", true)
func _red(v: Variant) -> Variant:
	if v is float or v is int: return snappedf(v, .01)
	if v is Dictionary:
		var o := {}
		for c in v:
			if not c in ["_de", "_ult", "ocup", "ocuT", "sayT", "saluda", "rec", "t", "caida", "hunde", "_cp", "cam", "to", "mov", "aim", "work", "sv", "ult"] + (["x", "z", "ang"] if v.has("seed") else []): o[c] = _red(v[c])
		return o
	return v.map(_red) if v is Array else (hash(v) if v is PackedByteArray else v)
func comparar(t: String, L: Array) -> void:
	await juntos("quieto_" + t); Engine.time_scale = 0.0; await seg(1.2); var d := {} # todo quieto: así lo que se ve distinto es de verdad distinto
	for k in L: d[k] = plano(k)
	for k in L:
		if k in ["cust", "sf", "foes", "staff"]:
			for e in g.red.vivo(k): d["_%s%d" % [k, e.id]] = Vector2(e.x, e.z)
	var f := FileAccess.open("user://red_foto_%d" % int(inv), FileAccess.WRITE); f.store_var(d); f.close(); await juntos("foto_" + t)
	if not inv:
		var o: Dictionary = FileAccess.open("user://red_foto_1", FileAccess.READ).get_var(); ok(d.keys().all(func(k): return not k.begins_with("_") or (o.has(k) and o[k].distance_to(d[k]) < .6)), t + ": todos están en el mismo lugar en los dos")
		for k in L:
			ok(o[k] == d[k], "%s: %s queda igual en los dos (%d letras)" % [t, k, d[k].length()])
			if o[k] != d[k]:
				for i in d[k].length():
					if i >= o[k].length() or d[k][i] != o[k][i]: print("   acá  ", d[k].substr(maxi(0, i - 90), 200)); print("   allá ", o[k].substr(maxi(0, i - 90), 200)); break
	await juntos("fin_" + t)
	Engine.time_scale = 1.0

func _cambia(k: String, v: Variant) -> Variant: # le pasa un valor al otro proceso y trae el suyo
	var f := FileAccess.open("user://red_val_%s_%d" % [k, int(inv)], FileAccess.WRITE); f.store_var(v); f.close(); await juntos("val_" + k); var o: Variant = FileAccess.open("user://red_val_%s_%d" % [k, int(not inv)], FileAccess.READ).get_var(); await juntos("val2_" + k); return o
func jugar() -> void:
	while not g.jugando: await process_frame
	await seg(.5); var s = g.sim; var S: Dictionary = s.S; g.opt.vig = 0; g.guardaT = -9999.0
	if not inv: # un súper con de todo
		S.lvl = 12; S.money = 9000000; S.lic = ["basico", "bebidas", "lacteos"]; S.exp = 4; s.layoutChanged(); s.buyFurn("heladera", 5, -7.75, 0)
		for f in S.furn:
			if f.has("slots"):
				var ps: Array = s.products().filter(func(p): return p.keep == Datos.FURN[f.k].keep)
				for k in f.slots.size():
					while ps.size() and s.put(f, k, ps[k % ps.size()].id): pass
		s.pa.X.semi.tomate = 3; ok(Datos.ROLES.keys().any(func(k): return s.hire(k)), "contrata a alguien"); s.newDay(); S.raidAt = 0; S.t = 480.0; g.abrir(); s.spawnT = .1; s.pa.agenda = []; ok(g.red.crear(), "abre la partida")
		await juntos("abierta"); await espera(func(): return g.red.otros.size() == 1 and g.red.otros.values()[0].visto, "entra el invitado y se ve su robot", 40)
	else:
		await juntos("abierta"); g.red.buscar(); await espera(func(): return g.red.hallados.size() > 0, "encuentra la partida sola"); var mio: int = S.money; g.guardar(); g.red.unirse("127.0.0.1"); await espera(func(): return g.red.modo == "invitado", "entra", 20); s = g.sim; S = s.S
		ok(s.remoto and S.money != mio and S.lvl == 12 and S.furn.size() > 4, "tiene la partida del anfitrión: nivel %d, %d muebles" % [S.lvl, S.furn.size()]); await espera(func(): return g.red.otros[0].visto, "ve el robot del anfitrión")
	await juntos("a"); await poner(3.0 if inv else 5.0, -4.0); g.robot.nombre = "Inv" if inv else "Anf"; g.robot.look.cuerpo = 3; g.red.mi_look(); await seg(.6)
	var o: Dictionary = g.red.otros.values()[0]; ok(o.nombre == ("Anf" if inv else "Inv") and o.look.cuerpo == 3 and absf(o.cab.origin.x - (5.0 if inv else 3.0)) < .2, "ve al otro donde está, con su nombre y su aspecto: %.1f" % o.cab.origin.x)
	# los dos sacan del mismo estante y gastan a la vez
	var f1: Dictionary = S.furn.filter(func(f): return f.k == "gondola")[0]; await juntos("b"); var n0: int = f1.slots[0].n; var m0: int = S.money; await juntos("b2")
	for i in 3: s.pull(f1, 0); s.pay(100, "varios"); await seg(.05)
	await seg(.8); ok(f1.slots[0].n <= n0 - 6 and f1.slots[0].n >= n0 - 9, "seis productos menos entre los dos: de %d a %d" % [n0, f1.slots[0].n]); await juntos("c")
	# una caja en la mano del invitado
	var b: Dictionary
	if inv: b = S.boxes[0]; s.take(b); g.P[0].hold = {"box": b}
	await seg(.7)
	if not inv: ok(S.boxes[0].at == "h", "ve que el invitado agarró una caja")
	await juntos("d")
	if inv: s.putFloor(b, 2.25, -2.25); g.P[0].hold = null
	await seg(.6); ok(S.boxes.any(func(q): return q.at == "f" and absf(q.x - 2.25) < .01), "la caja quedó donde la dejó el invitado"); await juntos("e")
	# el invitado atiende la caja y cobra
	var r: Dictionary = s.regs()[0]; var v := Sim.rot(r, .35, -.8)
	if inv: await poner(v.x, v.y)
	else: await poner(1.0, -6.0); s.spawn().thief = false
	await espera(func(): return r.get("_c") != null and r.get("_phase") == "scan", "llega un cliente a la caja", 60)
	if inv:
		var m1: int = S.money; var c1: int = S.today.get("cust", 0)
		for i in r._items.size(): s.scan(r, i, true); await seg(.03)
		var p: Dictionary = r._pay; p.typed = p.total; p.back = p.due; ok(s.charge(r) == "", "cobra"); await seg(.8); ok(S.money > m1 and S.today.cust == c1 + 1, "la plata entra una sola vez: %d, %d clientes" % [S.money - m1, S.today.cust])
	await juntos("f")
	# un compra licencia, el otro ve; siembra; regalo de una pila
	if inv: s.buyLic(Datos.LIC.filter(func(l): return not l.id in S.lic and l.lvl <= 12)[0].id); g.robot.pilas = [Robot.nueva("atomica"), null, null, null, null, null]; g.moch.quien = 0; g.red.da_pila(0, g.robot.pilas[0]); g.robot.pilas[0] = null
	else: g.robot.pilas = [null, null, null, null, null, null]
	await seg(.7); ok(S.lic.size() == 4, "la licencia es de los dos: %d" % S.lic.size())
	if not inv: ok(g.robot.pilas[0] != null and g.robot.pilas[0].t == "atomica", "recibe la pila atómica")
	await juntos("g")
	# pelea: el invitado mata, al anfitrión le llega; y un golpe del enemigo le duele al invitado
	if not inv: s.startRaid(2); s.raid.wait = 0.0; await espera(func(): return s.foes.filter(func(f): return f.kind == "raider").size() == 2, "vienen dos")
	else: await espera(func(): return s.foes.filter(func(f): return f.kind == "raider").size() == 2, "ve venir a los dos"); await poner(4.0, -1.0)
	await juntos("h")
	if inv:
		var v0: float = s.pa.X.vida; await espera(func(): return s.pa.X.vida < v0, "un saqueador le pega al invitado", 25)
		for f in s.foes.duplicate():
			for _i in 40:
				if f.kind == "raider" and f.st != "down": s.hit(f, 3.0)
	await espera(func(): return s.raid == null, "se termina el asalto", 20); await juntos("i")
	if not inv: S.phase = "closed"; s.cust = []; s.pa.nocheT = -2.0; s.spawnT = 1e9
	await espera(func(): return S.phase == "closed", "se cierra")
	await comparar("súper", ["S", "X", "furn", "boxes", "staff", "dirt", "cust", "ami", "pa"])
	# la ciudad es la misma para los dos, y lo que hace uno lo ve el otro
	var C := g.ciu.get_script() as GDScript; var bl: Vector2i = g.ciu.donde("hospital"); var ori: Vector3 = C.origen(bl); g.ciu.trae([ori + Vector3(26, 0, 18)], true); await seg(.3); var mz = g.ciu.M[bl]; await juntos("ciu")
	var ed: Dictionary = mz.edif[0]; var ce: Dictionary = mz.cofres.filter(func(c): return c.l == 0 and c.it.size() > 0)[0]; await poner(ce.p.x + (.8 if inv else -1.6), ce.p.z + .6); g.fis.planta(Vector3(0, .03, 0)); await seg(.7)
	ok(hash(mz.cofres.map(func(c): return [c.id, str(c.it)])) == int(await _cambia("sem", hash(mz.cofres.map(func(c): return [c.id, str(c.it)])))), "los dos tienen el mismo hospital, con lo mismo adentro")
	await espera(func(): return g.ciu.foes.size() > 0, "hay enemigos en la ciudad"); var q0: int = S.cos.size(); await juntos("ciu2")
	if inv: g.acc.abre_cofre(ce)
	await espera(func(): return s.pa.X.ciu.abi.has(ce.id) and S.cos.size() >= q0 + ce.it.size(), "el invitado abre un mueble y los dos ven lo que cae"); await seg(1.2); await juntos("ciu3")
	if inv: g.fis.crea({"bot": 1}, Transform3D(Basis.IDENTITY, g.cabeza + Vector3(0, -.3, 0)), Vector3(0, .5, 0)); g.fis.crea({"mun": "pistola", "n": 7}, Transform3D(Basis.IDENTITY, g.cabeza + Vector3(.2, -.3, 0)))
	await espera(func(): return S.cos.any(func(e): return e.d.has("mun") and e.d.n == 7), "una cosa que suelta uno le aparece al otro"); await seg(1.5); var mu: Dictionary = S.cos.filter(func(e): return e.d.has("mun") and e.d.n == 7)[0]; ok(mu.y < 1.0, "y cae en los dos, al piso o arriba de un mueble: %.2f" % mu.y); await juntos("ciu4")
	if not inv: g.levanta(g.P[1], mu)
	await espera(func(): return not S.cos.any(func(e): return e.id == mu.id), "el anfitrión la levanta y desaparece del piso"); await juntos("ciu5")
	if not inv: g.P[1].hold = null; g.ciu.foes = g.ciu.foes.slice(0, 1)
	await espera(func(): return g.ciu.foes.size() == 1, "queda un enemigo"); await juntos("ciu6")
	if inv: s.hit(g.ciu.foes[0], 99.0)
	await espera(func(): return g.ciu.foes.is_empty() or g.ciu.foes[0].st == "down", "el invitado lo mata y el otro lo ve caer"); await comparar("ciudad", ["X", "S"]); g.fis.planta(Vector3.ZERO); await poner(3.0 if inv else 5.0, -4.0)
	await juntos("j")
	if inv: g.robot.apagado = true; s.pa.X.vida = 0.0
	await seg(.6)
	if not inv: ok(g.red.otros.values()[0].caido, "ve al compañero apagado"); g.red.da_pila(g.red.otros.keys()[0], Robot.nueva("comun"))
	else: await espera(func(): return not g.caido(), "revive con la pila que le puso el otro")
	await juntos("k")
	if inv: g.cerrar_dia()
	await espera(func(): return S.day == 2 and S.phase == "pre", "cierran el día: día %d" % S.day); await seg(.6)
	if not inv: S.raidAt = 0
	await comparar("mañana", ["S", "X", "furn", "boxes", "staff", "dirt", "cust", "foes", "pa"]); print("      ", N, ": ", g.red.enviados / 1024, " KB enviados")
	if inv: g.red.salir(); ok(not g.sim.remoto and g.sim.S.lvl == 1, "vuelve a su propia partida")
	else: await espera(func(): return g.red.otros.is_empty(), "se entera de que se fue")
	await juntos("m") # vuelve a entrar y al anfitrión se le corta todo de golpe
	if inv: g.red.unirse("127.0.0.1"); await espera(func(): return g.red.modo == "invitado", "vuelve a entrar", 20); await juntos("n"); await espera(func(): return g.red.modo == "" and not g.sim.remoto, "se corta la conexión y vuelve a lo suyo sin colgarse", 40)
	else: await espera(func(): return g.red.hay(), "vuelve el invitado", 20); await juntos("n"); g.red.par.close(); g.red.cortar()
	await seg(.3); var f := FileAccess.open("user://red_listo_%d" % int(inv), FileAccess.WRITE); f.store_string(str(mal)); f.close()
	if not inv:
		var h := Time.get_ticks_msec() + 8000
		while not FileAccess.file_exists("user://red_listo_1") and Time.get_ticks_msec() < h: await process_frame
		var m2: int = int(FileAccess.get_file_as_string("user://red_listo_1")) if FileAccess.file_exists("user://red_listo_1") else 99; print("Todo bien" if mal + m2 == 0 else "%d fallas acá, %d en el invitado" % [mal, m2])
		if OS.is_process_running(hijo): OS.kill(hijo)
	quit(mal)
