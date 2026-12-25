extends SceneTree
## Juega solo con mandos y manos simulados. Uso: godot --headless --path . -s pruebas/juego.gd  (con pantalla y "-- fotos=/tmp/x" además saca fotos)
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
var g; var mal := 0; var fotos := ""; var mandos := []; var manos := []; var punta := [Vector3.ZERO, Vector3.ZERO]
func ok(v: bool, t: String) -> void:
	print(("ok    " if v else "FALLA ") + t)
	if not v: mal += 1; printerr("FALLA: " + t)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fotos="): fotos = a.substr(6)
	for f in ["partida.dat", "opciones.dat"]: DirAccess.remove_absolute("user://" + f)
	g = load("res://src/main.gd").new(); g.probando = true; root.add_child(g); g.cam.position = Vector3(0, 1.65, 0); jugar()
func cuadros(n: int) -> void:
	for i in n: await process_frame
func seg(s: float) -> void: # tiempo del juego, no del reloj: en equipos lentos cada cuadro avanza como mucho una décima
	var h: float = g.t + s
	while g.t < h: await process_frame
func foto(n: String) -> void:
	if fotos: await cuadros(2); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [fotos, n])
func mirar(p: Vector3, a: Vector3) -> void: # mueve la cabeza a un punto del mundo mirando a otro
	g.rig.position = Vector3(p.x, g.altura(), p.z); g.rig.rotation = Vector3.ZERO; g.cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.65, 0)).looking_at(Vector3(0, 1.65, 0) + (a - p - Vector3(0, 1.65, 0))); await cuadros(2)
