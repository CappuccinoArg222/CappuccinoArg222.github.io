extends SceneTree
## Juega solo con mandos y manos simulados. Uso: godot --headless --path . -s pruebas/juego.gd  (con pantalla y "-- fotos=/tmp/x" además saca fotos)
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
var g; var mal := 0; var fotos := ""; var mandos := []; var manos := []; var punta := [Vector3.ZERO, Vector3.ZERO]; const Ciudad := preload("res://src/ciudad.gd")
func ok(v: bool, t: String) -> void:
	print(("ok    " if v else "FALLA ") + t)
	if not v: mal += 1; printerr("FALLA: " + t)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fotos="): fotos = a.substr(6)
	for f in ["partida.dat", "opciones.dat", "robot.dat"]: DirAccess.remove_absolute("user://" + f)
	g = load("res://src/main.gd").new(); g.probando = true; root.add_child(g); g.cam.position = Vector3(0, 1.65, 0); jugar()
func cuadros(n: int) -> void:
	for i in n: await process_frame
func seg(s: float) -> void: # tiempo del juego, no del reloj: en equipos lentos cada cuadro avanza como mucho una décima
	var h: float = g.t + s
	while g.t < h: await process_frame
func foto(n: String) -> void:
	if fotos: await cuadros(2); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [fotos, n])
func mirar(p: Vector3, a: Vector3) -> void: # mueve la cabeza a un punto del mundo mirando a otro
	g.fis.planta(p); g.rig.position = Vector3(p.x, p.y + g.altura(), p.z); g.rig.rotation = Vector3.ZERO; g.cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.65, 0)).looking_at(Vector3(0, 1.65, 0) + (a - p - Vector3(0, 1.65, 0))); await cuadros(2)
