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
const Robot := preload("res://src/robot.gd")
const Red := preload("res://src/red.gd")
const Moch := preload("res://src/moch.gd")
const Cuerpos := preload("res://src/cuerpos.gd")
const Fisica := preload("res://src/fisica.gd")
const Ciudad := preload("res://src/ciudad.gd")
static var PARTIDA := "user://partida.dat"; static var OPCIONES := "user://opciones.dat"
var opt := {"turn": 30, "vig": 1, "post": "auto", "nav": 1, "zurdo": 0, "dir": "mano", "vel": 1.0, "foes": 1, "gore": 1, "fast": 0, "music": .4, "sfx": .8, "lento": 1, "ps1": 1}
var sim: Sim; var mundo := Mundo.new(); var snd := Sonido.new(); var rig := XROrigin3D.new(); var cam := XRCamera3D.new(); var P := []; var tableta := Tableta.new(); var cajero := Cajero.new(); var tabP := Panel_.new(); var regP := Panel_.new(); var barP := Panel_.new(); var watP := Panel_.new(); var paneles := []; var etiquetas: SubViewport; var cuerpos: Cuerpos; var robot: Robot; var red: Red; var moch: Moch; var nombres := []; var ruido := 0.0; var espejo := false; var _cd := 0
var jugando := false; var editar := false; var fantasma = null; var fantasmaM := MeshInstance3D.new(); var ultimo; var cabeza := Vector3(4, 1.65, 2.2); var mira := Vector3.FORWARD; var ojos := 1.65; var calib := 9.0; var clave := ""; var sucio := 2; var precios := true; var itemT := 0.0; var ultCab := Vector3.INF; var ultMira := Vector3.ZERO; var reloj_p = null
var cool := 0.0; var vigA := 0.0; var vineta: MeshInstance3D; var girado := false; var pasoD := 0.0; var avisos := []; var avisoT := 0.0; var aviso := Label3D.new(); var tipT := 3.0; var flot := []; var guardaT := 0.0; var t := 0.0; var pendiente := 0.0; var par := false; var best := {}; var _o := Vector3.ZERO; var _d := Vector3.ZERO
var cartel := Label3D.new(); var telon: MeshInstance3D; var probando := false; var acc: Accion; var deco; var remate := 0; var fis: Fisica; var ciu: Ciudad; var dt := .011; var adentro := 0.0; var ruidos := []; var lejos := false; var lugar_ := ""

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
	Datos.cargar(); add_child(mundo); add_child(snd); await mundo.cargar(_paso); await _paso("Afinando la radio…"); snd.cargar(); _opciones(); _abrir_partida(); _armar()
	await _paso("Limpiando el óxido de las góndolas…"); rig.position = Vector3(4, 0, 2.2); clave = _clave(); mundo.construir(sim); mundo.acomodar(sim); cabeza = cam.global_position; await _paso("Levantando la ciudad…"); ciu.trae([Vector3(4, 0, 2)], true); fis.local(); await _calentar(); telon.queue_free(); empezar()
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
	var l := mundo.dyn.values() + mundo.gente.lotes.values() + [mundo.tags, mundo.suciedad, mundo.torreta, mundo.rayoL, mundo.chispaL, mundo.gotaL, mundo.sangreL, mundo.fuegoL, cuerpos.sombra] + cuerpos.L.values() + ciu.lotes.values(); var ext := [mundo.camion, fantasmaM, acc.linterna]
	for p in P: ext.append_array([p.marca, p.joy, p.lab])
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
	tableta.preparar(self, 1280, 800); cajero.preparar(self, 640, 640); var bar := Pantalla.new(); bar.preparar(self, 720, 130, _barra); var rel := Pantalla.new(); rel.preparar(self, 320, 250, _reloj); paneles = [tabP, barP, regP, watP]
	rig.add_child(tabP); rig.add_child(barP); add_child(regP); add_child(watP); tabP.preparar(tableta, .74); regP.preparar(cajero, .4); barP.preparar(bar, .5); watP.preparar(rel, .115)
	for i in 2: var p := Puntero.new(); add_child(p); p.g = self; p.preparar(i, rig, mundo); p.baja.connect(baja); p.sube.connect(sube); p.usa.connect(usa); p.deja.connect(deja); p.menu.connect(alternar_tableta); p.boton.connect(func(q, c): acc.arm.boton(q, c)); P.append(p)
	ultimo = P[1]; etiquetas = SubViewport.new(); etiquetas.size = Vector2i(2048, 1024); etiquetas.disable_3d = true; etiquetas.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(etiquetas); var e := Pantalla.new(); e.preparar(self, 2048, 1024, _etiquetas); etiquetas.add_child(e); mundo.tags.mi.material_override.set_shader_parameter("t", etiquetas.get_texture())
	cuerpos = Cuerpos.new(mundo); fantasmaM.material_override = mundo.mat("fantasma", {}, 10); fantasmaM.visible = false; add_child(fantasmaM); var q := QuadMesh.new(); q.size = Vector2(2, 2); vineta = mundo.pieza(q, mundo.mat("vineta", {}, 120), cam); vineta.position.z = -.42; vineta.visible = false
	robot = Robot.abrir(); red = Red.new(self); fis = Fisica.new(self); acc = Accion.new(self); moch = Moch.new(self); _ciudad(); _hereda(); deco.cargar(); mundo.etiquetar(self); snd.tema(sim.pa.X.tema)
	for _i in 4: flot.append([Label3D.new(), 0.0])
	for l in [aviso] + flot.map(func(f): return f[0]): l.font = mundo.fuente; l.font_size = 60; l.pixel_size = .0011; l.outline_size = 26; l.outline_modulate = Color("#2a1f14"); l.modulate = Color("#ffcf7a"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 32; l.outline_render_priority = 31; l.visible = false; add_child(l)
func empezar() -> void:
	colocar(); jugando = true; calib = 0; sucio = 2; precios = true; tipT = 1.5; guardar_opciones(); snd.arrancar(); snd.suena("open"); _utiles()
	if not FileAccess.file_exists(Robot.ARCHIVO): robot.guardar(); toast("Agarrá las cosas con el botón de agarre\no cerrando la mano. Pesan y se caen"); toast("La mochila está en tu espalda:\nagarrala por encima del hombro")
func _ciudad() -> void: # la ciudad de esta partida
	if ciu: ciu.desmontar()
	ciu = Ciudad.new(sim, mundo.medidas); ciu.montar(mundo, mundo.mats.manzana, mundo.mats.movil, mundo.mallas, mundo.fuente); fis.limpia()
func _hereda() -> void: # partidas de antes: las armas que ya estaban fabricadas pasan a las fundas
	var X: Dictionary = sim.pa.X
	if X.has("v3"): return
	X.v3 = 1
	for k in ["machete", "recortada"]:
		if X.armas.has(k): var i := robot.arm.find(null); if i >= 0: robot.arm[i] = acc.arm.nueva(k, 2)
	if X.armas.has("recortada"): robot.mun.recortada += 8
func _utiles() -> void: # el lampazo y el matafuego del súper, si no están por ningún lado
	if sim.remoto: return
	for q in [["lam", 1, Transform3D(Basis(Vector3.RIGHT, .13), Vector3(2.72, 1.22, -.34))], ["mat", 1.0, Transform3D(Basis.IDENTITY, Vector3(2.42, .31, -.28))]]:
		var hay: bool = fis.lista().any(func(e): return e.d.has(q[0]) and absf(e.x) + absf(e.z) < 40) or P.any(func(p): return p.hold and p.hold.has(q[0]))
		if not hay: fis.crea({q[0]: q[1]}, q[2])._b.sleeping = true
func colocar() -> void: rig.rotation = Vector3.ZERO; rig.position = Vector3(4 - cam.position.x, altura(), 2.2 - cam.position.z); cabeza = cam.global_position; fis.planta(Vector3.ZERO)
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
	snd.vol.music = opt.music; snd.vol.sfx = opt.sfx; rig.position.y = altura() + (fis.pies if fis else 0.0)
func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_WM_CLOSE_REQUEST or n == NOTIFICATION_WM_GO_BACK_REQUEST: _dormir()
func _dormir() -> void:
	if jugando: _vaciar_manos(); guardar(); get_tree().paused = false; AudioServer.set_bus_mute(0, true)
func _despertar() -> void: AudioServer.set_bus_mute(0, false)
func _vaciar_manos() -> void:
	for p in P:
		if acc.mn.agarre[p.i] != null: acc.mn.agarre[p.i].f.erase("_ag"); acc.mn.agarre[p.i] = null
		if p.hold and p.hold.has("obj"): p.hold.v.ofrece = true; p.hold = null
		elif p.hold and not moch.mete(p.hold): fis.suelta(p)
		p.hold = null; p.press = false; p.press_g = false; sucio = 2
func entra_a_otra(s, p: Vector2) -> void: # paso a la partida de otro; la mía queda guardada
	sim.remoto = false; guardar(); _suelta_sitio(); sim = s; sim.gore = mundo.gore; _limpiar(); _ciudad(); deco.cargar(); sim.pa.vi.etiqueta(); colocar(); ciu.trae([Vector3(p.x, 0, p.y)], true); rig.position += Vector3(p.x - cabeza.x + 1.0, 0, p.y - cabeza.z); cabeza = cam.global_position; fis.planta(Vector3.ZERO); cerrar_tableta(); toast("Estás en la partida de " + red.otros[0].nombre); snd.suena("open")
func vuelve_a_lo_mio() -> void:
	_suelta_sitio(); _abrir_partida(); sim.gore = mundo.gore; sim.pa.vi.etiqueta(); _limpiar(); _ciudad(); deco.cargar(); colocar(); snd.suena("close")
func _suelta_sitio() -> void:
	_vaciar_manos(); sim.pa.despues(); fin_fantasma() if fantasma else null
	if acc.sitio: acc.sitio = null; mundo.salir()
func reiniciar(plus := false) -> void:
	if red.activa(): toast("Primero cerrá la partida compartida"); return
	var h: Dictionary = sim.pa.vi.hereda() if plus else {"dif": sim.pa.X.dif}
	sim = Sim.new(); sim.pa.X.merge(h, true); sim.pa.vi.etiqueta(); sim.gore = mundo.gore; _limpiar(); _ciudad(); deco.cargar(); colocar(); cerrar_tableta(); tipT = 2; _utiles(); guardar()
func _limpiar() -> void:
	clave = ""; fantasma = null; editar = false; sucio = 2; precios = true
	for p in P: p.hold = null; p.scan = null; acc.mn.agarre[p.i] = null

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
func de_afuera(k: String, d: Variant) -> void: tableta.sucia = true; cajero.sucia = true; _novedad(k, d)
func recibe_pila(q: Dictionary, de: String) -> void:
	var estaba := caido()
	if not robot.recibe(q): toast(de + " te quiso dar una pila\npero no te entran más"); return
	robot.guardar(); snd.suena("recarga"); toast(de + (" te revivió con una pila" if estaba else " te dio una pila"))
	if estaba: sim.pa.X.vida = maxf(sim.pa.X.vida, 45); acc.levanta()
func caido() -> bool: return robot.apagado or sim.pa.X.vida <= 0
func ciu_ruido(p: Vector3, n: float) -> void: # ruido que oyen los enemigos y la bestia
	ruidos.append([p, n, .5]); ruido = maxf(ruido, .25 if n >= .6 else 0.0); if n >= .6 and not lejos: sim.pa.vi.oye(2.0)
func agachado() -> bool: return cabeza.y - rig.position.y + altura() < 1.2
func vel() -> float: return opt.vel * (1.25 if robot.tiene("propulsor") else 1.0)
func recentrar() -> void: calib = 0; cerrar_tableta(); toast("Mirá al frente: calibro la altura")
func modo_editar(v: bool) -> void:
	editar = v
	if v: cerrar_tableta(); toast("Tocá un mueble para moverlo o venderlo")
func ubicar(k: String) -> void: cerrar_tableta(); editar = false; fantasma = {"k": k, "r": 0, "x": 0.0, "z": 0.0, "f": null, "ptr": ultimo, "err": "", "key": ""}; toast("Se mueve con tu mano, delante tuyo.\nGatillo para confirmar; el agarre lo gira")
func cerrar_tableta() -> void: tabP.on = false
func alternar_tableta() -> void:
	if not jugando: return
	if fantasma: fin_fantasma(); return
	if tabP.on: cerrar_tableta(); return
	var y := atan2(-mira.x, -mira.z); tabP.position = rig.to_local(cabeza + mira * .47 + Vector3(0, -.17, 0)); tabP.rotation = Vector3(-.3, y - rig.rotation.y, 0); tabP.on = true; snd.suena("click")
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
func _reloj(s) -> void: # lo justo: hora, plata, vida, pila y dos botones grandes
	var S := sim.S; var X: Dictionary = sim.pa.X; var n: float = robot.nivel(); s.fondo("#20180d"); s.title(Pantalla.reloj(S.t), 14, 32, 44, "#ffbe55"); s.title(Datos.pesoK(S.money), 306, 32, 34, "#ffbe55", "right", 170)
	for q in [["VIDA", X.vida / 100.0, "#c8452c" if X.vida < 40 else "#7fae3a", "%d" % ceili(X.vida), 62], ["PILA", n, "#e8a92e" if n > .15 else "#ff5a3a", "%d %%" % ceili(n * 100) if n > 0 else "%d s" % ceili(robot.resto), 100]]: s.rect(8, q[4], 304, 32, "#3a2a18", 9); s.rect(8, q[4], maxf(18, 304 * q[1]), 32, q[2], 9); s.text(q[0], 20, q[4] + 17, 18, "#ffffff", "left", 90, 700); s.text(q[3], 302, q[4] + 17, 20, "#ffffff", "right", 120, 700)
	s.btn("w", "MENÚ", 8, 144, 148, 96, alternar_tableta, {"bg": s.C.blue, "px": 34}); s.btn("mo", "MOCHILA", 164, 144, 148, 96, func(): moch.alternar(), {"bg": "#5a2a1a" if n < .15 else "#7a5a2c", "px": 28})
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
	if tt < best.t: best = o; best.t = tt; best.p = _o
func _prueba(p, b: AABB, o: Dictionary, _maxi := 0.0, _cerca := false) -> void: # solo vale lo que la mano toca
	var q: Vector3 = p.pos.clamp(b.position, b.end); var d := q.distance_to(p.pos)
	if d < .09: o.box = b; _fija(d + minf(b.size.length(), 2) * .02, o)
func apunta(p) -> Dictionary: # qué está tocando esta mano
	_o = p.pos; _d = p.d; best = {"t": 1e9, "k": ""}; var H = p.hold; var con: bool = H != null and H.has("box"); var uni: bool = H != null and H.has("p")
	if H != null and H.has("obj"): return best
	if fantasma: return best
	if acc.sitio: acc.apunta(p, H); return best
	if editar:
		for f in sim.S.furn: _prueba(p, caja_mueble(f, 1.6 if Datos.FURN[f.k].has("slots") or Datos.FURN[f.k].has("rack") else 1.0).grow(.08), {"k": "furn", "f": f})
		return best
	if not lejos:
		var r = cajero.r
		if r and r.get("_phase") == "scan" and not H:
			for i in r._items.size():
				var q: Dictionary = r._items[i]
				if q.ok or q.fly or q.held: continue
				var c := Mundo.cinta(r, i, false); _prueba(p, centrado(c.x, c.z, .15, .15, c.y, minf(.24, Datos.BY[q.p].h) + .02), {"k": "belt", "r": r, "q": q, "i": i})
		if not uni:
			for b in sim.S.boxes:
				if (b.at == "f" or (b.at == "r" and not con)) and absf((b.x if b.at == "f" else sim.furn(b.f).x) - _o.x) < 1: _prueba(p, caja_caja(b), {"k": "box", "b": b})
		if H == null or con or uni:
			for f in sim.S.furn:
				var D: Dictionary = Datos.FURN[f.k]
				if Vector2(f.x - _o.x, f.z - _o.z).length() > 1.9: continue
				if D.has("slots"):
					for k in D.slots.size():
						if H or f.slots[k].n: _prueba(p, caja_espacio(f, k).grow(.05 if con else 0.0), {"k": "slot", "f": f, "i": k})
				if D.has("rack") and con: _prueba(p, caja_mueble(f, 1.9), {"k": "rack", "f": f})
				if D.has("online"): _prueba(p, caja_mueble(f, 1.15), {"k": "order", "f": f})
		for c in sim.cust:
			if c.st == "flee": _prueba(p, centrado(c.x, c.z, .7, .7, 0, 1.8), {"k": "thief", "c": c})
		if H == null: _prueba(p, AABB(Vector3(5.22, 1.44, -.24), Vector3(.8, .36, .3)), {"k": "sign"})
	var otro = P[1 - p.i]
	if otro.hold and otro.hold.has("box") and otro.fis and (not H or (uni and H.p == otro.hold.box.p)) and (otro.fis.T * Vector3(0, .2, 0)).distance_to(p.pos) < .26: _fija(.02, {"k": "held", "o": otro})
	acc.apunta(p, H); return best
func describe(p, T: Dictionary) -> String:
	var H = p.hold; var BY := Datos.BY
	match T.k:
		"box": return "Apilar acá" if H else "%s\nCaja con %d" % [BY[T.b.p].name, T.b.n]
		"slot":
			var s: Dictionary = T.f.slots[T.i]
			if H: var id: String = H.box.p if H.has("box") else H.p; var e := sim.fits(T.f, T.i, id); return e if e else ("%s\n%d de %d%s" % [BY[id].name, s.n if s.p == id else 0, sim.cap(T.f, T.i, BY[id]), "\nGatillo para reponer" if H.has("box") and not p.press and not p.es_mano else ""])
			return "%s · %s\n%d de %d" % [BY[s.p].name, Datos.peso(sim.S.price[s.p]), s.n, sim.cap(T.f, T.i, BY[s.p])]
		"rack": return "Estantería llena" if sim.rackFree(T.f) < 0 else "Guardar la caja"
		"order": return "Poner en el pedido" if H and H.has("p") else "%d pedidos pendientes" % sim.S.orders.size()
		"belt": return ""
		"thief": return "¡Atrapalo!"
		"held": return ("Devolver " if H else "Sacar ") + BY[T.o.hold.box.p].name
		"furn": return Datos.FURN[T.f.k].name + "\nMover o vender"
		"sign": return {"pre": "Abrir el súper", "open": "Abierto hasta las 21", "closing": "Terminá de atender", "closed": "Cerrar el día"}[sim.S.phase]
		"cosa": return fis.nombre(T.e.d)
	return acc.describe(p, T)

# ---------- agarrar, soltar y usar ----------
func baja(p) -> void: # cerró la mano
	if not jugando or caido(): return
	ultimo = p; p.press_g = true
	if p.near_ui:
		if p.near_ui.P == tabP: p.drag = [rig.to_local(p.pos), tabP.position]
		return
	if fantasma: girar_fantasma(); return
	if p.hold != null: return
	if moch.baja(p) or acc.arm.agarra_dos(p) or acc.arm.saca(p) or acc.mn.enemigo_a_mano(p): return
	var T := apunta(p); var e = fis.cerca(p); p.tgt = T
	if e != null and not T.k in ["held", "belt", "slot", "obj"]: levanta(p, e); return
	if T.k: actuar(p, T); return
	if p.es_mano and opt.nav: p.nav = {"a": rig.to_local(p.ancla()), "k": 0, "on": false}
func levanta(p, e: Dictionary) -> void: # una cosa suelta pasa a la mano
	if e.id is String: # estaba ahí desde siempre: ya no está para nadie más
		sim.pa.X.ciu.tom[e.id] = 1; sim.stat("hallazgos")
		if e.d.has("mis"): acc.encontro(e.d)
	p.toma(e); snd.golpe("take", p.pos); p.vibra(clampf(fis.medida(p.hold)[2] * .25, .25, 1), 40); sucio = 2; acc.arm._ensena(p.hold.arma) if p.hold.has("arma") else null; acc.mn.una_vez("moc", "Para guardarlo, soltalo detrás de tu hombro:\nva a la mochila") if not p.hold.has("box") and cabeza.z > 4 else null
func actuar(p, T: Dictionary) -> void:
	var H = p.hold
	match T.k:
		"furn": fantasma = {"k": T.f.k, "r": T.f.r, "x": T.f.x, "z": T.f.z, "f": T.f, "ptr": p, "err": "", "key": ""}; T.f._hide = true; mundo.acomodar(sim); fis.sucia = true; sucio = 2; snd.suena("box")
		"belt": p.scan = {"r": T.r, "q": T.q, "i": T.i}; T.q.held = true; snd.suena("take")
		"box":
			if not H: sim.take(T.b); p.hold = {"box": T.b, "_ab": true}; p.fis.T.origin = Vector3(T.b.x, T.b.y, T.b.z) if T.b.has("x") else p.fis.T.origin; snd.suena("box"); p.vibra(.8, 50); sucio = 2; fis.sucia = true; tut(0)
		"slot":
			if not H:
				var id := sim.pull(T.f, T.i)
				if id: p.hold = {"p": id, "n": 1}; snd.suena("take"); p.vibra(.3, 20); sucio = 2
		"order":
			tableta.ir("online")
			if not tabP.on: alternar_tableta()
		"held":
			var b: Dictionary = T.o.hold.box
			if b.n and not H:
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
		_: acc.actuar(p, T)
func usa(p) -> void: # apretó el gatillo
	if not jugando or caido(): return
	ultimo = p; p.press = true; p.rep = 0
	if p.near_ui: p.near_ui.P.s.tap(p.near_ui.b); p.poked = .35; return
	if fantasma: poner_fantasma(); return
	var H = p.hold
	if H == null:
		var T := apunta(p)
		if T.k and not T.k in ["slot", "belt", "box", "held", "obj"]: actuar(p, T)
	elif H.has("arma"): acc.arm.gatillo(p, true)
	elif H.has("cam"): deco.foto(p)
func deja(p) -> void: p.press = false; deco.suelta(p.i)
func sube(p) -> void: # abrió la mano
	p.press_g = false; p.drag = null; deco.suelta(p.i)
	if moch.sube(p): return
	if acc.mn.sube(p): sucio = 2; return
	if p.nav: p.nav = null; p.joy.visible = false; return
	if p.scan:
		var s: Dictionary = p.scan; p.soltar_scan()
		if _vale(s) and not s.q.ok and p.pos.distance_to(lector(s.r)) < .3: sim.scan(s.r, s.i, true)
		return
	if p.hold != null: suelta(p)
func suelta(p) -> void: # en un lugar donde va, se queda; si no, cae
	var H = p.hold
	if H.has("obj"): acc.soltar_obj(p); return
	if moch.deja(p) or acc.arm.enfunda(p): return
	if coloca(p, apunta(p)): sucio = 2; fis.sucia = fis.sucia or H.has("box"); return
	fis.suelta(p)
func coloca(p, T: Dictionary) -> bool:
	var H = p.hold; var caja: bool = H.has("box")
	match T.k:
		"slot":
			if caja: return false
			if sim.fits(T.f, T.i, H.p) != "": snd.suena("error"); return false
			while H.n > 0 and sim.fits(T.f, T.i, H.p) == "": sim.put(T.f, T.i, H.p); H.n -= 1; sim.stat("stocked"); sim.gain(.12); tut(1)
			snd.suena("put"); p.vibra(.3, 20)
			if H.n < 1: p.hold = null; return true
			return false
		"rack":
			if sim.putRack(H.box, T.f): p.hold = null; snd.suena("box"); return true
		"box":
			if caja and sim.putFloor(H.box, 0, 0, T.b): p.hold = null; snd.suena("box"); return true
		"held":
			if H.has("p") and H.p == T.o.hold.box.p: T.o.hold.box.n += H.n; p.hold = null; snd.suena("put"); return true
		"order":
			if H.has("p"):
				var k := 0
				while H.n and sim.fillOrder(H.p): H.n -= 1; k += 1
				if k: snd.suena("put")
				else: snd.suena("error"); toast("Ningún pedido necesita ese producto")
				if H.n < 1: p.hold = null; return true
	return acc.coloca(p, T)
func _vale(s: Dictionary) -> bool: return s.r.has("_items") and s.i < s.r._items.size() and is_same(s.r._items[s.i], s.q)
static func lector(r: Dictionary) -> Vector3: var v := Sim.rot(r, .24, .16); return Vector3(v.x, .95, v.y)
func reponer(p, T: Dictionary) -> void: # de la caja abierta al estante, de a una
	var B: Dictionary = p.hold.box; var id: String = B.p
	if sim.fits(T.f, T.i, id) != "":
		if p.rep > -1: snd.suena("error"); p.vibra(.6, 40); p.rep = 9
		return
	sim.put(T.f, T.i, id); B.n -= 1; sim.stat("stocked"); sim.gain(.12); snd.suena("put"); p.vibra(.25, 15); sucio = 2; tut(1)
	if sim.empty(B): p.hold = null
func girar_fantasma() -> void: fantasma.r = (fantasma.r + 1) % 4; snd.suena("click")
func fin_fantasma() -> void:
	if fantasma and fantasma.f: fantasma.f._hide = false
	fantasma = null; mundo.acomodar(sim); sucio = 2; fis.sucia = true
func poner_fantasma() -> void:
	if fantasma.err: snd.suena("error"); toast(fantasma.err); return
	var g: Dictionary = fantasma
	if g.f: g.f._hide = false; sim.moveFurn(g.f, g.x, g.z, g.r)
	elif sim.buyFurn(g.k, g.x, g.z, g.r) == null: snd.suena("error"); return
	fantasma = null; snd.suena("build"); sucio = 2; fis.sucia = true
func _fantasma() -> void: # el mueble flota delante y sigue a la mano: más lejos si se estira el brazo
	fantasmaM.visible = fantasma != null
	if not fantasma: return
	var p = fantasma.ptr
	if not p.on: p = P[1 - p.i]; fantasma.ptr = p
	if p.on: var w: Vector3 = p.pos - cabeza; w.y = 0; w = w * 3.2 + mira * .6; var v := Sim.snap(fantasma.k, fantasma.r, cabeza.x + w.x, cabeza.z + w.z); fantasma.x = v.x; fantasma.z = v.y
	var k := "%s|%s|%s" % [fantasma.x, fantasma.z, fantasma.r]
	if k != fantasma.key: fantasma.key = k; fantasma.err = sim.canPlace(fantasma.k, fantasma.x, fantasma.z, fantasma.r, fantasma.f)
	fantasmaM.mesh = mundo.mallas["mueble." + fantasma.k]; fantasmaM.position = Vector3(fantasma.x, .01, fantasma.z); fantasmaM.rotation.y = fantasma.r * PI / 2; fantasmaM.material_override.set_shader_parameter("c", Color("#ff6a5a") if fantasma.err else Color("#7dffa8"))

# ---------- movimiento ----------
func giro() -> float: return deg_to_rad(opt.turn if opt.turn else 30)
func _region(x: float, z: float) -> int: return sim.R[Sim.cel(x, z)]
func caminar(dx: float, dz: float) -> void:
	if caido(): return
	var d := Vector3(dx, 0, dz)
	if acc.sitio: # en el sueño no hay cuerpos: se camina por la grilla
		if not acc.sitio.libre(cabeza.x + dx, cabeza.z): d.x = 0
		if not acc.sitio.libre(cabeza.x, cabeza.z + dz): d.z = 0
	else: d = fis.camina(d)
	rig.position += d; cabeza += d; fis.valida += d
	pasoD += d.length()
	if pasoD > .75: pasoD = 0; snd.paso(cabeza, acc.pisa())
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
			n.on = true; n.f = mira.rotated(Vector3.UP, -rig.rotation.y); n.r = Vector3(-n.f.z, 0, n.f.x); n.walk = p.lado == ("right" if opt.zurdo else "left")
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
			if l > .15: var hd: Vector3 = p.d if opt.dir == "mano" else mira; var d: Vector3 = Vector3(v.x / l, 0, -v.y / l).rotated(Vector3.UP, atan2(-hd.x, -hd.z)) * 2.3 * vel() * minf(1, l) * dt; caminar(d.x, d.z); mv = true
		elif not p.es_mano:
			if not opt.turn and not fantasma:
				if absf(v.x) > .2: girar(-v.x * dt * 1.9); mv = true
			elif absf(v.x) > .65 and not girado:
				girado = true
				if fantasma: fantasma.r = (fantasma.r + (3 if v.x > 0 else 1)) % 4; snd.suena("click")
				else: girar(-signf(v.x) * giro())
			elif absf(v.x) < .35: girado = false
	vigA = lerpf(vigA, 1.0 if mv and opt.vig else 0.0, 1 - exp(-dt * 9)); vineta.visible = vigA > .02; vineta.material_override.set_shader_parameter("a", vigA)

# ---------- novedades de la simulación ----------
func _novedades() -> void:
	var l := sim.ev; sim.ev = []
	if l.size(): tableta.sucia = true; cajero.sucia = true
	for e in l: red.difunde(e[0], e[1]); _novedad(e[0], e[1])
func _oye(x: float, z: float, r: float) -> bool: return Vector2(x - cabeza.x, z - cabeza.z).length() < r
func _novedad(k: String, d: Variant) -> void:
	var pk := Datos.pesoK
	match k:
		"manzana", "manzana_fuera": pass
		"layout":
			fis.sucia = true
			if clave == _clave(): mundo.acomodar(sim)
			sucio = 2
		"items", "boxes": sucio = maxi(sucio, 1); fis.sucia = fis.sucia or k == "boxes"
		"tags": precios = true
		"day":
			precios = true; sucio = 2
			if sim.S.event: toast(sim.S.event.t + "\n" + sim.S.event.d)
		"beep":
			if _oye(d.x, d.z, 7): snd.suena("beep")
		"pay":
			if opt.fast: d._pay.typed = d._pay.total; d._pay.back = d._pay.due
		"dice":
			pass
		"sold":
			if _oye(d.r.x, d.r.z, 8): snd.suena("cash"); dinero(Vector3(d.r.x, 1.6, d.r.z), "+ " + Datos.peso(d.t))
		"raid":
			snd.suena("siren"); cerrar_tableta()
			if fantasma: fin_fantasma()
			editar = false; toast("¡VIENE %s!\n%s" % Accion.E.JEFES[d.j] if d.boss else "¡ASALTO! %d saqueadores en camino\n%s" % [d.n, "Tus armas: cintura y pecho" if robot.arm.any(func(q): return q != null) else "Sin armas: tirales lo que tengas a mano"]); guardar()
		"raidend":
			snd.suena("win" if d.won else "close")
			if d.won: fiesta()
			toast("¡Asalto rechazado!\nTu fama crece en todo el páramo" if d.won else "Se fueron con mercadería y dinero\nPerdiste " + pk.call(d.lost))
		"robbed": snd.suena("error"); toast("El jefe vació la caja: " + pk.call(d))
		"shot": mundo.rayo(d.a, d.b); snd.suena("laser")
		"chime":
			if _oye(4, 0, 9): snd.suena("chime")
		"level": snd.suena("level"); fiesta(); toast("¡Nivel %d!" % d + "")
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
	dt = minf(.1, dt_); t += dt; cabeza = cam.global_position; var m := -cam.global_basis.z; m.y = 0
	if m.length() > .05: mira = m.normalized()
	if calib < 1:
		calib += dt
		if calib >= 1:
			var a := altura(); ojos = clampf(cabeza.y - rig.position.y, .6, 2.1); rig.position.y += altura() - a
			if altura() > .05: toast("Modo sentado: ajusté la altura")
	_palancas(dt); fis.cabeza(dt); cool -= dt; guardaT += dt
	if guardaT > 45 and not fantasma and acc.sitio == null and not sim.pa.vi.agu: guardar()
	if not opt.foes and not sim.remoto: sim.foes = []; ciu.foes = []; sim.raid = null; sim.S.raidAt = 0; sim.pa.golpes = null; sim.pa.fuegos = []; sim.pa.vi.bes = null; sim.pa.vi.agu = null
	if not opt.foes and not sim.remoto and sim.pa.flag("final") and sim.pa.X.fin == "" and sim.S.phase == "open" and sim.pa.charla == null: sim.pa.gano() # sin peleas, la historia igual termina
	_caja_cercana(); _barra_lugar(dt); _reloj_lugar()
	for q in paneles: q.cuadrar(dt, 1.0 if q == watP else .5); q.quiere = null
	pendiente += dt; par = not par
	red.cuadro(dt); _energia(dt)
	if par and acc.sitio == null and not sim.remoto: sim.tick(pendiente); pendiente = 0 # la simulación va a media velocidad de cuadro; las personas se suavizan al dibujar
	if acc.sitio: pendiente = minf(pendiente, .1)
	if acc.sitio == null: _recorre()
	fis.cuadro(dt); acc.cuadro(dt); _novedades(); snd.ambiente((adentro if not acc.en("refugio") else 0.0) if acc.sitio == null else 1.0, mundo.tormenta, sim.raid != null or acc.caza, cabeza.z > 0, lejos or acc.sitio != null, t, dt)
	for p in P: _puntero(p, dt)
	for q in paneles: q.s.hover(q.quiere)
	if acc.sitio: mundo.cuadrar_sitio(sim, dt, cabeza, mira, _en_manos); _cuerpos(dt); mundo.cierra_cosas(); _carteles(dt); return
	if clave != _clave(): clave = _clave(); mundo.construir(sim); mundo.acomodar(sim); sucio = 2; fis.sucia = true
	_fantasma()
	if precios: precios = false; etiquetas.get_child(0).queue_redraw(); etiquetas.render_target_update_mode = SubViewport.UPDATE_ONCE
	itemT -= dt
	if ultMira.dot(mira) < .86 or ultCab.distance_to(cabeza) > .8: sucio = maxi(sucio, 1)
	if not lejos and not par and (sucio == 2 or (sucio and itemT <= 0)): sucio = 0; itemT = .2; ultCab = cabeza; ultMira = mira; mundo.productos(sim, cabeza, mira)
	mundo.piso_y = fis.pies; mundo.estilo = float(opt.ps1); mundo.cuadrar(sim, dt, cabeza, mira, _en_manos, lejos, adentro, ciu, acc.arm); _cuerpos(dt); mundo.cierra_cosas(); _carteles(dt)
func _recorre() -> void: # la ciudad alrededor: qué manzanas hay, dónde estoy, quién me oye
	var ps := [cabeza]
	if red.modo == "anfitrion": ps += red.otros.values().filter(func(o): return o.visto and o.lugar == "").map(func(o): return o.cab.origin)
	ciu.trae(ps); ciu.mira(cabeza, fis.pies); var bl := ciu.bloque(cabeza.x, cabeza.z); var man: Dictionary = sim.pa.X.ciu.get_or_add("man", {}); var bk := "%d,%d" % [bl.x, bl.y]
	if not man.has(bk): man[bk] = 1
	lejos = Vector2(maxf(0, absf(cabeza.x - 8) - 14), maxf(0, absf(cabeza.z + 6) - 18)).length() > 24 or (ciu.adentro != null and not ciu.adentro[0].k in ["refugio", "feria"])
	var e = ciu.adentro; adentro = move_toward(adentro, 1.0 if e != null and not e[0].get("abierto", false) else 0.0, dt * 2.6); var n: String = e[0].id if e != null else ""
	if n != lugar_: lugar_ = n; acc.entro(e)
	for r in ruidos: r[2] -= dt
	ruidos = ruidos.filter(func(r): return r[2] > 0)
	if sim.remoto: return
	var js := [] if caido() else [{"id": red.yo, "p": Vector3(cabeza.x, fis.pies, cabeza.z), "ag": agachado(), "ruido": ruidos.any(func(r): return r[1] >= .6)}]
	for i in red.otros:
		var o: Dictionary = red.otros[i]
		if o.visto and o.lugar == "" and not o.caido: js.append({"id": i, "p": o.cab.origin - Vector3(0, o.get("alto", 1.6), 0), "ag": o.ag, "ruido": o.get("ruido", false)})
	ciu.tick(dt, js)
func _caja_cercana() -> void: # la pantalla aparece al pararse detrás de una caja
	var yo = null
	if acc.sitio or lejos: regP.on = false; cajero.r = null; return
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
	if not reloj_p: watP.on = false; return
	var f: Vector3 = (p.J[12] - p.J[1]).normalized(); var u: Vector3 = (p.J[7] - p.J[22]).cross(f).normalized(); watP.global_transform = Transform3D(Basis(f, u.cross(f).normalized(), u), p.J[1] + u * .046 - f * .035)
	watP.on = u.dot((cabeza - watP.global_position).normalized()) > (.1 if watP.on else .25) # solo al girar la muñeca hacia los ojos: de atrás tapaba la vista
func _tocar(p) -> void: # apretar botones con la punta del dedo
	p.near_ui = null
	if not p.vivo or p.hold != null: return
	for q in paneles:
		if not q.on or (q == watP and reloj_p == p): p.poke.erase(q); continue
		var l: Vector3 = q.to_local(p.tip); var z0: float = p.poke.get(q, 1.0); var u := Vector2(l.x / q.w + .5, .5 - l.y / q.h); var dentro: bool = absf(l.x) < q.w / 2 and absf(l.y) < q.h / 2
		if dentro and l.z < .006 and z0 >= .006 and l.z > -.06 and p.poked <= 0: q.s.tap(q.s.at(u)); p.poked = .3; p.vibra(.5, 25)
		p.poke[q] = l.z if dentro else 1.0
		if absf(l.x) < q.w / 2 + .03 and absf(l.y) < q.h / 2 + .03 and l.z < .1 and l.z > -.08: p.near_ui = {"k": "ui", "P": q, "b": q.s.at(u) if dentro else null, "t": 0.0, "p": p.tip}
func _puntero(p, dt: float) -> void:
	p.leer(cam.global_transform, dt); p.poked = maxf(0, p.poked - dt)
	if not p.on:
		for x in [p.marca, p.lab, p.joy]: x.visible = false
		p.near_ui = null; p.tgt = {"k": "", "t": 1e9}; return
	fis.acomoda_mano(p); _tocar(p); p.tgt = p.near_ui if p.near_ui else apunta(p); var T: Dictionary = p.tgt; var H = p.hold
	if T.k == "ui" and T.b: T.P.quiere = T.b
	if H == null and T.k in ["", "npc", "cama"] and not p.press_g and not p.near_ui:
		var e = fis.cerca(p)
		if e != null: T = {"k": "cosa", "e": e, "t": 0.0, "p": p.pos}; p.tgt = T
	if (p.press or p.press_g) and H == null and not p.nav and not p.drag: acc.sostiene(p, T, dt)
	if H != null:
		if H.has("arma") and p.press: acc.arm.gatillo(p, false)
		elif H.has("box") and T.k == "slot" and (p.press or p.es_mano): # la caja apoyada en el estante: gatillo, o esperar un momento con las manos
			p.rep -= dt
			if p.rep <= 0: p.rep = .13 if p.press else .35; reponer(p, T)
		else: acc.herramienta(p, T, dt)
	if p.scan:
		var s: Dictionary = p.scan
		if not _vale(s): p.scan = null
		elif p.pos.distance_to(lector(s.r)) < .2: p.soltar_scan(); sim.scan(s.r, s.i, true); p.vibra(.6, 30)
	_cursor(p, T)
func _cursor(p, T: Dictionary) -> void: # sin rayos: un brillo en lo que se toca y su nombre
	p.marca.visible = T.has("box") and T.k in ["slot", "box", "rack", "order", "furn", "sign", "cofre", "repisa", "cantero", "olla", "tablero"]
	if p.marca.visible: var b: AABB = T.box.grow(.006); p.marca.position = b.get_center(); p.marca.scale = b.size; var mal: bool = T.k == "slot" and p.hold and sim.fits(T.f, T.i, p.hold.box.p if p.hold.has("box") else p.hold.p) != ""; Puntero.pinta(p.marca, Color("#ff6a5a" if mal else "#ffe08a", .16))
	var x := "" if T.k in ["", "ui"] else describe(p, T); p.lab.visible = x != ""
	if x: p.lab.text = x; p.lab.position = p.pos + Vector3(0, .13, 0) - mira * .03; p.lab.pixel_size = .00052
func _en_manos(D: Dictionary) -> void:
	for o in red.otros.values():
		if o.visto and o.lugar == (acc.sitio.k if acc.sitio else ""): _en_mano_de(D, o)
	fis.dibuja_todo(D)
	for p in P:
		if p.on and p.hold and p.hold.has("obj"): acc.en_mano(p)
		if p.on and p.scan: var y := atan2(p.d.x, p.d.z); var q: Dictionary = Datos.BY[p.scan.q.p]; var k := minf(1, .15 / maxf(q.w, q.d)); D[q.shape].push(Mundo.pos(p.pos.x, p.pos.y - q.h * k / 2, p.pos.z, y + PI, q.w * k, q.h * k, q.d * k), 1, 1, 1, q.i)
func _en_mano_de(D: Dictionary, o: Dictionary) -> void: # lo que tienen los compañeros en la mano: [qué, giro, lugar]
	for q in o.tiene:
		if q is Array and q.size() == 3 and q[0] is Dictionary and q[1] is Quaternion and q[2] is Vector3: fis.dibuja(q[0], Transform3D(Basis(q[1].normalized()), q[2]), D)
func _cuerpos(dt: float) -> void: # el mío, los de mis compañeros y el del espejo
	cuerpos.abre(dt); var gi := atan2(-acc.mn.cuerpo.x, -acc.mn.cuerpo.z); var J := P.map(func(p): return p.J if p.on else null); var vi := 1.0 if robot.nivel() > .15 else (.35 + .5 * absf(sin(t * 5)))
	var piso: float = fis.pies
	cuerpos.robot({"cab": cam.global_transform, "giro": gi, "look": robot.look, "vivo": vi, "manos": J, "propio": true, "moch": moch.estado == "", "piso": piso})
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
	for e in robot.tick(dt, cabeza.z > .3 and ciu.adentro == null and sim.S.t < 1140, not lejos and sim.pa.apagon <= 0):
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
	if sim.S.tut < Datos.TUT.size() and not tabP.on and not acc.sitio and not lejos:
		tipT -= dt
		if tipT <= 0: tipT = 34; toast("%d. %s\n%s" % [sim.S.tut + 1, Datos.TUT[sim.S.tut][0], Datos.TUT[sim.S.tut][1]])