func apuntar(i: int, a: Vector3, desde := Vector3.INF) -> void: # el mando i apunta a un punto del mundo
	var o: Vector3 = desde if desde.is_finite() else g.cabeza + g.mira * .3 + g.mira.cross(Vector3.UP) * (.2 if i else -.2) + Vector3(0, -.3, 0); var t: Transform3D = g.rig.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, o).looking_at(a, Vector3.UP if absf((a - o).normalized().y) < .98 else Vector3.RIGHT)
	for n in ["aim", "grip"]: mandos[i].set_pose(n, t, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await cuadros(2)
func gatillo(i: int, seg_ := 0.0) -> void:
	mandos[i].set_input("trigger_click", true); await cuadros(2)
	if seg_: await seg(seg_)
	mandos[i].set_input("trigger_click", false); await cuadros(2)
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
func tocar_boton(panel, id: String) -> void: await cuadros(3); await apuntar(1, boton(panel, id)); await gatillo(1); await cuadros(3)

func jugar() -> void:
	for l in ["left", "right"]:
		var c := XRControllerTracker.new(); c.name = l + "_hand"; c.type = XRServer.TRACKER_CONTROLLER; XRServer.add_tracker(c); mandos.append(c); var h := XRHandTracker.new(); h.name = "/user/hand_tracker/" + l; XRServer.add_tracker(h); manos.append(h)
	while not g.jugando: await process_frame
	Engine.time_scale = 1; await seg(1.2); var S: Dictionary = g.sim.S; ok(g.rig.position.y < .01, "parado: no cambia la altura"); await mirar(Vector3(6.2, 0, 2.6), Vector3(7, .2, .9)); await apuntar(0, Vector3(6, 0, 0)); await foto("a_vereda")
	var b: Dictionary = S.boxes[0]; await apuntar(1, Vector3(b.x, b.y + .16, b.z)); ok(g.P[1].tgt.k == "box", "el rayo ve la caja"); await gatillo(1); ok(g.P[1].hold != null, "agarra la caja"); await foto("b_caja")
	await mirar(Vector3(1, 0, -5.6), Vector3(1, 1, -8)); var f: Dictionary = S.furn[1]; await apuntar(1, Vector3(.5, .7, -7.75)); ok(g.P[1].tgt.k == "slot", "apunta al estante"); await gatillo(1, 1.2); ok(f.slots.any(func(s): return s.n > 2), "repone manteniendo apretado: " + str(f.slots.map(func(s): return s.n))); await foto("c_gondola")
	mandos[1].set_input("grip_click", true); await cuadros(2); mandos[1].set_input("grip_click", false); await cuadros(2); ok(g.P[1].hold == null, "suelta la caja con el agarre")
	for k in 4:
		while g.sim.put(f, k, ["fideos", "arroz", "yerba", "aceite"][k] if f.slots[k].p == "" else f.slots[k].p): pass
	mandos[1].set_input("ax_button", true); await cuadros(2); mandos[1].set_input("ax_button", false); await cuadros(4); ok(g.tabP.on, "A abre la tableta"); await foto("d_tableta")
	for t in ["compras", "precios", "licencias", "muebles", "local", "personal", "mejoras", "banco", "objetivos", "online", "paramo", "taller", "barrio", "viajes", "ajustes"]:
		await tocar_boton(g.tabP, "t" + t); ok(g.tableta.tab == t, "pestaña " + t); await foto("t_" + t)
		if t == "compras": await tocar_boton(g.tabP, "parroz"); await tocar_boton(g.tabP, "buy"); ok(S.truck.size() == 1, "pide mercadería")
	await tocar_boton(g.tabP, "tmuebles"); await tocar_boton(g.tabP, "fgondola"); ok(g.fantasma != null, "elige dónde va la góndola nueva"); await mirar(Vector3(4, 0, -2.6), Vector3(5.3, 0, -5)); await apuntar(1, Vector3(5.2, 0, -5.2)); await cuadros(3); await foto("e_fantasma"); var n: int = S.furn.size(); await gatillo(1); ok(S.furn.size() == n + 1, "ubica el mueble: " + (g.fantasma.err if g.fantasma else "sí"))
	await mirar(Vector3(4.6, 0, -2), Vector3(5.6, 1.6, 0)); await apuntar(1, Vector3(5.62, 1.62, -.13)); ok(g.P[1].tgt.k == "sign", "apunta al cartel"); await gatillo(1); ok(S.phase == "open", "abre el súper")
	# palanca: caminar y girar
	await mirar(Vector3(4, 0, -4), Vector3(4, 1.6, -9)); await apuntar(0, g.cabeza + Vector3(0, -.4, -3)); var z0: float = g.cabeza.z; mandos[0].set_input("primary", Vector2(0, 1)); await seg(.5); mandos[0].set_input("primary", Vector2.ZERO); await cuadros(2); ok(g.cabeza.z < z0 - .4, "camina con la palanca %.2f m" % (g.cabeza.z - z0)); var r0: float = g.rig.rotation.y; mandos[1].set_input("primary", Vector2(1, 0)); await cuadros(3); mandos[1].set_input("primary", Vector2.ZERO); await cuadros(2); ok(absf(g.rig.rotation.y - r0 + PI / 6) < .01, "gira 30 grados")
	# caja
	var c: Dictionary = g.sim.regs()[0]; c._man = null; var v := Sim.rot(c, .35, -.75); await mirar(Vector3(v.x, 0, v.y), Vector3(c.x - .2, .9, c.z)); var espera := 0
	while not c.get("_c") and espera < 6000: g.sim.tick(.05); espera += 1
	await seg(.4); ok(g.regP.on and c.get("_c") != null, "llega un cliente a la caja"); await foto("f_caja"); var tot: int = c._items.size()
	for i in tot: var q: Vector3 = g.mundo.cinta(c, i, false); await apuntar(1, q + Vector3(0, .05, 0)); await gatillo(1); await seg(.35)
	ok(c._phase == "pay", "escanea %d productos" % tot); await cuadros(4); await foto("g_cobro"); var m: int = S.money
	if c._phase == "pay":
		if c._pay.card:
			for ch in str(c._pay.total): await tocar_boton(g.regP, "k%d" % (10 if ch == "0" else int(ch) - 1))
		else:
			var d: int = c._pay.due
			for e in g.cajero.CASH:
				while d >= e[0]: await tocar_boton(g.regP, "d%d" % e[0]); d -= e[0]
		await tocar_boton(g.regP, "ok"); ok(S.money > m, "cobra")
	# manos
	for i in 2:
		for x in ["aim", "grip"]: mandos[i].invalidate_pose(x)
	await mirar(Vector3(4, 0, -4), Vector3(4, 1.6, -9)); var o: Vector3 = g.cabeza + Vector3(-.2, -.35, -.35); mano(0, o, Vector3(0, 0, -1), false); mano(1, g.cabeza + Vector3(.2, -.35, -.35), Vector3(0, 0, -1), false); await cuadros(4); ok(g.P[0].es_mano and g.P[1].es_mano, "detecta las manos"); await foto("h_manos")
	z0 = g.cabeza.z; mano(0, o, Vector3(0, 0, -1), true); await cuadros(3); ok(g.P[0].nav != null, "pellizco en el aire: empieza a arrastrar")
	for i in 25: mano(0, g.rig.to_global(g.rig.to_local(g.cabeza) + Vector3(-.2, -.35, -.35 - minf(.09, i * .01))), Vector3(0, 0, -1), true); await process_frame
	await seg(.4); ok(g.cabeza.z < z0 - .3, "camina arrastrando %.2f m" % (g.cabeza.z - z0)); await foto("i_arrastre"); mano(0, g.rig.to_global(g.rig.to_local(g.cabeza) + Vector3(-.2, -.35, -.35)), Vector3(0, 0, -1), false); await cuadros(4); ok(g.P[0].nav == null, "abre los dedos: se detiene"); r0 = g.rig.rotation.y; var base: Vector3 = g.rig.to_local(g.cabeza) + Vector3(.2, -.35, -.35)
	for i in 30: mano(1, g.rig.to_global(base + Vector3(minf(.16, maxf(0, i - 3) * .01), 0, 0)), g.rig.global_basis * Vector3(0, 0, -1), true); await process_frame
	mano(1, g.rig.to_global(base), g.rig.global_basis * Vector3(0, 0, -1), false); await cuadros(3); ok(absf(g.rig.rotation.y - r0) > .5, "gira arrastrando con la otra mano %.0f grados" % rad_to_deg(g.rig.rotation.y - r0))
	await cuadros(3); g.alternar_tableta(); await cuadros(4); var bp := boton(g.tabP, "tbanco"); var nz: Vector3 = g.tabP.global_basis.z
	for i in 8:
		mano(1, bp, -nz, false); var corr: Vector3 = g.rig.to_local(bp + nz * (.05 - i * .008)) - manos[1].get_hand_joint_transform(10).origin
		for j in 26: var jt: Transform3D = manos[1].get_hand_joint_transform(j); jt.origin += corr; manos[1].set_hand_joint_transform(j, jt)
		await cuadros(2)
	ok(g.tableta.tab == "banco", "toca un botón con el dedo"); await foto("j_dedo"); g.cerrar_tableta()
	# asalto
	S.lvl = 12; g.sim.startRaid(); g.sim.raid.wait = 0; await seg(.3); await mirar(Vector3(4, 0, -3), Vector3(4, 1.4, 3)); mano(1, g.cabeza + Vector3(.2, -.3, .35), Vector3(0, 0, 1), false); espera = 0
	while g.sim.raid and espera < 900:
		espera += 1; var ob = null
		for e in g.sim.foes:
			if e.kind != "bug" and e.st != "down": ob = e; break
		if ob: g.P[1].o = g.cabeza; g.P[1].d = (Vector3(ob.x, 1.1, ob.z) - g.cabeza).normalized(); g.acc.disparar(g.P[1], {"k": "foe", "f": ob, "t": 3.0})
		if espera == 14: await foto("k_asalto")
		g.sim.tick(.02); await process_frame
	ok(S.st.get("raids", 0) == 1, "rechaza el asalto"); g.guardar(); var guardada = FileAccess.open("user://partida.dat", FileAccess.READ).get_var(); ok(guardada.money == S.money and guardada.st.scanned == tot, "guarda y vuelve a leer la partida")
	# sentado
	g.cam.position.y = 1.1; g.recentrar(); await seg(4); ok(absf(g.cam.global_position.y - 1.62) < .02, "sentado: ajusta la altura a %.2f" % g.cam.global_position.y)
	g.cam.position.y = 1.65; g.opt.post = "no"; await aventura()
	print("Todo bien" if not mal else "%d fallas" % mal); quit(1 if mal else 0)

func al(i: int, k: String, a: Vector3) -> bool: await apuntar(i, a); return g.P[i].tgt.k == k
func aventura() -> void: # hablar, revisar, cocinar, noches, armas y viajes, con mandos
	for m in manos: m.has_tracking_data = false
	var s = g.sim; var S: Dictionary = s.S; var pa = s.pa; var X: Dictionary = pa.X; s.cust = []; s.foes = []; s.raid = null; S.raidAt = 0; S.staff = []; pa.agenda = []; S.phase = "open"; S.t = 700.0; S.money = 99999999; S.event = null; await apuntar(0, Vector3(4, 0, -4)); await apuntar(1, Vector3(4, 0, -4)); await seg(.6); ok(not g.P[1].es_mano, "vuelve a los mandos")
	# personaje con historia
	X.np = {}; pa.amigos = []; pa.llega("nene"); var v: Dictionary = pa.amigos[0]; v.x = 2.1; v.z = -1.3; s.dropBox("yerba", 4); await mirar(Vector3(2.4, 0, -3.4), Vector3(v.x, 1.4, v.z)); await seg(.4); ok(await al(1, "npc", Vector3(v.x, 1.2, v.z)), "apunta al personaje"); await gatillo(1); await cuadros(4); ok(g.acc.dlg.on, "se abre el diálogo"); await foto("n_dialogo"); await tocar_boton(g.acc.dlg, "o0"); ok(X.np.nene.paso == 1, "cumple el favor"); await tocar_boton(g.acc.dlg, "o0"); await cuadros(4); ok(not g.acc.dlg.on and v.st == "out", "se despide")
	# trueque: agarrar, mirar de cerca, decidir
	pa.amigos = []; pa.llega("trueque"); v = pa.amigos[0]; v.x = 2.1; v.z = -1.3; v.st = "espera"; await mirar(Vector3(2.4, 0, -2.6), Vector3(v.x, 1.2, v.z)); await seg(.5); ok(await al(1, "obj", g.acc.mano_de(v)), "apunta al objeto"); await foto("n_trueque"); await gatillo(1); ok(g.P[1].hold != null and g.P[1].hold.has("obj"), "agarra el objeto"); await apuntar(1, g.cabeza + g.mira * 2, g.cabeza + g.mira * .32 + Vector3(0, -.06, 0)); await seg(1.6); ok(v.vio >= 1, "ve las pistas de cerca: %.1f" % v.vio); await foto("n_pistas"); await apuntar(1, g.cabeza + g.mira * 2 + Vector3(0, -3, 0)); await gatillo(1); await cuadros(3); ok(g.acc.dlg.on and g.P[1].hold == null, "lo devuelve y decide"); pa.chau(v); pa.amigos = []
	# huerta y cocina
	S.lvl = 20
	S.exp = 6
	s.layoutChanged()
	var h = s.buyFurn("huerta", 5.0, -6.5, 0)
	var c = s.buyFurn("cocina", 8.0, -6.5, 0)
	ok(h != null and c != null, "compra huerta y cocina")
	X.semi.tomate = 3
	await mirar(Vector3(5, 0, -5.1), Vector3(4.6, .4, -6.5))
	var q := Sim.rot(h, -.48, .21)
	ok(await al(1, "cantero", Vector3(q.x, .5, q.y)), "apunta al cantero")
	await gatillo(1)
	ok(h.can[2].s != "", "siembra")
	for i in 4:
		h.can[i].merge({"s": ["papa", "lechuga", h.can[i].s, "zanahoria"][i], "g": (.4 + i * .19) if i != 2 else .97, "w": 1.0 if i != 2 else .1}, true)
	await gatillo(1, .8); ok(h.can[2].w > .6, "riega"); await foto("n_huerta"); h.can[2].g = 1.0; await cuadros(2); await gatillo(1); ok(g.P[1].hold != null and g.P[1].hold.n == 4, "cosecha"); g.P[1].hold = {"p": "fideos", "n": 3}; await mirar(Vector3(8, 0, -5.1), Vector3(7.4, .9, -6.5)); ok(await al(1, "olla", Vector3(7.4, .9, -6.4)), "apunta a la olla"); await gatillo(1); ok(c.oll.i.get("fideos") == 2 and g.P[1].hold.n == 1, "echa lo justo"); g.P[1].hold = {"p": "tomatelata", "n": 1}; await gatillo(1); ok(c.oll.t > 0 and g.P[1].hold == null, "arranca a hervir"); await foto("n_cocina"); c.oll.t = .2; await gatillo(1, .5); await seg(.3); ok(c.pl[1] == 6, "platos listos")
	# mascota
	pa.da({"masc": "perro"}); pa.mascota.x = 5.0; pa.mascota.z = -3.0; await mirar(Vector3(5, 0, -4.2), Vector3(5, .3, -3)); await seg(.3); await apuntar(1, Vector3(pa.mascota.x, .3, pa.mascota.z)); var am: float = X.masc.am; await gatillo(1, .8); ok(X.masc.am > am, "acaricia al perro"); await foto("n_perro")
	# noche: apagón y persiana
	pa.corta(); await mirar(Vector3(2.0, 0, -1.6), Vector3(1.75, 1.1, -.2)); ok(await al(1, "tablero", Vector3(1.75, 1.15, -.2)), "apunta al generador"); await seg(.3); await foto("n_apagon"); X.nafta = 1; await gatillo(1, 5.5); ok(pa.apagon <= 0, "vuelve la luz"); S.phase = "closed"; pa.nocheT = -2; pa.golpes = {"t": 0.0, "ag": 0.0, "pul": 0.0}; await seg(1); await mirar(Vector3(4, 0, -1.7), Vector3(4, 1.2, 0)); ok(await al(1, "persiana", Vector3(4, 1.2, 0)), "apunta a la persiana"); await foto("n_persiana"); await gatillo(1, 9); ok(pa.golpes == null and s.raid == null, "aguanta la persiana"); S.phase = "open"
	# armas: recortada y machete, con cortes
	X.armas = ["rayos", "machete", "recortada"]; X.arma = "recortada"; X.vida = 100.0; s.foes = []; s.raid = {"wait": 999.0, "left": 1, "n": 1, "boss": false, "lost": 0, "j": ""}; await mirar(Vector3(4, 0, -5), Vector3(4, 1.2, -2)); var f: Dictionary = s.addFoe("raider"); f.x = 4.0; f.z = -2.4; f.hp = 40.0; f.max = 12.0; f.st = "loot"; f.t = 9.0; var cor: int = S.st.get("cortes", 0); await seg(.4); await apuntar(1, Vector3(f.x - .19, 1.2, f.z)); await foto("k_recortada")
	for i in 4: await apuntar(1, Vector3(f.x + (-.25 if i % 2 else .25), 1.25 if i < 2 else .4, f.z)); await gatillo(1); await seg(.5)
	ok(S.st.get("cortes", 0) > cor, "la recortada arranca partes: %d" % f.cut); await foto("k_cortes"); s.hit(f, 99, "cabeza", Vector3(0, 0, 1), true); await seg(.9); await foto("k_caido"); ok(g.mundo.manchas.size() > 3, "quedan manchas: %d" % g.mundo.manchas.size()); g.acc.cambia_arma(); g.acc.cambia_arma(); ok(X.arma == "machete", "cambia de arma"); f = s.addFoe("raider"); f.x = g.cabeza.x + .1; f.z = g.cabeza.z + 1.0; f.hp = 9.0; f.max = 9.0; await seg(.3); var hp: float = f.hp
	for i in 12: await apuntar(1, g.cabeza + Vector3(-1.5 + i * .27, -.35, 1), g.cabeza + Vector3(-.5 + i * .09, -.3, .35))
	ok(f.hp < hp, "el machete corta con el movimiento: %.1f" % f.hp); await foto("k_machete"); s.raid = null; s.foes = []; g.opt.gore = 0; g.guardar_opciones(); ok(not g.mundo.gente.gore, "se puede apagar la sangre"); g.opt.gore = 1; g.guardar_opciones()
	# viaje
	S.phase = "pre"; X.salio = 0; S.lvl = 5; X.arma = "rayos"; g.alternar_tableta(); await cuadros(3); await tocar_boton(g.tabP, "tviajes"); await tocar_boton(g.tabP, "vfarmacia"); await seg(1.4); var v2 = g.acc.sitio; ok(v2 != null and v2.k == "farmacia", "viaja a la farmacia"); ok(v2.libre(g.cabeza.x, g.cabeza.z), "llega a un lugar libre"); await foto("v_llegada")
	var co: Dictionary = v2.cofres[0]; await mirar(Vector3(co.px, 0, co.pz), Vector3(co.x, .6, co.z)); ok(await al(1, "cofre", Vector3(co.x, .5, co.z)), "apunta a un cofre"); await foto("v_cofre"); v2.foes = v2.foes.slice(0, 1); await gatillo(1, 1.6); ok(co.ab >= 1, "lo revisa"); var e: Dictionary = v2.foes[0]; e.kind = "palido"; e.max = 4.0; e.hp = 4.0; var cam: Array = v2.camino(v2.yo, Vector2(v2.cofres[-1].px, v2.cofres[-1].pz)); var pt := Vector2(e.x, e.z)
	for i in cam:
		if v2.yo.distance_to(v2.pto(i)) > 2.2 and v2.ve(v2.yo, v2.pto(i)): pt = v2.pto(i); break
	e.x = pt.x; e.z = pt.y; await mirar(Vector3(v2.yo.x, 0, v2.yo.y), Vector3(pt.x, 1.2, pt.y)); await seg(.4); await foto("v_palido"); var n := 0
	while e.st != "down" and n < 40: n += 1; await apuntar(1, Vector3(e.x, 1.2, e.z)); await gatillo(1); await seg(.1)
	ok(e.st == "down", "baja a un pálido"); v2.mochila.append({"p": "agua", "n": 5}); var nb: int = S.boxes.size(); await mirar(Vector3(1.5, 0, 1.5), v2.salida + Vector3(0, 1.1, 0)); ok(await al(1, "salida", v2.salida + Vector3(0, 1.1, 0)), "apunta a la salida"); await gatillo(1); await seg(1.4); ok(g.acc.sitio == null and S.boxes.size() > nb and S.st.exped == 1, "vuelve con el botín"); await cuadros(4); await foto("v_vuelta"); ok(g.acc.puede("farmacia") != "", "una salida por día")
	X.mios = ["reloj", "mate"]; g.cerrar_tableta(); g.acc.viajar("refugio"); await seg(1.4); v2 = g.acc.sitio; ok(v2 != null and v2.k == "refugio", "sube al refugio"); var r: Vector3 = v2.repisa(2); await mirar(Vector3(4.2, 0, -1.4), r); ok(await al(1, "repisa", r + Vector3(0, .1, 0)), "apunta al estante"); await gatillo(1); ok(X.refu.size() == 3 and X.refu[2] == "reloj", "expone un hallazgo"); await foto("v_refugio"); g.acc.volver(true); await seg(1.4); ok(g.acc.sitio == null, "baja del refugio")
	await mirar(Vector3(4, 0, -4), Vector3(4, 1.4, -8)); await seg(.5); await foto("z_final")