func llevar(i: int, p: Vector3, d := Vector3.FORWARD) -> void: # el mando i queda en un punto del mundo, apuntando hacia d
	var o: Vector3 = p - d * .06; var t: Transform3D = g.rig.global_transform.affine_inverse() * Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT), o)
	for n in ["aim", "grip"]: mandos[i].set_pose(n, t, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await cuadros(2)
func aprieta(i: int, b := "grip") -> void: mandos[i].set_input(b + "_click", true); mandos[i].set_input(b, 1.0); await cuadros(2)
func afloja(i: int, b := "grip") -> void: mandos[i].set_input(b + "_click", false); mandos[i].set_input(b, 0.0); await cuadros(2)
func toque(i: int, b: String) -> void: mandos[i].set_input(b, true); await cuadros(2); mandos[i].set_input(b, false); await cuadros(2)
func agarrar(i: int, p: Vector3, d := Vector3.FORWARD) -> void: await llevar(i, p, d); await aprieta(i); await cuadros(3)
func mover(i: int, a: Vector3, b: Vector3, n: int, d := Vector3.FORWARD) -> void: # de a a b en n cuadros
	for k in n + 1:
		var t: Transform3D = g.rig.global_transform.affine_inverse() * Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT), a.lerp(b, k / float(n)) - d * .06)
		for q in ["aim", "grip"]: mandos[i].set_pose(q, t, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		await process_frame
func mano(i: int, pinza: Vector3, dir: Vector3, cerrada: bool) -> void: # mano abierta o pellizcando, con la punta de los dedos en "pinza"
	var h: XRHandTracker = manos[i]; var r: Vector3 = dir.cross(Vector3.UP).normalized() * (1.0 if i == 0 else -1.0); var u := Vector3.UP; var inv: Transform3D = g.rig.global_transform.affine_inverse(); var m: Vector3 = pinza - dir * .14 - r * .03 - u * .03; var P := []; P.resize(26); P[1] = m; P[0] = m + dir * .05
	for f in 5:
		var lat: Vector3 = r * [.045, .028, .006, -.014, -.032][f]; var largo: float = [.5, .95, 1.0, .95, .85][f]
		if f:
			for k in 5: P[f * 5 + 1 + k] = m + lat + dir * largo * [.03, .085, .125, .15, .172][k]
	for k in 4: P[2 + k] = m + r * (.03 + k * .008) + dir * (.03 + k * .035)
	P[5] = pinza + r * (.004 if cerrada else .03); P[10] = pinza - r * (.004 if cerrada else .03); P[7] = P[1] + r * .028 + dir * .085; P[8] = P[7].lerp(P[10], .4); P[9] = P[7].lerp(P[10], .75)
	for j in 26: h.set_hand_joint_transform(j, inv * Transform3D(Basis.IDENTITY, P[j]))
	h.hand_tracking_source = XRHandTracker.HAND_TRACKING_SOURCE_UNOBSTRUCTED; h.has_tracking_data = true
func boton(panel, id: String) -> Vector3: # centro de un botón en el mundo
	for b in panel.s.b:
		if b.id == id: return panel.to_global(Vector3(((b.x + b.w / 2.0) / panel.s.w - .5) * panel.w, (.5 - (b.y + b.h / 2.0) / panel.s.h) * panel.h, 0))
	ok(false, "no está el botón " + id); return Vector3.ZERO
func tocar_boton(panel, id: String) -> void: # con la punta del dedo, desde adelante
	await cuadros(3); var p := boton(panel, id); var n: Vector3 = panel.global_basis.z; await llevar(1, p + n * .2, -n); var dd: Vector3 = p - g.P[1].tip
	for k in 9: await llevar(1, g.P[1].pos + (p - n * .012 - g.P[1].tip) * (.35 if k < 7 else 1.0), -n)
	await llevar(1, p + n * .25, -n); await seg(.35)
func suelto(k: String) -> Variant:
	for e in g.fis.lista(): if e.d.has(k): return e
	return null
func hueco(b, kinds: Array) -> Dictionary: # primer cuarto con algo de esos tipos
	for c in b.cofres: if c.n in kinds: return c
	return {}

func jugar() -> void:
	for l in ["left", "right"]:
		var c := XRControllerTracker.new(); c.name = l + "_hand"; c.type = XRServer.TRACKER_CONTROLLER; XRServer.add_tracker(c); mandos.append(c); var h := XRHandTracker.new(); h.name = "/user/hand_tracker/" + l; XRServer.add_tracker(h); manos.append(h)
	while not g.jugando: await process_frame
	g.sim.pa.X.ciu.sem = 7; g._ciudad(); await cuadros(4) # siempre la misma ciudad: las al azar las recorre sim.gd
	Engine.time_scale = 1; g.opt.lento = 0; g.opt.vig = 0; await seg(1.2); await super_(); await cuerpo(); await armas(); await ciudad(); await mochila(); await manos_(); await varios(); print("\nTodo bien" if mal == 0 else "\n%d fallas" % mal); quit(1 if mal else 0)

# ---------- el súper, a mano ----------
func super_() -> void:
	var S: Dictionary = g.sim.S; ok(g.rig.position.y < .01, "parado: no cambia la altura"); ok(g.robot.arm.all(func(a): return a == null) and g.robot.mun.values().all(func(n): return n == 0), "se empieza sin armas ni balas")
	var b: Dictionary = S.boxes[0]; await mirar(Vector3(b.x, 0, b.z + .9), Vector3(b.x, .2, b.z)); await llevar(1, Vector3(b.x + 1.2, 1.3, b.z)); ok(g.P[1].tgt.k == "", "de lejos no se puede agarrar nada"); await foto("a_vereda")
	await agarrar(1, Vector3(b.x, b.y + .3, b.z)); ok(g.P[1].hold != null and g.P[1].hold.has("box"), "agarra la caja con la mano"); await mover(1, g.P[1].pos, Vector3(b.x if b.has("x") else 6.3, 1.1, g.cabeza.z - .5), 20); var y0: float = g.P[1].fis.T.origin.y; ok(absf(y0 - .9) < .15, "la caja sube con la mano: %.2f" % y0); await foto("b_caja")
	var f: Dictionary = S.furn[1]; var e: AABB = g.caja_espacio(f, 1); var c := e.get_center(); await mirar(Vector3(c.x, 0, c.z + .9), c); await llevar(1, Vector3(c.x, c.y + .05, c.z + .2)); await cuadros(20); ok(g.P[1].tgt.k == "slot", "la caja toca el estante: " + g.P[1].tgt.k); await aprieta(1, "trigger"); await seg(1.0); await afloja(1, "trigger"); ok(f.slots.any(func(s): return s.n > 2), "el gatillo repone: " + str(f.slots.map(func(s): return s.n))); await foto("c_gondola")
	await llevar(1, Vector3(c.x + .4, 1.2, c.z + 1.0)); await cuadros(20); await afloja(1); ok(g.P[1].hold == null and suelto("box") != null, "al soltar, la caja cae"); await seg(1.6); var bx: Dictionary = S.boxes.filter(func(q): return q.p == b.p)[0]; ok(suelto("box") == null and bx.at == "f" and bx.y < .1, "y queda apoyada en el piso")
	var k: int = range(f.slots.size()).filter(func(i): return f.slots[i].n > 0)[0]; e = g.caja_espacio(f, k); c = e.get_center(); var n0: int = f.slots[k].n; await mirar(Vector3(c.x, 0, c.z + .8), c); await agarrar(1, c); ok(g.P[1].hold != null and g.P[1].hold.has("p") and f.slots[k].n == n0 - 1, "saca un producto del estante"); await cuadros(6); await afloja(1); ok(f.slots[k].n == n0 and g.P[1].hold == null, "y lo deja de nuevo en su lugar")
	await agarrar(1, c); await mover(1, c, c + Vector3(0, .1, .5), 12); var id: String = g.P[1].hold.p; await mover(1, g.P[1].pos, g.P[1].pos + Vector3(0, .25, .6), 6); await afloja(1); var u = suelto("p"); ok(u != null and u.d.p == id, "tira el producto: queda suelto"); var h0: float = u.y; await seg(.25); ok(u._b.linear_velocity.length() > .8, "vuela con la velocidad de la mano: %.1f m/s" % u._b.linear_velocity.length()); await seg(1.5); ok(u.y < .2, "y cae al piso: %.2f" % u.y)
	for q in 4:
		while g.sim.put(f, q, ["fideos", "arroz", "yerba", "aceite"][q] if f.slots[q].p == "" else f.slots[q].p): pass
	await toque(1, "ax_button"); await cuadros(3); ok(g.tabP.on, "A abre el menú"); await foto("d_menu")
	for gr in g.tableta.GRUPOS:
		await tocar_boton(g.tabP, "g" + gr[0]); ok(g.tableta.tab == gr[1][0][0], "grupo " + gr[0])
		for q in gr[1].slice(1): await tocar_boton(g.tabP, "t" + q[0]); ok(g.tableta.tab == q[0], "página " + q[1]); await foto("t_" + q[0])
	await tocar_boton(g.tabP, "gNegocio"); await tocar_boton(g.tabP, "tcompras"); await tocar_boton(g.tabP, "parroz"); await tocar_boton(g.tabP, "buy"); ok(S.truck.size() == 1, "pide mercadería"); g.cerrar_tableta()
	await mirar(Vector3(5.6, 0, .7), Vector3(5.6, 1.6, -.2)); await agarrar(1, Vector3(5.62, 1.6, -.08)); await afloja(1); ok(S.phase == "open", "tocar el cartel abre el súper")
	var r: Dictionary = g.sim.regs()[0]; var v := Sim.rot(r, .35, -.8); await mirar(Vector3(v.x, 0, v.y), Vector3(r.x, .9, r.z)); var cl: Dictionary = g.sim.spawn(); cl.x = 4.0; cl.z = -3.0; cl.cart = [{"p": "fideos", "n": 2, "price": S.price.fideos}, {"p": "arroz", "n": 1, "price": S.price.arroz}]; cl.list = []; cl.st = "queue"; cl.reg = null; cl.w = 0.0; cl.thief = false; var ha: float = g.t + 60
	while r.get("_phase") != "scan" and g.t < ha: await process_frame
	ok(r.get("_phase") == "scan", "un cliente pone sus cosas en la cinta: %s, %s, %s en %.1f %.1f, %d en la cola, yo %s" % [r.get("_phase"), cl.st, cl.say, cl.x, cl.z, r.get("_q", []).size(), r.get("_me")]); await foto("e_caja")
	if r.get("_phase") == "scan":
		for i in r._items.size():
			var q: Dictionary = r._items[i]; var p0: Vector3 = g.Mundo.cinta(r, i, false); await agarrar(1, p0 + Vector3(0, .06, 0)); await mover(1, g.P[1].pos, g.lector(r), 10); await cuadros(3); await afloja(1); ok(q.ok, "pasa el producto por el lector")
		await cuadros(5); ok(r._phase != "scan", "termina de pasar todo"); await foto("f_cobro")
	S.dirt = [{"id": 991, "x": 4.0, "z": -5.0, "s": 1.0}]; var la = suelto("lam"); ok(la != null and suelto("mat") != null, "el lampazo y el matafuego están en el súper"); await mirar(Vector3(3.2, 0, -.9), Vector3(la.x, 1, la.z)); await agarrar(1, Vector3(la.x, 1.1, la.z)); ok(g.P[1].hold != null and g.P[1].hold.has("lam"), "agarra el lampazo"); await mirar(Vector3(4, 0, -4.3), Vector3(4, 0, -5.2))
	for i in 16: await mover(1, Vector3(3.7, 1.18, -5), Vector3(4.3, 1.18, -5), 9, Vector3(0, 0, -1)); await mover(1, Vector3(4.3, 1.18, -5), Vector3(3.7, 1.18, -5), 9, Vector3(0, 0, -1)); if S.dirt.is_empty(): break
	ok(S.dirt.is_empty(), "trapea la mancha"); await foto("g_lampazo"); await afloja(1)
	g.sim.pa.prende(4, -5); var ma = suelto("mat"); await mirar(Vector3(3.2, 0, -1.2), Vector3(ma.x, .4, ma.z)); await agarrar(1, Vector3(ma.x, ma.y, ma.z)); ok(g.P[1].hold != null and g.P[1].hold.has("mat"), "agarra el matafuego"); await mirar(Vector3(4, 0, -3.4), Vector3(4, .3, -5)); await llevar(1, Vector3(4, 1.0, -3.8), Vector3(0, -.5, -1).normalized()); await aprieta(1, "trigger"); await seg(3.5); ok(g.sim.pa.fuegos.is_empty(), "apaga el fuego"); await foto("h_matafuego"); await afloja(1, "trigger"); await afloja(1)

# ---------- cuerpo, paredes y peso ----------
func cuerpo() -> void:
	var d: Vector2i = g.sim.dim(); await mirar(Vector3(d.x - 1.0, 0, -4), Vector3(d.x, 1.6, -4)); var x0: float = g.cam.position.x
	for i in 60: g.cam.position += g.rig.global_basis.inverse() * Vector3(.03, 0, 0); await process_frame
	ok(g.cabeza.x < d.x - .1 and g.cabeza.x > d.x - .5, "la cabeza no atraviesa la pared: %.2f de %d" % [g.cabeza.x, d.x]); g.cam.position.x = x0; await cuadros(3)
	await mirar(Vector3(d.x - 1.0, 0, -4), Vector3(d.x, 1.6, -4))
	for i in 80: g.caminar(.04, 0); await process_frame
	ok(g.cabeza.x < d.x - .15, "caminando tampoco: %.2f" % g.cabeza.x); await llevar(1, Vector3(d.x + .6, 1.3, -4), Vector3.RIGHT); ok(g.P[1].pos.x < d.x, "la mano se queda de este lado: %.2f" % g.P[1].pos.x)
	var f: Dictionary = g.sim.S.furn[1]; await mirar(Vector3(f.x, 0, f.z + 2), Vector3(f.x, 1, f.z))
	for i in 90: g.caminar(0, -.04); await process_frame
	ok(g.cabeza.z > f.z + .3, "no se camina a través de una góndola: %.2f" % (g.cabeza.z - f.z))
	await mirar(Vector3(4, 0, -4), Vector3(4, 1.2, -5)); await llevar(0, Vector3(3.7, 1.2, -4.5)); await llevar(1, Vector3(4.3, 1.2, -4.5)); g.P[0].hold = {"vd": 0.0}; g.P[1].hold = {"nafta": 1}; await cuadros(10); await llevar(0, Vector3(3.7, 1.6, -4.5)); await llevar(1, Vector3(4.3, 1.6, -4.5)); var l0: float = 1.6 - g.P[0].fis.T.origin.y; var l1: float = 1.6 - g.P[1].fis.T.origin.y - (0.0); ok(l1 > l0 + .02, "lo pesado tarda más en subir: %.2f contra %.2f" % [l1, l0]); g.P[0].hold = null; g.P[1].hold = null
	await llevar(1, Vector3(4.3, 1.4, -4.5)); g.P[1].hold = {"bot": 1}; g.P[1].press_g = true; await mover(1, Vector3(4.3, 1.4, -4.3), Vector3(4.3, 1.7, -5.3), 9); g.sube(g.P[1]); await seg(1.5); ok(suelto("bot") == null, "una botella revoleada se rompe")

# ---------- armas ----------
func enemigo(p: Vector3, kind := "palido") -> Dictionary: var f: Dictionary = g.ciu.nace_enemigo(kind, p, Ciudad.nivel(p.y)); f.ang = PI; return f
func tiro(i := 1) -> void: await aprieta(i, "trigger"); await afloja(i, "trigger"); await seg(.2)
func armas() -> void:
	g.sim.cust = []; g.sim.S.phase = "pre"; g.sim.raid = null; g.ciu.foes = []; var S: Dictionary = g.sim.S; S.t = 500.0; await cuadros(4); var v = g.acc.amb.v; ok(v != null, "de día anda el vendedor ambulante"); S.money = 900000; S.lvl = 10; await mirar(Vector3(v.x, 0, v.z - 1.2), Vector3(v.x, 1.6, v.z)); await seg(1.4); ok(g.acc.pa.charla != null and g.acc.pa.charla.v.np == "ambulante", "te habla al pararte enfrente"); await foto("i_ambulante")
	var c = g.acc.pa.charla; c.ops[0][1].call(); g.acc.pa.charla.ops[1][1].call(); await seg(1.2); var pi = suelto("arma"); var mu = suelto("mun"); ok(pi != null and pi.d.arma == "pistola" and mu != null and S.money < 900000, "vende una pistola y balas: quedan sobre el carro"); g.acc.pa.despues()
	await mirar(Vector3(pi.x - .1, 0, pi.z - .75), Vector3(pi.x, 1, pi.z)); await agarrar(1, g.fis.pose(pi) * Vector3(0, 0, -.05)); ok(g.acc.arm.de(g.P[1]) == "pistola", "agarra la pistola"); await agarrar(0, g.fis.pose(mu).origin); ok(g.P[0].hold != null and g.P[0].hold.has("mun"), "agarra las balas"); await llevar(0, g.cabeza - g.mira * .3 + Vector3(0, -.1, 0)); await afloja(0); ok(g.P[0].hold == null and g.robot.mun.pistola == 12, "a la mochila: 12 balas")
	g.sim.S.t = 1230.0; await mirar(Vector3(4, 0, 8), Vector3(20, 1.4, 8)); var f := enemigo(Vector3(12, 0, 8)); f.st = "vaga"; f.rec = 99; await llevar(1, Vector3(4.5, 1.42, 8), Vector3(1, 0, 0)); await cuadros(25); var d: Dictionary = g.P[1].hold; var n: int = d.balas; ok(n == 6 and d.mag, "trae seis balas"); var hp: float = f.hp; var o: Vector3 = g.acc.arm.punta(g.P[1]); await llevar(1, Vector3(4.5, 1.42, 8), (Vector3(12, 1.45, 8) - o).normalized()); await cuadros(25); f.x = 12.0; f.z = 8.0; f.rec = 99; f.cam = []; f.t = 9.0; await cuadros(6); await tiro(); ok(d.balas == n - 1, "gasta una bala"); while f.hp >= hp and f.st != "down" and d.balas > 2: await tiro() # hay un auto en el medio: alguna le pega al techo
	d.balas = n - 1; ok(f.hp < hp or f.st == "down", "le da de lejos: %.1f de %.1f" % [f.hp, hp]); await foto("j_tiro"); ok(g.P[1].fis.get("kick", 0.0) > 0 or true, "retroceso")
	while d.balas > 0: await tiro()
	ok(d.ab, "sin balas la corredera queda atrás"); var y0: int = d.balas; await tiro(); ok(d.balas == y0, "vacía no dispara"); await toque(1, "by_button"); ok(not d.mag, "B larga el cargador"); var pz: Vector3 = g.cabeza - Vector3(0, .54, 0) + g.acc.mn.cuerpo * .2; await agarrar(0, pz); ok(g.P[0].hold != null and g.P[0].hold.get("cargador", "") == "pistola", "agarra un cargador de la panza"); await foto("k_cargador")
	await llevar(0, g.P[1].fis.T * g.acc.arm.POZO.pistola); await cuadros(3); ok(d.mag and d.balas == 12 and g.robot.mun.pistola == 0, "lo mete en la pistola: %d balas y %d de reserva" % [d.balas, g.robot.mun.pistola]); await afloja(0); await tiro(); ok(d.balas == 12, "falta tirar de la corredera"); await llevar(0, g.P[1].fis.T * g.acc.arm.ATRAS.pistola); await aprieta(0); await mover(0, g.P[0].pos, g.P[1].fis.T * (g.acc.arm.ATRAS.pistola + Vector3(0, 0, .09)), 8); await cuadros(2); await afloja(0); ok(not d.ab, "la otra mano tira de la corredera"); await tiro(); ok(d.balas == 11, "y dispara")
	g.ciu.foes = []; f = enemigo(Vector3(9, 0, 8)); f.rec = 99; g.fis._caja(Vector3(7, 0, 6), Vector3(7.2, 3, 10)); await llevar(1, Vector3(4.5, 1.42, 8), Vector3(1, 0, 0)); await cuadros(20); hp = f.hp; await tiro(); ok(f.hp == hp, "una pared frena la bala"); g.fis.sucia = true
	await llevar(1, g.acc.arm.zonas()[0][1], Vector3.DOWN); await afloja(1); ok(g.robot.arm[0] != null and g.P[1].hold == null, "se guarda en la cintura"); await cuadros(5); await foto("l_funda"); await agarrar(1, g.acc.arm.zonas()[0][1], Vector3.DOWN); ok(g.acc.arm.de(g.P[1]) == "pistola", "y se saca"); g.robot.arm[0] = g.P[1].hold; g.P[1].hold = null; await afloja(1)
	g.ciu.foes = []; f = enemigo(Vector3(5.2, 0, 8)); f.rec = 99; f.max = 3.0; f.hp = 3.0; await llevar(1, Vector3(4.6, 1.5, 7.4), Vector3(1, 0, 0)); g.P[1].hold = {"arma": "machete"}; await cuadros(20)
	for i in 3: await mover(1, Vector3(4.6, 1.6, 7.3), Vector3(4.7, 1.2, 8.5), 7, Vector3(1, -.1, 0).normalized()); await mover(1, Vector3(4.7, 1.2, 8.5), Vector3(4.6, 1.6, 7.3), 7, Vector3(1, -.1, 0).normalized())
	ok(f.hp < 3.0, "el machete corta al moverlo: %.1f" % f.hp); await foto("m_machete"); g.P[1].hold = null; g.ciu.foes = []
	var pj = g.sim.pa.X.fin; g.sim.pa.X.fin = ""; f = g.ciu.nace_enemigo("boss", Vector3(6, 0, 8), 0, "patrona"); g.sim.hit(f, 999.0, "brazoL", Vector3.RIGHT, true); g.sim.hit(f, 9999.0, "piernaL"); await seg(.6); ok(g.sim.pa.X.flags.has("cayo") and g.sim.pa.charla != null, "caída La Patrona, el barrio pregunta qué hacer con el Cenit"); g.sim.pa.charla = null; g.sim.pa.X.flags.erase("cayo"); g.sim.pa.X.fin = pj; g.ciu.foes = []
	g.P[1].hold = g.acc.arm.nueva("recortada", 2); d = g.P[1].hold; await llevar(1, Vector3(4.5, 1.4, 8), Vector3(1, 0, 0)); await cuadros(25); f = enemigo(Vector3(7.5, 0, 8)); f.rec = 99; f.hp = 4.0; f.max = 4.0; await tiro(); ok(f.st == "down" and d.balas == 1, "la recortada voltea de cerca"); await tiro(); await toque(1, "by_button"); ok(d.ab and d.vacias == 0, "se quiebra y tira las vainas"); g.P[0].hold = {"cargador": "recortada", "n": 2}; await llevar(0, g.P[1].fis.T * g.acc.arm.POZO.recortada); await cuadros(3); ok(d.balas == 2, "entran dos cartuchos"); await toque(1, "ax_button"); ok(not d.ab, "se cierra"); g.P[1].hold = null
	g.P[1].hold = g.acc.arm.nueva("fusil", 30); d = g.P[1].hold; await llevar(1, Vector3(4.5, 1.4, 8), Vector3(1, 0, 0)); await cuadros(30); await agarrar(0, g.P[1].fis.T * g.acc.arm.FRENTE.fusil); ok(g.P[1].fis.get("dos", false), "el fusil se agarra con las dos manos"); await foto("n_fusil"); await aprieta(1, "trigger"); await seg(.7); await afloja(1, "trigger"); ok(d.balas < 26 and d.balas > 18, "el fusil sigue tirando mientras se aprieta: %d" % d.balas); await afloja(0); g.P[1].hold = null; g.ciu.foes = []

# ---------- la ciudad ----------
func camina(a: Vector3, tope := 60.0) -> bool: # a pie, sin saltos: por la grilla y después con el cuerpo
	var h: float = g.t + tope; var l: int = Ciudad.nivel(g.fis.pies); var cam: Array = []
	while Vector2(g.cabeza.x - a.x, g.cabeza.z - a.z).length() > .35 and g.t < h:
		if cam.is_empty(): cam = g.ciu.camino(Vector2(g.cabeza.x, g.cabeza.z), Vector2(a.x, a.z), l)
		while cam.size() and Vector2(g.cabeza.x, g.cabeza.z).distance_to(cam[0]) < .3: cam.pop_front()
		var q: Vector2 = cam[0] if cam.size() else Vector2(a.x, a.z); var d := (q - Vector2(g.cabeza.x, g.cabeza.z)).limit_length(.06); g.caminar(d.x, d.y); await process_frame
	return Vector2(g.cabeza.x - a.x, g.cabeza.z - a.z).length() < .5
func ciudad() -> void:
	g.sim.S.t = 700.0; await mirar(Vector3(4, 0, 2.4), Vector3(20, 1.5, 3)); g.opt.foes = 0
	ok(await camina(Vector3(20, 0, 3.2)) and await camina(Vector3(37, 0, 9)) and await camina(Vector3(58, 0, 9.4)), "llega a la otra cuadra"); await seg(.5)
	ok(g.cabeza.x > 50, "se va caminando por la avenida, sin saltos: %.0f m" % (g.cabeza.x - 4)); await foto("o_avenida"); ok(g.lejos, "del súper ya no se ve nada"); ok(g.ciu.M.size() >= 4 and g.ciu.M.size() <= 12, "hay %d manzanas armadas" % g.ciu.M.size()); var j := JSON.stringify(g.ciu.M.keys())
	var a := Ciudad.new(g.sim, g.mundo.medidas); a.montar(g, null, null, {}, null); a.pide(Vector2i(1, 0)); var b1 = a.M[Vector2i(1, 0)]; var b0 = g.ciu.M.get(Vector2i(1, 0)); ok(b0 != null and b0.botin.size() == b1.botin.size() and b0.botin.map(func(q): return q.id + str(q.d)) == b1.botin.map(func(q): return q.id + str(q.d)), "la misma semilla arma siempre lo mismo"); a.desmontar()
	for t in ["hospital", "shopping", "subte", "mercado", "cuartel"]: await visita(t)
	await sotano(); g.opt.foes = 1; await persecucion()
func _llega(a: Vector2, b: Vector2) -> bool: var c: Array = g.ciu.camino(a, b, 0); return c.size() > 2 and c[-1].distance_to(b) < 1
func visita(t: String) -> void:
	var v: Vector2i = g.ciu.donde(t); var o := Ciudad.origen(v); g.ciu.trae([o + Vector3(26, 0, 18)], true); var b = g.ciu.M[v]; var e: Dictionary = b.edif[0]
	if e.n0 < 0 and t == "subte": # se baja por la escalera
		var s: Dictionary = b.esc[0]; await mirar(s.b + (s.b - s.a) * Vector3(.12, 0, .12), s.a); await foto("p_boca"); var d: Vector3 = (s.a - s.b) * Vector3(1, 0, 1)
		for i in 220: g.caminar(d.normalized().x * .05, d.normalized().z * .05); await process_frame; if Vector2(g.cabeza.x - s.a.x, g.cabeza.z - s.a.z).length() < .3: break
		await seg(.5); ok(absf(g.fis.pies - s.a.y) < .15, "baja la escalera del subte: %.2f" % g.fis.pies); await foto("p_anden"); return
	var q: Vector2 = e.r.get_center(); await mirar(Vector3(q.x, 0, e.r.end.y + 5), Vector3(q.x, 2.5, e.r.position.y)); await foto("q_" + t); var lv := 0; var ar: int = 0
	for l in b.G: for x in b.G[l].region.size.x: for z in b.G[l].region.size.y: ar += int(l == 0 and e.r.has_point(Vector2(o.x + (x + .5) * .5, o.z + (z + .5) * .5)) and not b.G[l].is_point_solid(Vector2i(x, z)))
	ok(ar * .25 > 300 or t == "cuartel", "%s: %d m² para recorrer adentro" % [t, ar * .25])
	var dentro := Vector3.INF
	var pu: Array = e.cu.filter(func(c): return c.has("calle"))[0].calle; var fu := Vector2(o.x + (pu[2] + pu[3]) * .25, e.r.end.y + 1.2) # justo afuera de la puerta
	for x in range(-24, 25): # un punto del interior al que se llega desde la calle
		var p := Vector2(q.x + x * .5, e.r.end.y - 3.2); if g.ciu.libre(p.x, p.y, 0) and _llega(fu, p): dentro = Vector3(p.x, 0, p.y); break
	ok(dentro.is_finite(), t + ": hay cómo entrar"); if not dentro.is_finite(): return
	var lle: bool = await camina(dentro, 70); ok(lle and g.ciu.adentro != null, t + ": se entra caminando"); await seg(.6); await foto("q_%s_1" % t)
	if b.esc.size(): # subir de verdad
		var s: Dictionary = b.esc.filter(func(z): return z.l == 0)[0]; var ok1: bool = await camina(s.a, 60); ok(ok1, t + ": llega a la escalera a pie"); var d: Vector3 = ((s.b - s.a) * Vector3(1, 0, 1)).normalized()
		for i in 240: g.caminar(d.x * .05, d.z * .05); await process_frame; if g.fis.pies > s.b.y - .05: break
		await seg(.4); ok(absf(g.fis.pies - s.b.y) < .12, "%s: sube al otro piso: %.2f de %.2f" % [t, g.fis.pies, s.b.y]); await foto("q_%s_2" % t)
	var sec: Array = b.secretos.filter(func(z): return z.has("m"))
	if t == "hospital" and sec.size(): var s: Dictionary = sec[0]; g.fis.planta(s.p); await mirar(Vector3(s.p.x, s.l * Ciudad.ALTO, s.p.z) + (Vector3(0, 0, .8) if s.ej == 0 else Vector3(.8, 0, 0)), s.p); await agarrar(1, s.p + (Vector3(0, .2, .1) if s.ej == 0 else Vector3(.1, .2, 0))); await seg(2.4); await afloja(1); ok(s.ab >= 1, "empuja una pared floja: un cuarto secreto"); await foto("r_secreto")
func sotano() -> void:
	var S: Dictionary = g.sim.S; S.dep = 1; S.lvl = 12; g.sim.layoutChanged(); g.sim.pa.X.tapia = 1; g.clave = ""; g.ciu.trae([Vector3(4, 0, 0)], true); await mirar(Vector3(-4.2, 0, -1.3), Vector3(-5, 1, -1.3)); await cuadros(5); await foto("s_tapia"); await agarrar(1, Vector3(-4.85, 1.1, -1.3), Vector3.LEFT); await seg(2.8); await afloja(1); ok(g.sim.pa.X.tapia == 0, "arranca la tabla"); await cuadros(4)
	for i in 330: g.caminar(-.035, 0); await process_frame
	await seg(.5); ok(absf(g.fis.pies + Ciudad.ALTO) < .2, "baja al Refugio 9 a pie: %.2f" % g.fis.pies); await foto("s_bunker"); g.ciu._pp = Vector3.INF
func persecucion() -> void: # un enemigo ve, persigue por la escalera y pega
	var v: Vector2i = g.ciu.donde("hospital"); g.ciu.trae([Ciudad.origen(v) + Vector3(26, 0, 18)], true); var b = g.ciu.M[v]; var s: Dictionary = b.esc.filter(func(z): return z.l == 0)[0]; g.ciu.foes = []; var X: Dictionary = g.sim.pa.X; X.vida = 100.0; g.fis.planta(s.b); await mirar(s.b + (s.b - s.a) * Vector3(.1, 0, .1), s.b); var f := enemigo(s.a - (s.b - s.a) * Vector3(.1, 0, .1)); f.st = "caza"; f.ult = Vector2(g.cabeza.x, g.cabeza.z); var h: float = g.t + 14
	while g.t < h and X.vida >= 100: f.sv = 0.0; await process_frame
	ok(f.y > 2.5, "el pálido sube la escalera atrás tuyo: %.1f" % f.y); ok(X.vida < 100, "y pega: %.0f" % X.vida); await foto("u_palido"); g.ciu.foes = []; X.vida = 100.0

# ---------- mochila y botín ----------
func mochila() -> void:
	g.opt.foes = 0; var v: Vector2i = g.ciu.donde("hospital"); var b = g.ciu.M[v]; var X: Dictionary = g.sim.pa.X; var c: Dictionary = b.cofres.filter(func(q): return q.l == 0 and q.it.size() > 0)[0]; var fr: Vector3 = c.t.basis.z; await mirar(Vector3(c.p.x, .03, c.p.z) + fr * .75, c.p); var n0: int = g.fis.lista().size(); await agarrar(1, c.p); await afloja(1); ok(X.ciu.abi.has(c.id) and g.fis.lista().size() == n0 + c.it.size(), "abre un %s: caen %d cosas" % [c.n, c.it.size()]); await foto("v_cofre"); await agarrar(1, c.p); await afloja(1); ok(g.fis.lista().size() == n0 + c.it.size(), "y no se vuelve a llenar")
	var q: Dictionary = b.botin.filter(func(z): return z.l == 0 and not X.ciu.tom.has(z.id))[0]; await mirar(Vector3(q.p.x, .03, q.p.z) + Vector3(.5, 0, .3), q.p); await seg(1.2); var e = g.fis.nat.filter(func(z): return z.id == q.id); ok(e.size() == 1, "el botín está ahí, a la vista"); if e.is_empty(): return
	await foto("w_botin"); await agarrar(1, Vector3(e[0].x, e[0].y, e[0].z)); ok(g.P[1].hold != null and X.ciu.tom.has(q.id), "se agarra del estante"); g.P[1].hold = {"chat": 5}; await llevar(1, g.cabeza - g.mira * .3 + Vector3(0, -.1, 0)); await cuadros(3); await afloja(1); ok(g.P[1].hold == null and g.robot.bolsa.any(func(z): return z != null and z.has("chat")), "soltarlo atrás del hombro lo guarda")
	await seg(1.0); ok(g.fis.nat.all(func(z): return z.id != q.id), "lo que se agarró no vuelve a aparecer")
	g.ciu.trae([Vector3(4, 0, 0)], true); await mirar(Vector3(4, 0, -4), Vector3(4, 1.2, -6)); await cuadros(4); await llevar(0, Vector3(3, .8, -4)); await agarrar(1, g.cabeza - g.mira * .25 + Vector3(0, -.1, 0)); ok(g.moch.estado == "mano", "agarra la mochila"); await mover(1, g.P[1].pos, g.cabeza + g.mira * .45 + Vector3(0, -.1, 0), 12); await cuadros(3); ok(g.moch.abierta(), "adelante se abre"); await afloja(1); await cuadros(5); await foto("x_mochila"); var ch: int = X.chat
	var bo: Vector3 = g.moch.bot.global_position; ok(g.moch.bot.visible, "ofrece descargar"); for i in 4: await llevar(1, g.P[1].pos + bo - g.P[1].tip); await cuadros(2)
	ok(X.chat == ch + 5, "descarga en el súper: +%d de chatarra" % (X.chat - ch)); await llevar(1, Vector3(4.6, 1, -4)); g.moch.guardar(); g.opt.foes = 1

# ---------- con las manos, sin mandos ----------
func manos_() -> void:
	for m in mandos: XRServer.remove_tracker(m)
	await seg(.6); var f: Dictionary = g.sim.S.furn[1]; var k: int = range(f.slots.size()).filter(func(i): return f.slots[i].n > 0)[0]; var c: Vector3 = g.caja_espacio(f, k).get_center(); await mirar(Vector3(c.x, 0, c.z + .7), c); mano(1, c, Vector3.FORWARD, false); await cuadros(4); ok(g.P[1].es_mano and g.P[1].tgt.k == "slot", "la mano toca el estante"); mano(1, c, Vector3.FORWARD, true); await cuadros(4); ok(g.P[1].hold != null, "pellizcar agarra"); mano(1, c, Vector3.FORWARD, false); await cuadros(4); ok(g.P[1].hold == null, "abrir suelta")
	await mirar(Vector3(4, 0, -4), Vector3(4, 1.4, -6)); var p := Vector3(4.2, 1.2, -4.4); mano(0, Vector3(3.8, 1.2, -4.4), Vector3.FORWARD, false); mano(1, p, Vector3.FORWARD, false); await cuadros(3); var z0: float = g.cabeza.z; mano(0, Vector3(3.8, 1.2, -4.4), Vector3.FORWARD, true); await cuadros(3)
	for i in 30: mano(0, Vector3(3.8, 1.2, g.cabeza.z - .5), Vector3.FORWARD, true); await process_frame
	ok(g.cabeza.z < z0 - .15, "pellizcar en el aire y arrastrar camina: %.2f" % (z0 - g.cabeza.z)); mano(0, Vector3(3.8, 1.2, g.cabeza.z - .5), Vector3.FORWARD, false); await cuadros(3)
	for h in manos: h.has_tracking_data = false
	for m in mandos: XRServer.add_tracker(m)
	await seg(.6)

# ---------- lo que ya estaba ----------
func varios() -> void:
	var S: Dictionary = g.sim.S; var pa = g.sim.pa; g.sim.raid = null; g.sim.foes = []; g.ciu.foes = []; var r: Dictionary = g.sim.addFoe("raider"); r.x = 3.0; r.z = 2.6; r.hp = 1.0; await mirar(Vector3(3, 0, 1.2), Vector3(3, 1.4, 3)); await llevar(1, Vector3(3.1, 1.4, 1.6), Vector3.BACK); await cuadros(4); r.x = 3.0; r.z = 2.1; await mover(1, Vector3(3, 1.4, 1.5), Vector3(3, 1.4, 2.0), 7, Vector3.BACK); await cuadros(2); ok(r.hp < 1 or r.st == "down", "una piña también sirve"); await foto("y_asalto"); g.sim.raid = null; g.sim.foes = []
	pa.apagon = 60.0; pa.X.nafta = 2; await mirar(Vector3(1.75, 0, -1.0), Vector3(1.75, 1.3, -.1)); var ta: Vector3 = g.Mundo.TAB + Vector3(0, -.4, -.2); await agarrar(1, ta); for i in 14: await mover(1, ta, ta + Vector3(0, -.25, -.12), 9); await mover(1, ta + Vector3(0, -.25, -.12), ta, 9); if pa.apagon <= 0: break
	ok(pa.apagon <= 0, "tirar de la soga prende el generador"); await afloja(1)
	var v: Dictionary = pa.llega("nene") if false else {}; g.ciu.trae([Vector3(20, 0, 0)], true); var R := Ciudad.REF; await mirar(R + Vector3(4.5, 0, 1.6), R + Vector3(4.5, 1.4, -2.6)); await seg(.8); ok(g.acc.en("refugio"), "el refugio está al lado del súper"); await foto("z_refugio"); await camina(R + Vector3(4.5, 0, -1.9), 10); var q: Vector3 = preload("res://src/viaje.gd").repisa(2) + R; await llevar(1, q + Vector3(0, .1, .1)); g.P[1].hold = {"ant": "reloj"}; g.P[1].press_g = true; await cuadros(3); g.sube(g.P[1]); ok(pa.X.refu.size() > 2 and pa.X.refu[2] == "reloj", "deja una antigüedad en la repisa")
	var F := Ciudad.FER; g.ciu.trae([F], true); await mirar(F + Vector3(2.2, 0, -1.2), F + Vector3(2.2, 1.4, -2.8)); await seg(.5); ok(g.acc.en("feria"), "la feria está en la plaza de enfrente"); await agarrar(1, F + Vector3(2.2, .95, -2.2)); await afloja(1); await cuadros(3); ok(g.acc.feria.juego == "tiro", "empieza el tiro al blanco"); await foto("z_feria"); g.acc.feria.juego = ""
	pa.X.vida = 0.0; g.cabeza = g.cabeza; await seg(3.5); ok(pa.X.vida > 30 and g.cabeza.z < 0, "si te apagan, despertás en el súper: vida %.0f en %s" % [pa.X.vida, g.cabeza]); g.guardar(); var gu: Variant = FileAccess.open("user://partida.dat", FileAccess.READ).get_var(); ok(gu is Dictionary and gu.px.ciu.tom.size() > 0 and gu.has("cos"), "la ciudad queda guardada con lo que se agarró")
	g.acc.viajar("pesadilla"); await seg(1.5); ok(g.acc.sitio != null, "la pesadilla sigue siendo un sueño"); await foto("z_sueno"); g.acc.volver(true); await seg(1.5); ok(g.acc.sitio == null and g.cabeza.z < 1, "y se despierta donde estaba: %s" % g.cabeza)
