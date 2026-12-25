extends Node3D
## Juego: arranque, manos y mandos, puntería, acciones, movimiento y avisos. Port de super/src/main.js.
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
const Mundo := preload("res://src/mundo.gd")
const Lote := preload("res://src/lote.gd")
const Panel_ := preload("res://src/panel.gd")
const Pantalla := preload("res://src/pantalla.gd")
const Tableta := preload("res://src/tableta.gd")
const Cajero := preload("res://src/cajero.gd")
const Puntero := preload("res://src/puntero.gd")
const Sonido := preload("res://src/sonido.gd")
const Accion := preload("res://src/accion.gd")
const Boca := preload("res://src/boca.gd")
const Robot := preload("res://src/robot.gd")
const Red := preload("res://src/red.gd")
const Moch := preload("res://src/moch.gd")
const Cuerpos := preload("res://src/cuerpos.gd")
static var PARTIDA := "user://partida.dat"; static var OPCIONES := "user://opciones.dat"
const COL := {"ui": "#ffe2a0", "floor": "#a8d84a", "thief": "#ff5a4a", "foe": "#ff5a3a", "dirt": "#8fd4f5"}
var opt := {"move": "smooth", "turn": 30, "vig": 1, "post": "auto", "nav": 1, "zurdo": 0, "dir": "mano", "vel": 1.0, "foes": 1, "gore": 1, "fast": 0, "music": .4, "sfx": .8, "voz": .9, "fund": 1, "lento": 1, "ruta": 1}
var sim: Sim; var mundo := Mundo.new(); var snd := Sonido.new(); var rig := XROrigin3D.new(); var cam := XRCamera3D.new(); var P := []; var tableta := Tableta.new(); var cajero := Cajero.new(); var tabP := Panel_.new(); var regP := Panel_.new(); var barP := Panel_.new(); var watP := Panel_.new(); var paneles := []; var etiquetas: SubViewport; var cuerpos: Cuerpos; var robot: Robot; var red: Red; var moch: Moch; var nombres := []; var ruido := 0.0; var espejo := false; var _cd := 0
var jugando := false; var editar := false; var fantasma = null; var fantasmaM := MeshInstance3D.new(); var ultimo; var cabeza := Vector3(4, 1.65, 2.2); var mira := Vector3.FORWARD; var ojos := 1.65; var calib := 9.0; var clave := ""; var sucio := 2; var precios := true; var itemT := 0.0; var ultCab := Vector3.INF; var ultMira := Vector3.ZERO; var reloj_p = null
var cool := 0.0; var vigA := 0.0; var vineta: MeshInstance3D; var girado := false; var pasoD := 0.0; var avisos := []; var avisoT := 0.0; var aviso := Label3D.new(); var tipT := 3.0; var flot := []; var guardaT := 0.0; var t := 0.0; var pendiente := 0.0; var par := false; var best := {}; var _o := Vector3.ZERO; var _d := Vector3.ZERO
var cartel := Label3D.new(); var telon: MeshInstance3D; var probando := false; var acc: Accion; var deco; var boca := Boca.new(); var remate := 0

# ---------- arranque ----------
func _ready() -> void:
	var au := Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--prueba=")); probando = probando or au.size() > 0
	add_child(rig); rig.add_child(cam); cam.near = .05; cam.far = 130; cam.current = true
	telon = Puntero.plano(QuadMesh.new(), Color("#2a1f14"), 100); telon.mesh.size = Vector2(1.9, .95); telon.position = Vector3(0, 1.35, -1.9); rig.add_child(telon); cartel.position = Vector3(0, 0, .02); cartel.render_priority = 110; cartel.outline_render_priority = 109; cartel.no_depth_test = true; cartel.modulate = Color("#ffb347"); cartel.font_size = 48; cartel.pixel_size = .0018; cartel.width = 950; cartel.autowrap_mode = TextServer.AUTOWRAP_WORD; telon.add_child(cartel); _di("Encendiendo el generador…")
	var xr := XRServer.find_interface("OpenXR")
	if xr and (xr.is_initialized() or xr.initialize()):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); get_viewport().use_xr = true; xr.connect("pose_recentered", func(): calib = 0.0); xr.connect("session_visible", _dormir); xr.connect("session_stopping", _dormir); xr.connect("session_focussed", func(): _despertar())
	elif not probando: _di("No encontré el visor.\nPrendé SteamVR o Quest Link, conectá el visor y abrí el juego de nuevo." if OS.has_feature("pc") else "No encontré el visor. Abrí Súper Apocalipsis desde las Meta Quest."); return
	for _i in 12: await get_tree().process_frame
	Datos.cargar(); add_child(mundo); add_child(snd); await mundo.cargar(_paso); await _paso("Afinando la radio…"); snd.cargar(); add_child(boca); boca.cargar(); _opciones(); _abrir_partida(); _armar()
	await _paso("Limpiando el óxido de las góndolas…"); rig.position = Vector3(4, 0, 2.2); clave = _clave(); mundo.construir(sim); mundo.acomodar(sim); cabeza = cam.global_position; await _calentar(); telon.queue_free(); empezar()
	if au.size(): _prueba_sola(au[0].get_slice("=", 1))
func _prueba_sola(rol: String) -> void: # sin visor: comprueba que el ejecutable abre y que dos copias se encuentran. Sale con 0 si anduvo
	if rol == "anfitrion": red.crear()
	else: red.unirse("127.0.0.1")
	var h := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < h and not (red.hay() and red.otros.values()[0].visto): await get_tree().process_frame
	var bien: bool = red.hay() and red.otros.values()[0].visto; print(rol, " ", "BIEN" if bien else "MAL", " ", red.error); await get_tree().create_timer(3).timeout; get_tree().quit(0 if bien else 1)
func _di(x: String) -> void: cartel.text = "SÚPER APOCALIPSIS\n\n" + x
func _paso(x: String) -> void: _di(x); await get_tree().process_frame; await get_tree().process_frame
func _calentar() -> void: # dibuja una copia de todo detrás del telón, así ningún shader se compila en medio del juego
	var l := mundo.dyn.values() + mundo.gente.lotes.values() + [mundo.tags, mundo.suciedad, mundo.torreta, mundo.rayoL, mundo.chispaL, mundo.gotaL, mundo.sangreL, mundo.fuegoL, cuerpos.sombra] + cuerpos.L.values(); var ext := [mundo.camion, fantasmaM, acc.linterna]
	for p in P: ext.append_array([p.gun, p.linea, p.punto, p.marca, p.aro, p.joy, p.lab])
	fantasmaM.mesh = mundo.mallas["mueble.gondola"]
	for x in l: x.begin(); x.push(Transform3D(Basis.from_scale(Vector3.ONE * .01), cabeza + Vector3(0, 0, -4))); x.end()
	for x in ext: x.visible = true
	vineta.visible = true
	for q in paneles: q.on = true; q.cuadrar(1)
	for _i in 6: await get_tree().process_frame
	for x in l: x.begin(); x.end()
	for x in ext: x.visible = false
	for q in paneles: q.on = false
	vineta.visible = false
func _armar() -> void:
	tableta.preparar(self, 1280, 800); cajero.preparar(self, 640, 640); var bar := Pantalla.new(); bar.preparar(self, 720, 130, _barra); var rel := Pantalla.new(); rel.preparar(self, 320, 334, _reloj); paneles = [tabP, barP, regP, watP]
	rig.add_child(tabP); rig.add_child(barP); add_child(regP); add_child(watP); tabP.preparar(tableta, .74); regP.preparar(cajero, .4); barP.preparar(bar, .5); watP.preparar(rel, .115)
	for i in 2: var p := Puntero.new(); add_child(p); p.preparar(i, rig, mundo); p.baja.connect(baja); p.sube.connect(sube); p.suelta.connect(soltar); p.menu.connect(alternar_tableta); p.arma_.connect(func(): acc.cambia_arma()); P.append(p)
	ultimo = P[1]; etiquetas = SubViewport.new(); etiquetas.size = Vector2i(2048, 1024); etiquetas.disable_3d = true; etiquetas.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(etiquetas); var e := Pantalla.new(); e.preparar(self, 2048, 1024, _etiquetas); etiquetas.add_child(e); mundo.tags.mi.material_override.set_shader_parameter("t", etiquetas.get_texture())
	cuerpos = Cuerpos.new(mundo); fantasmaM.material_override = mundo.mat("fantasma", {}, 10); fantasmaM.visible = false; add_child(fantasmaM); var q := QuadMesh.new(); q.size = Vector2(2, 2); vineta = mundo.pieza(q, mundo.mat("vineta", {}, 120), cam); vineta.position.z = -.42; vineta.visible = false
	robot = Robot.abrir(); red = Red.new(self); acc = Accion.new(self); moch = Moch.new(self); deco.cargar(); mundo.etiquetar(self); snd.tema(sim.pa.X.tema)
	for _i in 4: flot.append([Label3D.new(), 0.0])
	for l in [aviso] + flot.map(func(f): return f[0]): l.font = mundo.fuente; l.font_size = 60; l.pixel_size = .0011; l.outline_size = 26; l.outline_modulate = Color("#2a1f14"); l.modulate = Color("#ffcf7a"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 32; l.outline_render_priority = 31; l.visible = false; add_child(l)
func empezar() -> void:
	colocar(); jugando = true; calib = 0; sucio = 2; precios = true; tipT = 1.5; guardar_opciones(); snd.arrancar(); snd.suena("open")
	if not FileAccess.file_exists(Robot.ARCHIVO): robot.guardar(); toast("Ahora sos un robot y vivís a pila.\nLa mochila está en tu espalda: agarrala por encima del hombro"); toast("Cambiá tu aspecto en la tableta, Mi robot.\nPara jugar con amigos: Jugar con otros")
func colocar() -> void: rig.rotation = Vector3.ZERO; rig.position = Vector3(4 - cam.position.x, altura(), 2.2 - cam.position.z); cabeza = cam.global_position
func altura() -> float: return 0.0 if opt.post == "no" or (opt.post == "auto" and ojos > 1.42) else clampf(1.62 - ojos, 0, 1.1)

# ---------- guardar ----------
func _opciones() -> void:
	if FileAccess.file_exists(OPCIONES):
		var v: Variant = FileAccess.open(OPCIONES, FileAccess.READ).get_var()
		if v is Dictionary: opt.merge(v, true)
func _abrir_partida() -> void:
	if FileAccess.file_exists(PARTIDA):
		var v: Variant = FileAccess.open(PARTIDA, FileAccess.READ).get_var()
		if v is Dictionary and v.get("v") == 1 and v.has("furn"): sim = Sim.new(v); return
		DirAccess.rename_absolute(PARTIDA, "user://partida-rota.dat")
	sim = Sim.new()
func guardar(decir := false) -> void:
	guardaT = 0; robot.guardar()
	if sim.remoto: # la partida es del anfitrión: la guarda él
		if decir: toast("Tu robot quedó guardado.\nLa partida la guarda el anfitrión")
		return
	var f := FileAccess.open(PARTIDA + ".nueva", FileAccess.WRITE); var ok := f != null
	if ok: f.store_var(sim.guardar()); f.close(); ok = DirAccess.rename_absolute(PARTIDA + ".nueva", PARTIDA) == OK # se reemplaza entera: un corte no la rompe
	if decir or not ok: toast("Partida guardada" if ok else "No se pudo guardar: falta espacio en el visor")
func guardar_opciones() -> void:
	var f := FileAccess.open(OPCIONES, FileAccess.WRITE)
	if f: f.store_var(opt)
	mundo.gore = opt.gore == 1; mundo.gente.gore = mundo.gore
	if sim: sim.gore = mundo.gore
	boca.vol = opt.voz; snd.vol.music = opt.music; snd.vol.sfx = opt.sfx; rig.position.y = altura()
func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_WM_CLOSE_REQUEST or n == NOTIFICATION_WM_GO_BACK_REQUEST: _dormir()
func _dormir() -> void:
	if jugando: _vaciar_manos(); guardar(); get_tree().paused = false; AudioServer.set_bus_mute(0, true)
func _despertar() -> void: AudioServer.set_bus_mute(0, false)
func _vaciar_manos() -> void:
	for p in P:
		if acc.mn.agarre[p.i] != null: acc.mn.agarre[p.i].f.erase("_ag"); acc.mn.agarre[p.i] = null
		if p.hold and p.hold.has("obj"): p.hold.v.ofrece = true
		elif p.hold and p.hold.has("moch"): moch._deja(p)
		elif p.hold and p.hold.has("n"): sim.dropBox(p.hold.p, p.hold.n)
		elif p.hold and p.hold.has("box"): sim.floorBox(p.hold.box)
		elif p.hold: acc.mn.soltar(p)
		p.hold = null; sucio = 2
func entra_a_otra(s, p: Vector2) -> void: # paso a la partida de otro; la mía queda guardada
	sim.remoto = false; guardar(); _suelta_sitio(); sim = s; sim.gore = mundo.gore; _limpiar(); deco.cargar(); sim.pa.vi.etiqueta(); colocar(); rig.position += Vector3(p.x - cabeza.x + 1.0, 0, p.y - cabeza.z); cabeza = cam.global_position; cerrar_tableta(); toast("Estás en la partida de " + red.otros[0].nombre); snd.suena("open")
func vuelve_a_lo_mio() -> void:
	_suelta_sitio(); _abrir_partida(); sim.gore = mundo.gore; sim.pa.vi.etiqueta(); _limpiar(); deco.cargar(); colocar(); snd.suena("close")
func _suelta_sitio() -> void:
	_vaciar_manos(); sim.pa.despues(); fin_fantasma() if fantasma else null
	if acc.sitio: acc.sitio = null; mundo.salir(); rig.position.y = altura()
func reiniciar(plus := false) -> void:
	if red.activa(): toast("Primero cerrá la partida compartida"); return
	var h: Dictionary = sim.pa.vi.hereda() if plus else {"dif": sim.pa.X.dif}
	sim = Sim.new(); sim.pa.X.merge(h, true); sim.pa.vi.etiqueta(); sim.gore = mundo.gore; _limpiar(); deco.cargar(); colocar(); cerrar_tableta(); tipT = 2; guardar()
func _limpiar() -> void:
	clave = ""; fantasma = null; editar = false; sucio = 2; precios = true
	for p in P: p.hold = null; p.scan = null; p.arma = ""; acc.mn.agarre[p.i] = null

# ---------- cosas que piden las pantallas ----------
func abrir() -> void:
	if red.invitado(): red.pide("abrir"); cerrar_tableta(); return
	if sim.open(): tut(3); cerrar_tableta()
func cerrar_dia() -> void:
	if red.invitado(): red.pide("cerrar_dia"); return
	tableta.sum = sim.endDay()
	if tableta.sum != null and red.hay(): red._todo(); red._reparte(["cierre", tableta.sum])
	if tableta.sum == null: toast("Todavía no: hay problemas en la puerta")
	guardar()
func tut(i: int) -> void:
	var S := sim.S; var n := Datos.TUT.size()
	if S.tut >= n: return
	S.tutd |= 1 << i; var a: int = S.tut
	while S.tut < n and S.tutd >> S.tut & 1: S.tut += 1
	if S.tut != a:
		avisos = avisos.filter(func(x): return not x.begins_with("%d. " % (a + 1)))
		tipT = 1.5; snd.suena("goal")
		if S.tut >= n: toast("¡Listo! Ya sabés lo básico. El páramo es tuyo.")
func pintar() -> void: clave = ""
func aguantar() -> void: red.pide("aguanta") if red.invitado() else sim.pa.vi.aguanta()
func pedido(que: String, a: Variant, n: String) -> void: # un invitado quiere algo que solo puede hacer el anfitrión
	match que:
		"abrir": abrir()
		"cerrar_dia": cerrar_dia()
		"aguanta": sim.pa.vi.aguanta()
		"volver": acc.volver(true)
		"viajar":
			if a is String and acc.puede(a) == "": toast(n + " quiere salir: ¡vamos!"); acc.viajar(a)
func de_afuera(k: String, d: Variant) -> void: tableta.sucia = true; cajero.sucia = true; _novedad(k, d)
func recibe_pila(q: Dictionary, de: String) -> void:
	var estaba := caido()
	if not robot.recibe(q): toast(de + " te quiso dar una pila\npero no te entran más"); return
	robot.guardar(); snd.suena("recarga"); toast(de + (" te revivió con una pila" if estaba else " te dio una pila"))
	if estaba: sim.pa.X.vida = maxf(sim.pa.X.vida, 45); acc.levanta()
func caido() -> bool: return robot.apagado or (acc.peligro() and acc.sitio.caido)
func agachado() -> bool: return cabeza.y - rig.position.y + altura() < 1.2
func vel() -> float: return opt.vel * (1.25 if robot.tiene("propulsor") else 1.0)
func recentrar() -> void: calib = 0; cerrar_tableta(); toast("Mirá al frente: calibro la altura")
func modo_editar(v: bool) -> void:
	editar = v
	if v: cerrar_tableta(); toast("Elegí un mueble para moverlo o venderlo")
func ubicar(k: String) -> void: cerrar_tableta(); editar = false; fantasma = {"k": k, "r": 0, "x": 0.0, "z": 0.0, "f": null, "ptr": ultimo, "err": "", "key": ""}; toast("Apuntá al piso y confirmá con gatillo o pellizco")
func cerrar_tableta() -> void: tabP.on = false
func alternar_tableta() -> void:
	if not jugando: return
	if fantasma: fin_fantasma(); return
	if tabP.on: cerrar_tableta(); return
	var y := atan2(-mira.x, -mira.z); tabP.position = rig.to_local(cabeza + mira * .6 + Vector3(0, -.12, 0)); tabP.rotation = Vector3(-.2, y - rig.rotation.y, 0); tabP.on = true; snd.suena("click")
func _barra(s) -> void:
	s.fondo(s.C.side)
	if fantasma:
		s.btn("g", "Girar", 14, 18, 200, 94, girar_fantasma, {"bg": s.C.blue, "px": 30}); s.btn("c", "Cancelar", 506, 18, 200, 94, fin_fantasma, {"bg": s.C.red, "px": 28})
		if fantasma.f: s.btn("v", "Vender " + Datos.pesoK(Datos.FURN[fantasma.k].cost / 2), 226, 18, 268, 94, _vender, {"bg": s.C.gold, "fg": s.C.dark, "px": 28})
		else: s.title(Datos.FURN[fantasma.k].name, 360, 66, 28, "#ffffff", "center", 260)
	else: s.title("Modo mover", 24, 66, 34, "#ffffff", "left", 440); s.btn("c", "Terminar", 486, 18, 220, 94, func(): modo_editar(false), {"bg": s.C.red, "px": 28})
func _vender() -> void:
	var e := sim.sellFurn(fantasma.f)
	if e: toast(e); snd.suena("error")
	else: fantasma = null; snd.suena("cash")
func _reloj(s) -> void:
	var S := sim.S; var X: Dictionary = sim.pa.X; s.fondo("#20180d"); s.btn("w", "", 6, 6, 308, 150, alternar_tableta, {"bg": "#33240f"}); s.title(Pantalla.reloj(S.t), 160, 48, 58, "#ffbe55", "center"); s.title(Datos.pesoK(S.money), 160, 100, 40, "#ffbe55", "center", 290); s.rect(24, 128, 272, 10, "#1a1208", 5); s.rect(24, 128, maxf(10, 272 * S.xp / Datos.need(S.lvl)), 10, "#ffbe55", 5)
	s.btn("gi", "<", 6, 166, 98, 78, func(): girar(giro()), {"bg": s.C.blue, "px": 44}); s.btn("mo", "", 110, 166, 100, 78, func(): moch.alternar(), {"bg": "#5a2a1a" if robot.nivel() < .15 else "#33240f"}); s.text("PILA", 160, 188, 18, "#e0b36a", "center", 90, 700); s.title("%d %%" % ceili(robot.nivel() * 100) if robot.nivel() > 0 else "%d s" % ceili(robot.resto), 160, 220, 32, "#a6f02c" if robot.nivel() > .15 else "#ff7a5a", "center", 94); s.btn("gd", ">", 216, 166, 98, 78, func(): girar(-giro()), {"bg": s.C.blue, "px": 44})
	s.rect(8, 248, 304, 5, "#1d2a10", 2); s.rect(8, 248, 3.04 * X.rad, 5, "#a6f02c", 2) if X.rad > 1 else null; s.rect(8, 256, 304, 18, "#3a1410", 9); s.rect(8, 256, maxf(18, 3.04 * X.vida), 18, s.C.red if X.vida < 40 else s.C.green, 9); s.btn("ve", "Venda %d" % X.vendas, 6, 282, 128, 46, func(): sim.pa.venda(), {"bg": s.C.red, "px": 22, "on": X.vendas > 0 and X.vida < 100}); s.btn("ar", ["Lanzarrayos", "Machete", "Recortada"][["rayos", "machete", "recortada"].find(X.arma)], 140, 282, 174, 46, acc.cambia_arma, {"bg": s.C.side2, "px": 21, "on": X.armas.size() > 1})
func _etiquetas(s) -> void:
	s.fondo("#dccb9a")
	for p in Datos.PROD: var x: float = (int(p.i) % 10) * 204.8; var y: float = (int(p.i) / 10) * 102.4; s.draw_rect(Rect2(x, y, 204.8, 30), Color("#7a3420")); s.text(p.name, x + 102.4, y + 16, 23, "#ffffff", "center", 190, 700); s.title("$" + ("%.2f" % (sim.S.price[p.id] / 100.0)).replace(".", ","), x + 102.4, y + 68, 58, "#1a1a1a", "center", 188)

# ---------- avisos ----------
func toast(x: String) -> void:
	if avisos.is_empty() or avisos[-1] != x: avisos.append(x)
	if avisos.size() > 4: avisos.pop_front()
func dinero(p: Vector3, x: String) -> void: flot.sort_custom(func(a, b): return a[1] < b[1]); flot[0][1] = 1.6; flot[0][0].text = x; flot[0][0].position = p; flot[0][0].outline_modulate = Color("#41601f"); flot[0][0].modulate = Color.WHITE
func fiesta() -> void:
	for i in 60: mundo.chispas.append([cabeza + mira * 1.5 + Vector3(0, .5, 0), Vector3((randf() - .5) * 3, 2 + randf() * 3, (randf() - .5) * 3), .8 + randf(), Color(["#ff8a3c", "#e8a92e", "#a8d84a", "#3f9a90", "#d8c596"][i % 5]).srgb_to_linear()])

# ---------- a qué apunta ----------
static func centrado(x: float, z: float, w: float, d: float, y: float, h: float) -> AABB: return AABB(Vector3(x - w / 2, y, z - d / 2), Vector3(w, h, d))
func caja_espacio(f: Dictionary, k: int) -> AABB: var s: Dictionary = Datos.FURN[f.k].slots[k]; var v := Sim.rot(f, s.x, s.z + s.get("f", 1) * .02); return centrado(v.x, v.y, s.d if f.r % 2 else s.w, s.w if f.r % 2 else s.d, s.y - .02, s.h + .02)
func caja_mueble(f: Dictionary, h: float) -> AABB: var q := Sim.dims(f); return centrado(f.x, f.z, q.x * .5, q.y * .5, 0, h)
func caja_caja(b: Dictionary) -> AABB:
	if b.at == "f": return centrado(b.x, b.z, .52, .4, b.y, .32)
	var f: Dictionary = sim.furn(b.f); var v := Sim.rot(f, -.62 + b.i % 3 * .62, 0); return centrado(v.x, v.y, .4 if f.r % 2 else .52, .52 if f.r % 2 else .4, .135 + (int(b.i) / 3) * .62, .32)
func _fija(tt: float, o: Dictionary) -> void:
	if tt < best.t: best = o; best.t = tt; best.p = _o + _d * tt
func _prueba(p, b: AABB, o: Dictionary, maxi_: float, cerca := false) -> void:
	if cerca and b.grow(.05).has_point(p.pos): o.box = b; _fija(0, o); best.p = p.pos; return
	var h: Variant = b.position if b.has_point(_o) else b.intersects_ray(_o, _d)
	if h != null:
		var tt: float = 0.01 if b.has_point(_o) else _o.distance_to(h)
		if tt < maxi_: o.box = b; _fija(tt, o)
func apunta(p) -> Dictionary:
	_o = p.o; _d = p.d; best = {"t": 1e9, "k": ""}; var H = p.hold; var con: bool = H != null and H.has("box"); var uni: bool = H != null and H.has("n")
	for q in paneles:
		if q == watP and reloj_p == p: continue
		var h: Variant = q.toca(_o, _d)
		if h and h.t < (.28 if q == watP else 4.0): _fija(h.t, {"k": "ui", "P": q, "b": q.s.at(h.u)}) # el reloj solo se toca de cerca
	if best.k == "ui": return best
	if H != null and H.has("obj"): return best
	if H != null and not con and not uni: acc.deco.apunta(p, H); return best
	if acc.sitio: acc.apunta(p, H); _piso(p); return best
	if fantasma: _piso(p); return best
	if editar:
		for f in sim.S.furn: _prueba(p, caja_mueble(f, 1.6 if Datos.FURN[f.k].has("slots") or Datos.FURN[f.k].has("rack") else 1.0), {"k": "furn", "f": f}, 8)
		return best
	var r = cajero.r
	if r and r.get("_phase") == "scan" and not H:
		for i in r._items.size():
			var q: Dictionary = r._items[i]
			if q.ok or q.fly or q.held: continue
			var c := Mundo.cinta(r, i, false); _prueba(p, centrado(c.x, c.z, .15, .15, c.y, minf(.24, Datos.BY[q.p].h) + .02), {"k": "belt", "r": r, "q": q, "i": i}, 3.5, true)
	if not uni:
		for b in sim.S.boxes:
			if (b.at == "f" or (b.at == "r" and not con)) and absf((b.x if b.at == "f" else sim.furn(b.f).x) - _o.x) < 5: _prueba(p, caja_caja(b), {"k": "box", "b": b}, 4, true)
	for f in sim.S.furn:
		var D: Dictionary = Datos.FURN[f.k]; var far := Vector2(f.x - _o.x, f.z - _o.z).length()
		if far > 4.6: continue
		if D.has("slots"):
			var g := caja_mueble(f, 2.0).grow(.12)
			if g.has_point(p.pos) or g.has_point(_o) or g.intersects_ray(_o, _d) != null:
				for k in D.slots.size():
					var s: Dictionary = D.slots[k]
					if D.d == 1 or f.k == "doble":
						var a: float = f.r * PI / 2 + (PI if s.get("f", 1) < 0 else 0.0)
						if _d.x * sin(a) + _d.z * cos(a) > -.05: continue
					if H or f.slots[k].n: _prueba(p, caja_espacio(f, k), {"k": "slot", "f": f, "i": k}, 3.2, true)
		if D.has("rack") and con: _prueba(p, caja_mueble(f, 1.9), {"k": "rack", "f": f}, 3.2, true)
		if D.has("online"): _prueba(p, caja_mueble(f, 1.15), {"k": "order", "f": f}, 3, true)
	var otro = P[1 - p.i]
	if otro.hold and otro.hold.has("box") and not H and otro.pos.distance_to(p.pos) < .34: _fija(0, {"k": "held", "o": otro}); best.p = p.pos
	for f in sim.foes:
		if f.st != "down": var g: bool = f.kind == "bug"; var e := .48 if g else (1.1 if f.kind == "boss" else .84); _prueba(p, centrado(f.x, f.z, e, e, 0, .32 if g else (2.4 if f.kind == "boss" else 1.85)), {"k": "foe", "f": f}, 24, true)
	for c in sim.cust:
		if c.st == "flee": _prueba(p, centrado(c.x, c.z, .7, .7, 0, 1.8), {"k": "thief", "c": c}, 6, true)
	acc.apunta(p, H); _prueba(p, AABB(Vector3(5.22, 1.44, -.24), Vector3(.8, .36, .22)), {"k": "sign"}, 7, true); _piso(p); return best
func _piso(p) -> void:
	if _d.y > -.03: return
	var tt := -_o.y / _d.y; var q := _o + _d * tt
	if tt > 11 or tt >= best.t: return
	if not fantasma:
		for d in sim.S.dirt:
			if Vector2(d.x - q.x, d.z - q.z).length() < .42: _fija(tt, {"k": "dirt", "d": d}); return
	_fija(tt, {"k": "floor", "x": q.x, "z": q.z})
func cerca_de(T: Dictionary) -> bool: return Vector2(T.x - cabeza.x, T.z - cabeza.z).length() < 1.5
func describe(p, T: Dictionary) -> String:
	var H = p.hold; var BY := Datos.BY
	match T.k:
		"box": return "Apilar acá" if H else "%s\nCaja con %d" % [BY[T.b.p].name, T.b.n]
		"slot":
			var s: Dictionary = T.f.slots[T.i]
			if H: var id: String = H.box.p if H.has("box") else H.p; var e := sim.fits(T.f, T.i, id); return e if e else "Poner %s\n%d de %d" % [BY[id].name, s.n if s.p == id else 0, sim.cap(T.f, T.i, BY[id])]
			return "%s · %s\n%d de %d" % [BY[s.p].name, Datos.peso(sim.S.price[s.p]), s.n, sim.cap(T.f, T.i, BY[s.p])]
		"rack": return "Estantería llena" if sim.rackFree(T.f) < 0 else "Guardar la caja"
		"order": return "Poner en el pedido" if H and H.has("n") else "%d pedidos pendientes" % sim.S.orders.size()
		"belt": return BY[T.q.p].name
		"dirt": return "Mantené para limpiar"
		"thief": return "¡Atrapalo!"
		"foe": return "Bicho: ¡aplastalo!" if T.f.kind == "bug" else "%s\nVida %d de %d" % [Accion.E.JEFES[T.f.j][0] if T.f.kind == "boss" else ("Pálido" if T.f.kind == "palido" else "Saqueador"), ceili(maxf(0, T.f.hp)), ceili(T.f.max)]
		"held": return "Sacar " + BY[T.o.hold.box.p].name
		"furn": return Datos.FURN[T.f.k].name + "\nMover o vender"
		"sign": return {"pre": "Abrir el súper", "open": "Abierto hasta las 21", "closing": "Terminá de atender", "closed": "Cerrar el día"}[sim.S.phase]
		"floor": return fantasma.err if fantasma else ("Dejar acá" if H and H.has("box") and cerca_de(T) else "")
	return acc.describe(p, T)

# ---------- acciones ----------
func baja(p) -> void:
	if not jugando: return
	if caido(): return
	if p.tgt.get("k") != "ui" and (not acc.hay_pelea() or acc.mn.en_zona(p) == null) and moch.baja(p): p.press = false; return
	ultimo = p; p.press = true; p.rep = 0; p.tgt = p.near_ui if p.near_ui else apunta(p); var T: Dictionary = p.tgt; var H = p.hold
	if T.k == "ui" and p.poked > 0: p.press = false; return
	if T.k == "ui" and T.b == null and T.P == tabP: p.drag = [rig.to_local(p.pos), tabP.position]; return
	if H != null and H.has("obj") and T.k != "ui": acc.soltar_obj(p); return
	if T.k != "ui" and not fantasma:
		if acc.sitio and acc.sitio.k == "ruta" and acc.sitio.agarra(p.i, p.pos): p.arma = ""; p.vibra(.5, 40); return
		if acc.mn.baja(p):
			p.press = false
			return
		if H != null and H.has("cam"): deco.foto(p); return
	if armado(p) and not (T.k in Accion.LIBRES) and not (H and T.k == "slot") and not fantasma: acc.disparar(p, T); return
	if p.es_mano and opt.nav and (T.k in ["", "floor"] or (T.k == "slot" and not H)): p.nav = {"a": rig.to_local(p.ancla()), "T": T, "k": 0, "on": false}; return
	if T.k == "": return
	if T.k == "ui": T.P.s.tap(T.b); p.press = false; return
	actuar(p, T)
func actuar(p, T: Dictionary) -> void:
	var H = p.hold
	if fantasma:
		if fantasma.ptr != p: girar_fantasma()
		else: poner_fantasma()
		return
	match T.k:
		"foe": acc.disparar(p, T)
		"furn": fantasma = {"k": T.f.k, "r": T.f.r, "x": T.f.x, "z": T.f.z, "f": T.f, "ptr": p, "err": "", "key": ""}; T.f._hide = true; mundo.acomodar(sim); sucio = 2; snd.suena("box")
		"belt":
			if T.t == 0 or (p.es_mano and p.pos.distance_to(T.p) < .3): p.scan = {"r": T.r, "q": T.q, "i": T.i}; T.q.held = true; snd.suena("take")
			else: volar(T.r, T.q, T.i)
		"box":
			if not H: sim.take(T.b); p.hold = {"box": T.b}; snd.suena("box"); p.vibra(.6, 40); sucio = 2; tut(0)
			elif H.has("box"):
				if sim.putFloor(H.box, 0, 0, T.b): soltada(p)
				else: snd.suena("error")
		"slot": reponer(p, T, true); p.rep = .28
		"rack":
			if sim.putRack(H.box, T.f): soltada(p)
			else: snd.suena("error")
		"order":
			if H and H.has("n"):
				var k := 0
				while H.n and sim.fillOrder(H.p): H.n -= 1; k += 1
				if k: snd.suena("put")
				else: snd.suena("error"); toast("Ningún pedido necesita ese producto")
				if not H.n: p.hold = null
			else:
				tableta.ir("online")
				if not tabP.on: alternar_tableta()
		"held":
			var b: Dictionary = T.o.hold.box
			if b.n:
				b.n -= 1; p.hold = {"p": b.p, "n": 1}; snd.suena("take")
				if sim.empty(b): T.o.hold = null
		"sign":
			if sim.S.phase == "pre":
				if not sim.S.furn.any(func(f): return f.get("slots", []).any(func(s): return s.n)): toast("Primero poné mercadería en una góndola")
				else: abrir()
			elif sim.S.phase == "closed":
				cerrar_dia()
				if not tabP.on: alternar_tableta()
			else: toast(describe(p, T))
		"thief": sim.catchThief(T.c); p.vibra(1, 120)
		"floor":
			if H and H.has("box") and cerca_de(T):
				if sim.putFloor(H.box, T.x, T.z): H.box.r = atan2(p.d.x, p.d.z); soltada(p)
				else: snd.suena("error")
			else: p.tp = true
		_: acc.actuar(p, T)
func sube(p) -> void:
	p.press = false; p.drag = null; deco.suelta(p.i)
	if moch.sube(p): p.nav = null; p.tp = false; return
	if acc.sitio and acc.sitio.k == "ruta": acc.sitio.suelta(p.i)
	if acc.mn.sube(p): p.nav = null; p.tp = false; sucio = 2; return
	if p.nav:
		var n: Dictionary = p.nav; p.nav = null; p.joy.visible = false
		if not n.on and n.T.k:
			actuar(p, n.T)
			if p.tp: saltar(p, n.T)
		p.tp = false; return
	if p.scan:
		var s: Dictionary = p.scan; p.soltar_scan()
		if _vale(s) and not s.q.ok:
			if p.pos.distance_to(lector(s.r)) < .45: sim.scan(s.r, s.i, true)
			else: volar(s.r, s.q, s.i)
	if p.tp: p.tp = false; saltar(p, apunta(p))
func _vale(s: Dictionary) -> bool: return s.r.has("_items") and s.i < s.r._items.size() and is_same(s.r._items[s.i], s.q)
static func lector(r: Dictionary) -> Vector3: var v := Sim.rot(r, .24, .16); return Vector3(v.x, .95, v.y)
func puede_saltar(p) -> bool: return opt.move != "walk" or (p.es_mano and not opt.nav) # con manos y sin arrastre no habría otra forma de moverse
func libre_en(T: Dictionary) -> bool: return acc.sitio.libre(T.x, T.z) and acc.sitio.ve(acc.sitio.yo, Vector2(T.x, T.z)) if acc.sitio else sim.walk(T.x, T.z) and T.x > -7.8 and T.x < 23.5
func saltar(p, T: Dictionary) -> void:
	if T.k == "floor" and not caido() and puede_saltar(p) and libre_en(T): rig.position.x += T.x - cabeza.x; rig.position.z += T.z - cabeza.z; cabeza = cam.global_position; snd.suena("step")
func soltada(p) -> void: p.hold = null; snd.suena("box"); p.vibra(.5, 30); sucio = 2
func soltar(p) -> void:
	var H = p.hold
	if not H: return
	if H.has("moch"): moch.sube(p); return
	if H.has("obj"): acc.soltar_obj(p); return
	if acc.mn.soltar(p): sucio = 2; return
	if H.has("n"):
		sim.restock([H])
		if H.n: sim.dropBox(H.p, H.n)
		p.hold = null; snd.suena("put"); sucio = 2; return
	if not sim.putFloor(H.box, cabeza.x + mira.x * .6, cabeza.z + mira.z * .6) and not sim.putFloor(H.box, cabeza.x, cabeza.z): sim.floorBox(H.box)
	soltada(p)
func reponer(p, T: Dictionary, primero: bool) -> void:
	var H = p.hold
	if not H:
		if not primero: return
		var id := sim.pull(T.f, T.i)
		if id: p.hold = {"p": id, "n": 1}; snd.suena("take"); sucio = 2
		return
	if H.has("p") and not primero:
		if T.f.slots[T.i].p == H.p and H.n < 8 and p.mas and sim.pull(T.f, T.i): H.n += 1; snd.suena("take"); sucio = 2
		return
	var B: Dictionary = H.box if H.has("box") else H; var id: String = B.p
	if sim.fits(T.f, T.i, id) != "":
		if primero: snd.suena("error"); p.vibra(.8, 60)
		return
	sim.put(T.f, T.i, id); B.n -= 1; sim.stat("stocked"); sim.gain(.12); snd.suena("put"); p.vibra(.25, 15); sucio = 2; tut(1)
	if (sim.empty(B) if H.has("box") else H.n < 1): p.hold = null
func volar(r: Dictionary, q: Dictionary, i: int) -> void:
	q.fly = true; var p: Dictionary = Datos.BY[q.p]; snd.suena("take")
	mundo.vuelos.append({"p": p, "s": minf(1, .15 / maxf(p.w, p.d)), "t": 0.0, "d": .3, "r": r.r * PI / 2 + PI, "a": Mundo.cinta(r, i, false), "b": lector(r) - Vector3(0, .02, 0), "fin": _llego.bind({"r": r, "q": q, "i": i})})
func _llego(s: Dictionary) -> void:
	s.q.fly = false
	if _vale(s): sim.scan(s.r, s.i, true)
func girar_fantasma() -> void: fantasma.r = (fantasma.r + 1) % 4; snd.suena("click")
func fin_fantasma() -> void:
	if fantasma and fantasma.f: fantasma.f._hide = false
	fantasma = null; mundo.acomodar(sim); sucio = 2
func poner_fantasma() -> void:
	if fantasma.err: snd.suena("error"); toast(fantasma.err); return
	var g: Dictionary = fantasma
	if g.f: g.f._hide = false; sim.moveFurn(g.f, g.x, g.z, g.r)
	elif sim.buyFurn(g.k, g.x, g.z, g.r) == null: snd.suena("error"); return
	fantasma = null; snd.suena("build"); sucio = 2
func _fantasma() -> void:
	fantasmaM.visible = fantasma != null
	if not fantasma: return
	var p = fantasma.ptr
	if not p.on: p = P[1 - p.i]; fantasma.ptr = p
	if p.tgt.get("k") == "floor": var v := Sim.snap(fantasma.k, fantasma.r, p.tgt.x, p.tgt.z); fantasma.x = v.x; fantasma.z = v.y
	var k := "%s|%s|%s" % [fantasma.x, fantasma.z, fantasma.r]
	if k != fantasma.key: fantasma.key = k; fantasma.err = sim.canPlace(fantasma.k, fantasma.x, fantasma.z, fantasma.r, fantasma.f)
	fantasmaM.mesh = mundo.mallas["mueble." + fantasma.k]; fantasmaM.position = Vector3(fantasma.x, .01, fantasma.z); fantasmaM.rotation.y = fantasma.r * PI / 2; fantasmaM.material_override.set_shader_parameter("c", Color("#ff6a5a") if fantasma.err else Color("#7dffa8"))

func armado(p) -> bool: return acc.armado(p)

# ---------- movimiento ----------
func giro() -> float: return deg_to_rad(opt.turn if opt.turn else 30)
func _region(x: float, z: float) -> int: return sim.R[Sim.cel(x, z)]
func libre(x: float, z: float) -> bool:
	if acc.sitio: return [[0, 0], [.16, 0], [-.16, 0], [0, .16], [0, -.16]].all(func(e): return acc.sitio.libre(x + e[0], z + e[1]))
	if mundo.pers > .5 and z * cabeza.z <= 0: return false # la persiana está baja
	var c := _region(x, z); var h := _region(cabeza.x, cabeza.z)
	if not sim.walk(x, z) or x < -7.6 or x > 23.4: return false
	var paso := (x > 3.15 and x < 4.85 and absf(z) < .8) or (z > -3.35 and z < -2.15 and absf(x) < .8)
	if c != h and not paso: return false
	for e in [[.16, 0], [-.16, 0], [0, .16], [0, -.16]]:
		if not sim.walk(x + e[0], z + e[1]) or (_region(x + e[0], z + e[1]) != c and not paso): return false
	return true
func caminar(dx: float, dz: float) -> void:
	if (acc.sitio and acc.sitio.k == "ruta") or caido(): return
	var s := not libre(cabeza.x, cabeza.z); var m := false
	if s or libre(cabeza.x + dx, cabeza.z): rig.position.x += dx; cabeza.x += dx; m = true
	if s or libre(cabeza.x, cabeza.z + dz): rig.position.z += dz; cabeza.z += dz; m = true
	if m:
		pasoD += Vector2(dx, dz).length()
		if pasoD > .75: pasoD = 0; snd.suena("step")
func girar(a: float) -> void: rig.position = cabeza + (rig.position - cabeza).rotated(Vector3.UP, a); rig.rotation.y += a
## Pellizcar en el aire y arrastrar: una mano camina hacia donde arrastra, la otra gira (o avanza, si se mueve adelante y atrás).
func _navegar(dt: float) -> bool:
	var mv := false
	for p in P:
		if p.drag: tabP.position = p.drag[1] + (rig.to_local(p.pos) - p.drag[0]) * 1.5; continue
		var n = p.nav
		if not n: continue
		if not p.on: p.nav = null; p.joy.visible = false; continue
		if not p.vivo: continue
		var d: Vector3 = rig.to_local(p.ancla()) - n.a; d.y = 0; var L := d.length()
		if not n.on:
			if L < .035: continue
			n.on = true; n.f = mira.rotated(Vector3.UP, -rig.rotation.y); n.r = Vector3(-n.f.z, 0, n.f.x); n.walk = p.lado == ("right" if opt.zurdo else "left") and not acc.peligro(); # de viaje la otra mano dispara: esta camina o gira
			n.eje = "walk" if n.walk or absf(d.dot(n.f)) > absf(d.dot(n.r)) else "turn"; n.q = rig.to_local(p.pos) - n.a - d; snd.suena("click")
		var O := rig.to_global(n.a + n.q); p.joy.visible = true; p.joy.get_child(0).global_position = O; var w: Vector3; var hasta: float
		if n.eje == "walk":
			if not n.walk: d = n.f * d.dot(n.f)
			L = d.length(); var v: float = minf(2.5, maxf(0, L - .025) * 17) * vel(); w = d.normalized().rotated(Vector3.UP, rig.rotation.y); hasta = minf(L, .11)
			if v > .02: caminar(w.x * v * dt, w.z * v * dt); mv = true
		else:
			var x: float = d.dot(n.r); w = n.r.rotated(Vector3.UP, rig.rotation.y); hasta = clampf(x, -.14, .14)
			if opt.turn:
				var k := int(x / .07)
				if k != n.k: girar(-(k - n.k) * giro()); n.k = k; snd.suena("click")
			elif absf(x) > .02: girar(-x * 11 * dt); mv = true
		p.joy.get_child(1).global_position = O + w * hasta; var dir := w * (signf(hasta) if hasta else 1.0); var fl: Node3D = p.joy.get_child(2); fl.global_position = O + dir * .075
		if dir.length() > .5: fl.global_basis = Basis(Vector3.UP.cross(dir), dir, Vector3.UP.cross(dir).cross(dir))
	return mv
func _palancas(dt: float) -> void:
	var mv := _navegar(dt)
	for p in P:
		var v: Vector2 = p.palanca(); var l := v.length()
		if p.lado == "left":
			if l > .15 and opt.move != "tele": var hd: Vector3 = p.d if opt.dir == "mano" else mira; var d: Vector3 = Vector3(v.x / l, 0, -v.y / l).rotated(Vector3.UP, atan2(-hd.x, -hd.z)) * 2.3 * vel() * minf(1, l) * dt; caminar(d.x, d.z); mv = true
		elif not p.es_mano:
			if not opt.turn and not fantasma:
				if absf(v.x) > .2: girar(-v.x * dt * 1.9); mv = true
			elif absf(v.x) > .65 and not girado:
				girado = true
				if fantasma: fantasma.r = (fantasma.r + (3 if v.x > 0 else 1)) % 4; snd.suena("click")
				else: girar(-signf(v.x) * giro())
			elif absf(v.x) < .35: girado = false
	vigA = lerpf(vigA, 1.0 if mv and opt.vig else (.55 if opt.vig and acc.sitio and acc.sitio.k == "ruta" else 0.0), 1 - exp(-dt * 9)); vineta.visible = vigA > .02; vineta.material_override.set_shader_parameter("a", vigA)

# ---------- novedades de la simulación ----------
func _novedades() -> void:
	var l := sim.ev; sim.ev = []
	if l.size(): tableta.sucia = true; cajero.sucia = true
	for e in l: red.difunde(e[0], e[1]); _novedad(e[0], e[1])
func _oye(x: float, z: float, r: float) -> bool: return Vector2(x - cabeza.x, z - cabeza.z).length() < r
func _novedad(k: String, d: Variant) -> void:
	var pk := Datos.pesoK
	match k:
		"layout":
			if clave == _clave(): mundo.acomodar(sim)
			sucio = 2
		"items", "boxes": sucio = maxi(sucio, 1)
		"tags": precios = true
		"day":
			precios = true; sucio = 2
			if sim.S.event: toast(sim.S.event.t + "\n" + sim.S.event.d)
		"beep":
			if _oye(d.x, d.z, 7): snd.suena("beep")
		"pay":
			if opt.fast: d._pay.typed = d._pay.total; d._pay.back = d._pay.due
		"dice":
			if not acc.sitio: boca.grita(d.np if d.has("np") else acc.Manos.voz(d), d.say, Vector2(d.x - cabeza.x, d.z - cabeza.z).length(), .94 + (int(d.seed) % 13) * .01)
		"sold":
			if d.r.get("_me") and d.c.mood >= 0 and randf() < .3: acc.mn.ofrece_choque(d.c)
			if _oye(d.r.x, d.r.z, 8): snd.suena("cash"); dinero(Vector3(d.r.x, 1.6, d.r.z), "+ " + Datos.peso(d.t))
		"raid":
			snd.suena("siren"); cerrar_tableta()
			if fantasma: fin_fantasma()
			editar = false; toast("¡VIENE %s!\n%s" % Accion.E.JEFES[d.j] if d.boss else "¡ASALTO! %d saqueadores en camino\n%s" % [d.n, "Tu arma está en la cintura: acercá la mano y apretá" if opt.fund else "Apuntá y disparales con gatillo o pellizco"]); boca.grita("raider", "¡Rompan la vidriera!", 5); guardar()
		"raidend":
			snd.suena("win" if d.won else "close")
			if d.won: fiesta()
			toast("¡Asalto rechazado!\nTu fama crece en todo el páramo" if d.won else "Se fueron con mercadería y dinero\nPerdiste " + pk.call(d.lost))
		"robbed": snd.suena("error"); toast("El jefe vació la caja: " + pk.call(d))
		"shot": mundo.rayo(d.a, d.b); snd.suena("laser")
		"chime":
			if _oye(4, 0, 9): snd.suena("chime")
		"level": snd.suena("level"); fiesta(); toast("¡Nivel %d!" % d + {3: "\nYa podés salir de expedición: tableta, Viajes", 9: "\nNuevo lugar para explorar: el subte", 16: "\nNuevo lugar para explorar: el depósito militar"}.get(d, ""))
		"goal": snd.suena("goal"); toast("%s\nPremio %s" % [d.t, pk.call(d.r * 100)])
		"win": fiesta(); toast("¡Completaste la campaña!\nTu súper es leyenda. Podés seguir jugando.")
		"lic": snd.suena("level"); fiesta(); toast("Licencia de %s\nYa podés comprar esos productos" % d.name)
		"thief": snd.suena("alarm"); toast("¡Un ladrón se escapa!\nTocalo antes de que se vaya")
		"caught": snd.suena("goal"); toast("¡Lo atrapaste! La mercadería volvió")
		"stolen": toast("El ladrón se escapó con la mercadería")
		"truck": snd.suena("truck"); toast("Pedido en camino")
		"delivered": snd.suena("truck"); toast("Llegó el camión: cajas en la vereda")
		"open": snd.suena("open"); toast("¡Abierto! Los clientes están llegando")
		"closing": snd.suena("close"); toast("Son las 21. Atendé a los que quedan")
		"closed": toast("Jornada terminada\nCerrá el día en la tableta o en el cartel")
		"build": snd.suena("build"); toast("¡Obra terminada!")
		"hire": snd.suena("goal"); toast(d.name + " se suma al equipo")
		"online": snd.suena("cash"); toast("Pedido de %s listo: %s" % [d.name, Datos.peso(d.pay)])
		"recycle": snd.suena("box")
		"msg": toast(d)
		_: acc.novedad(k, d)
		"cash", "error", "clean", "thunder": snd.suena(k)
func _clave() -> String: return "%d|%d|%d|%d" % [sim.S.exp, sim.S.dep, sim.S.wall, sim.S.floor]

# ---------- por cuadro ----------
func _process(dt_: float) -> void:
	if not jugando: return
	var dt := minf(.1, dt_); t += dt; cabeza = cam.global_position; var m := -cam.global_basis.z; m.y = 0
	if m.length() > .05: mira = m.normalized()
	if calib < 1:
		calib += dt
		if calib >= 1:
			ojos = clampf(cabeza.y - rig.position.y, .6, 2.1); rig.position.y = altura()
			if rig.position.y > .05: toast("Modo sentado: ajusté la altura")
	_palancas(dt); cabeza = cam.global_position; cool -= dt; guardaT += dt
	if guardaT > 45 and not fantasma and not acc.peligro() and not sim.pa.vi.agu: guardar()
	if not opt.foes and not sim.remoto: sim.foes = []; sim.raid = null; sim.S.raidAt = 0; sim.pa.golpes = null; sim.pa.fuegos = []; sim.pa.vi.bes = null; sim.pa.vi.agu = null
	if not opt.foes and not sim.remoto and sim.pa.flag("final") and sim.pa.X.fin == "" and sim.S.phase == "open" and sim.pa.charla == null: sim.pa.gano() # sin peleas, la historia igual termina
	_caja_cercana(); _barra_lugar(dt); _reloj_lugar()
	for q in paneles: q.cuadrar(dt, 1.0 if q == watP else .5); q.quiere = null
	pendiente += dt; par = not par
	red.cuadro(dt); _energia(dt)
	if par and not acc.peligro() and not sim.remoto: sim.tick(pendiente); pendiente = 0 # la simulación va a media velocidad de cuadro; las personas se suavizan al dibujar
	if acc.sitio: pendiente = minf(pendiente, .1)
	acc.cuadro(dt); _novedades(); snd.ambiente((.45 if acc.sitio.k != "ruta" else .8) if acc.peligro() else mundo.tormenta, sim.raid != null or acc.caza, cabeza.z > 0 or acc.peligro(), t, dt)
	for p in P: _puntero(p, dt)
	for q in paneles: q.s.hover(q.quiere)
	if acc.sitio: mundo.cuadrar_sitio(sim, dt, cabeza, mira, _en_manos); _cuerpos(dt); mundo.cierra_cosas(); _carteles(dt); return
	if clave != _clave(): clave = _clave(); mundo.construir(sim); mundo.acomodar(sim); sucio = 2
	_fantasma()
	if precios: precios = false; etiquetas.get_child(0).queue_redraw(); etiquetas.render_target_update_mode = SubViewport.UPDATE_ONCE
	itemT -= dt
	if ultMira.dot(mira) < .86 or ultCab.distance_to(cabeza) > .8: sucio = maxi(sucio, 1)
	if not par and (sucio == 2 or (sucio and itemT <= 0)): sucio = 0; itemT = .2; ultCab = cabeza; ultMira = mira; mundo.productos(sim, cabeza, mira)
	mundo.cuadrar(sim, dt, cabeza, mira, _en_manos); _cuerpos(dt); mundo.cierra_cosas(); _carteles(dt)
func _caja_cercana() -> void: # la pantalla aparece al pararse detrás de una caja
	var yo = null
	if acc.sitio: regP.on = false; cajero.r = null; return
	for r in sim.regs():
		r._me = red.en_caja(r)
		if sim.auto(r) or r.get("_man"): continue
		var v := Sim.rot(r, .35, -.8)
		if _oye(v.x, v.y, 1.55): yo = r
	if yo: yo._me = true
	if not is_same(cajero.r, yo): cajero.r = yo; cajero.sucia = true
	if regP.on != (yo != null): regP.on = yo != null
	if yo: var v := Sim.rot(yo, .7, -.02); regP.position = Vector3(v.x, 1.34, v.y); regP.rotation = Vector3(-.12, yo.r * PI / 2 + PI + .3, 0)
func _barra_lugar(dt: float) -> void:
	var v: bool = fantasma != null or editar
	if barP.on != v: barP.on = v; barP.s.sucia = true
	if v:
		var y := atan2(-mira.x, -mira.z); var al := mira.cross(Vector3.UP) * (.3 if ultimo.i == 0 else -.3); barP.position = barP.position.lerp(rig.to_local(cabeza + mira * .62 + al + Vector3(0, -.42, 0)), 1 - exp(-dt * 6)); # del lado contrario a la mano que apunta
		barP.rotation = Vector3(-.6, y - rig.rotation.y, 0)
func _reloj_lugar() -> void:
	var p = P[0]; reloj_p = p if p.on and p.vivo else null
	if watP.on != (reloj_p != null): watP.on = reloj_p != null
	if not reloj_p: return
	var f: Vector3 = (p.J[12] - p.J[1]).normalized(); var u: Vector3 = (p.J[7] - p.J[22]).cross(f).normalized(); watP.global_transform = Transform3D(Basis(f, u.cross(f).normalized(), u), p.J[1] + u * .046 - f * .035)
func _tocar(p) -> void: # apretar botones con la punta del dedo
	p.near_ui = null
	if not p.es_mano or not p.vivo: return
	for q in paneles:
		if not q.on or (q == watP and reloj_p == p): p.poke.erase(q); continue
		var l: Vector3 = q.to_local(p.tip); var z0: float = p.poke.get(q, 1.0); var u := Vector2(l.x / q.w + .5, .5 - l.y / q.h); var dentro: bool = absf(l.x) < q.w / 2 and absf(l.y) < q.h / 2
		if dentro and l.z < .006 and z0 >= .006 and l.z > -.05: q.s.tap(q.s.at(u)); p.poked = .35
		p.poke[q] = l.z if dentro else 1.0
		if dentro and l.z < .09 and l.z > -.05: p.near_ui = {"k": "ui", "P": q, "b": q.s.at(u), "t": 0.0, "p": p.tip, "poke": true}
func _puntero(p, dt: float) -> void:
	p.leer(cam.global_transform, dt); p.poked = maxf(0, p.poked - dt)
	if not p.on:
		for x in [p.linea, p.punto, p.marca, p.aro, p.lab, p.gun, p.joy]: x.visible = false
		p.near_ui = null; p.tgt = {"k": "", "t": 1e9}; return
	_tocar(p); p.tgt = p.near_ui if p.near_ui else apunta(p); var T: Dictionary = p.tgt
	if T.k == "ui" and T.b: T.P.quiere = T.b
	if p.press and not p.nav and not p.drag:
		var arm: bool = armado(p)
		if arm and cool <= 0 and not (T.k in Accion.LIBRES) and not (p.hold and T.k == "slot") and not fantasma: acc.disparar(p, T)
		acc.sostiene(p, T, dt)
		if T.k == "slot" and not p.tp and not fantasma and not arm:
			p.rep -= dt
			if p.rep <= 0: var c: bool = p.hold != null and p.hold.has("box"); p.rep = .11 if c else .2; p.mas = true; reponer(p, T, c and sim.fits(T.f, T.i, p.hold.box.p) == ""); p.mas = false
		if T.k == "dirt" and not p.tp:
			if int(t / .3) != p.limpio: p.limpio = int(t / .3); snd.suena("clean"); p.vibra(.2, 20)
			sim.cleanDirt(T.d, dt * 1.1)
		if p.scan:
			var s: Dictionary = p.scan
			if not _vale(s): p.scan = null
			elif p.pos.distance_to(lector(s.r)) < .2: p.soltar_scan(); p.press = false; sim.scan(s.r, s.i, true); p.vibra(.6, 30)
	_cursor(p, T); var ar: String = acc.arma_de(p); var v: bool = ar != "" and (acc.hay_pelea() or acc.feria.juego == "tiro") and (armado(p) or T.k == "pato") and not p.hold and p.vivo; p.gun.visible = v; p.gun_tip = null; p.gun.mesh = mundo.mallas["arma." + ("dorada" if ar == "rayos" and sim.pa.X.prem.has("dorada") else ar)] if ar else p.gun.mesh
	if v: p.kick = lerpf(p.kick, 0, 1 - exp(-dt * 14)); p.gun.position = p.pos + p.d * (-.02 - p.kick * .03); p.gun.rotation = Vector3(asin(clampf(p.d.y, -1, 1)) + p.kick * .3, atan2(-p.d.x, -p.d.z), 0); p.gun.scale = Vector3.ONE * 1.25; p.gun_tip = p.gun.position + p.d * .3 + Vector3(0, .035, 0)
func _cursor(p, T: Dictionary) -> void:
	var hay: bool = T.t < 1e8; var c := Color(COL.get(T.k, Accion.COL.get(T.k, "#ffe08a"))); var toque: bool = T.has("poke"); p.linea.visible = not toque and not (p.nav and p.nav.on) and not p.drag and not (p.es_mano and not hay and not p.hold)
	if p.linea.visible: var L := clampf(T.t if hay else 1.2, .05, 6); var y := Vector3.UP if absf(p.d.y) < .99 else Vector3.RIGHT; var x: Vector3 = y.cross(p.d).normalized(); p.linea.global_transform = Transform3D(Basis(x, p.d * L, x.cross(p.d)), p.o + p.d * L / 2); Puntero.pinta(p.linea, Color(c, .5))
	p.punto.visible = hay and T.t > 0
	if p.punto.visible: p.punto.position = T.p; p.punto.scale = Vector3.ONE * (.0035 + T.t * .0028); Puntero.pinta(p.punto, c)
	p.marca.visible = T.has("box") and not (T.k in ["foe", "npc", "mascota", "thief", "bestia", "emp", "pato", "pared", "puesto"])
	if p.marca.visible: var b: AABB = T.box.grow(.006); p.marca.position = b.get_center(); p.marca.scale = b.size; var mal: bool = T.k == "slot" and p.hold and sim.fits(T.f, T.i, p.hold.box.p if p.hold.has("box") else p.hold.p) != ""; Puntero.pinta(p.marca, Color(Color("#ff6a5a") if mal else c, .2))
	var caja: bool = p.hold != null and p.hold.has("box") and T.k == "floor" and cerca_de(T); p.aro.visible = T.k == "floor" and not fantasma and not (p.nav and p.nav.on) and not armado(p) and (puede_saltar(p) or caja)
	if p.aro.visible: p.aro.position = Vector3(T.x, .02, T.z); var ok: bool = sim.walk(T.x, T.z) if caja and not acc.sitio else libre_en(T); Puntero.pinta(p.aro, Color(("#ffe08a" if caja else "#4fe08a") if ok else "#ff6a5a", .85))
	var x := "" if T.k in ["", "ui"] else describe(p, T); p.lab.visible = x != ""
	if x: var D: float = T.p.distance_to(cabeza); p.lab.text = x; p.lab.position = T.p + Vector3(0, .05 + D * .03, 0) - mira * .12; p.lab.pixel_size = (.22 + D * .16) / 900.0
func _en_manos(D: Dictionary) -> void:
	for o in red.otros.values():
		if o.visto and o.lugar == (acc.sitio.k if acc.sitio else ""): _en_mano_de(D, o)
	acc.mn.vuelan(D)
	for p in P:
		if not p.on: continue
		var y := atan2(p.d.x, p.d.z); var H = p.hold
		if H and H.has("box"): mundo.caja(D, H.box, Mundo.pos(p.pos.x + sin(y) * .17, p.pos.y - .2, p.pos.z + cos(y) * .17, y + PI, .46, .28, .35), true)
		elif H and H.has("obj"): acc.en_mano(p)
		elif H and H.has("moch"): pass
		elif H and not H.has("p"): acc.mn.en_mano(p)
		elif H:
			var q: Dictionary = Datos.BY[H.p]
			for i in H.n: var v: Vector3 = Vector3((i % 3 - 1) * .07 * minf(1, H.n - 1), -q.h / 2 + (i / 3) * .06, -.03 * (i / 3)).rotated(Vector3.UP, y) + p.pos; D[q.shape].push(Mundo.pos(v.x, v.y, v.z, y + PI, q.w * .8, q.h * .8, q.d * .8), 1, 1, 1, q.i)
		if p.scan: var q: Dictionary = Datos.BY[p.scan.q.p]; var k := minf(1, .15 / maxf(q.w, q.d)); D[q.shape].push(Mundo.pos(p.pos.x, p.pos.y - q.h * k / 2, p.pos.z, y + PI, q.w * k, q.h * k, q.d * k), 1, 1, 1, q.i)
func _en_mano_de(D: Dictionary, o: Dictionary) -> void: # lo que tienen los compañeros en la mano
	for i in 2:
		if o.manos[i] == null: continue
		var J: PackedVector3Array = o.manos[i]; var f := (J[12] - J[1]).normalized(); var p := (J[5] + J[10]) / 2; var y := atan2(f.x, f.z); var q: Variant = o.tiene[i]
		if o.armas[i] is String and mundo.mallas.has("arma." + o.armas[i]): mundo.cosa("arma." + o.armas[i], Transform3D(Basis.looking_at(f, Vector3.UP if absf(f.y) < .98 else Vector3.RIGHT).scaled(Vector3.ONE * 1.25), p))
		if not q is Array or q.size() != 3: continue
		if q[0] == "e" and Robot.es_pila({"t": q[1], "c": q[2]}): cuerpos.pila({"t": q[1], "c": q[2]}, Transform3D(Basis.IDENTITY, p))
		elif not Datos.BY.has(q[1]) or not q[2] is int: continue
		elif q[0] == "c": mundo.caja(D, {"p": q[1], "n": q[2], "id": 0}, Mundo.pos(p.x + sin(y) * .17, p.y - .2, p.z + cos(y) * .17, y + PI, .46, .28, .35), true)
		else: var e: Dictionary = Datos.BY[q[1]]; D[e.shape].push(Mundo.pos(p.x, p.y - e.h / 2, p.z, y + PI, e.w * .8, e.h * .8, e.d * .8), 1, 1, 1, e.i)
func _cuerpos(dt: float) -> void: # el mío, los de mis compañeros y el del espejo
	cuerpos.abre(dt); var gi := atan2(-acc.mn.cuerpo.x, -acc.mn.cuerpo.z); var J := P.map(func(p): return p.J if p.on else null); var vi := 1.0 if robot.nivel() > .15 else (.35 + .5 * absf(sin(t * 5)))
	var piso: float = rig.position.y - altura() if acc.sitio and acc.sitio.k == "ruta" else 0.0
	if not (acc.sitio and acc.sitio.k == "ruta"): cuerpos.robot({"cab": cam.global_transform, "giro": gi, "look": robot.look, "vivo": vi, "manos": J, "propio": true, "moch": moch.estado == "", "piso": piso})
	else:
		for i in 2:
			if J[i] != null: cuerpos.mano(J[i], i, cuerpos.tinta(robot.look))
	moch.dibuja(cuerpos); espejo = tabP.on and tableta.tab == "robot"
	if espejo: # un doble, al lado de la tableta, que copia los movimientos
		var c: Vector3 = tabP.global_position; var x: Vector3 = tabP.global_basis.x; var n: Vector3 = tabP.global_basis.z; n.y = 0; n = n.normalized(); var b := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); var o := c - x * 1.12 - n * .75; o.y = cabeza.y - .05
		var m := Transform3D(Basis(Vector3.UP, atan2(n.x, n.z) + .35), o) * b * Transform3D(Basis(Vector3.UP, gi), cabeza).affine_inverse(); var K := J.map(func(q): return null if q == null else PackedVector3Array(Array(q).map(func(v): return m * v))); cuerpos.robot({"cab": m * cam.global_transform, "giro": (m.basis * Basis(Vector3.UP, gi)).get_euler().y, "look": robot.look, "vivo": 1.0, "manos": K, "piso": -50.0})
	var aca: String = acc.sitio.k if acc.sitio else ""; var i := 0
	for k in red.otros:
		var o: Dictionary = red.otros[k]
		if i >= nombres.size(): var l := Label3D.new(); l.font = mundo.fuente; l.font_size = 44; l.pixel_size = .0016; l.outline_size = 14; l.outline_modulate = Color("#2a1f14"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.render_priority = 12; l.outline_render_priority = 11; add_child(l); nombres.append(l)
		var l: Label3D = nombres[i]; i += 1; l.visible = o.visto and o.lugar == aca
		if not l.visible: continue
		cuerpos.robot({"cab": o.cab, "giro": o.giro, "look": o.look, "vivo": 0.0 if o.caido else (1.0 if o.vivo > .15 else .35 + .5 * absf(sin(t * 5))), "manos": o.manos, "moch": o.moch, "caido": o.caido}); l.position = o.cab.origin + Vector3(0, .52 if not o.caido else .1, 0); l.text = o.nombre + ("\n¡Ponele una pila!" if o.caido else ("\nSin pila" if o.vivo <= .1 else "")); l.modulate = Color("#ff7a5a") if o.caido or o.vivo <= .1 else Color("#f2e3bd")
	while i < nombres.size(): nombres[i].visible = false; i += 1
	cuerpos.cierra()
func _energia(dt: float) -> void: # la pila se gasta; sin pila queda un minuto
	ruido = maxf(0, ruido - dt); var X: Dictionary = sim.pa.X; sim.pa.escudo = .7 if robot.tiene("blindaje") else 1.0; moch.cuadro(dt)
	if robot.tiene("reparador") and X.vida > 0: X.vida = minf(100, X.vida + dt * .5)
	if sim.remoto and not acc.hay_pelea() and X.vida > 0: X.vida = minf(100, X.vida + dt * 1.2) # al anfitrión lo cura su propia simulación
	for e in robot.tick(dt, cabeza.z > .3 and acc.sitio == null and sim.S.t < 1140, acc.sitio == null and sim.pa.apagon <= 0 or (acc.sitio != null and acc.sitio.k == "refugio")):
		match e:
			"baja": snd.suena("error"); toast("Te queda poca pila: %d %%\nPasá la mano sobre tu hombro, agarrá la mochila y cambiala" % roundi(robot.nivel() * 100))
			"sin": snd.suena("siren"); toast("¡TE QUEDASTE SIN PILA!\nTenés un minuto. La mochila está en tu espalda"); robot.guardar()
			"vuelve": snd.suena("recarga"); toast("Energía recuperada")
			"apagado": X.vida = 0.0; acc.rojo = 1.0; snd.suena("apaga"); sim.emit("cae")
			_:
				snd.suena("beep")
				for p in P: p.vibra(.6, 60)
				if e > 5: toast("Sin pila: te quedan %d segundos" % e)
func _carteles(dt: float) -> void:
	for f in flot:
		if f[1] > 0: f[1] -= dt; f[0].position.y += dt * .35; f[0].modulate.a = clampf(f[1] * 2, 0, 1); f[0].outline_modulate.a = f[0].modulate.a
		f[0].visible = f[1] > 0
	avisoT -= dt; var o := cabeza + mira * 1.6 + Vector3(0, .32, 0)
	if avisoT <= 0:
		aviso.visible = avisos.size() > 0
		if aviso.visible: aviso.text = avisos.pop_front(); avisoT = 2.6 + aviso.text.length() * .025; aviso.position = o
	if aviso.visible: aviso.position = aviso.position.lerp(o, 1 - exp(-dt * 4))
	if sim.S.tut < Datos.TUT.size() and not tabP.on and not acc.sitio:
		tipT -= dt
		if tipT <= 0: tipT = 34; toast("%d. %s\n%s" % [sim.S.tut + 1, Datos.TUT[sim.S.tut][0], Datos.TUT[sim.S.tut][1]])
