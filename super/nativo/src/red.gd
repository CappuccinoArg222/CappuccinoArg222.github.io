extends RefCounted
## Jugar de a varios en el mismo wifi. Uno hace de anfitrión: su visor corre las reglas. Los demás tienen una copia: actúan sobre ella al instante y mandan
## solo lo que cambió (los números como diferencia, así dos pueden cobrar a la vez); el anfitrión junta todo y reparte. Sin servidores ni internet.
const Robot := preload("res://src/robot.gd"); const Sim := preload("res://src/sim.gd"); const Datos := preload("res://src/datos.gd")
const PUERTO := 24817; const BUSCA := 24816; const VERSION := 2; const MAXI := 4 # VERSION cambia cuando cambian los mensajes o las reglas
const VALE := ["_phase", "_items", "_pay", "_c", "_q", "_man", "_aim", "_ag", "_inm", "_b", "_de", "_ult"] # claves de la sesión que los demás necesitan ver
const MIO := ["vida", "arma"]; const LISTAS := ["furn", "boxes", "staff", "dirt", "cust", "foes", "ami", "fue", "sf", "cos"]
const FIJO := ["apagon", "pico", "st", "t", "x", "y", "z", "ang", "pul", "du"] # números que se pisan en vez de sumarse
const CALLA := ["layout", "items", "boxes", "tags", "dolor", "cae", "venda", "charla", "pista", "etiqueta", "llena", "botin", "despierta", "sombra", "pay", "thunder", "belt", "sin_nafta", "goalito", "manzana", "manzana_fuera"] # novedades que son de cada uno
const TURNOS := ["cust", "foes", "cos", "S", "furn", "sf", "staff", "cos", "cust", "foes", "pa", "boxes", "sf", "cos", "ami", "cust", "foes", "X", "furn", "cos", "fue", "cust", "foes", "dirt", "cos", "sf"]
const RAPIDO := {"cust": ["x", "z", "ang"], "staff": ["x", "z", "ang"], "foes": ["x", "z", "ang", "golpe", "hurt", "caida", "hunde"], "sf": ["x", "y", "z", "ang", "golpe", "hurt", "caida", "hunde"], "cos": ["x", "y", "z", "q"]}
var g; var modo := ""; var yo := 0; var par: ENetMultiplayerPeer; var udp: PacketPeerUDP; var otros := {}; var S0 := {}; var turno := 0; var nfurn := 0; var hallados := {}; var error := ""; var _t := 0.0; var _tp := 0.0; var _barrido := []; var _tb := 0.0; var _saluda := 0.0; var _hh := {}; var enviados := 0
func _init(main) -> void: g = main
func activa() -> bool: return modo in ["anfitrion", "invitado"]
func invitado() -> bool: return modo == "invitado"
func hay() -> bool: return activa() and otros.size() > 0

# ---------- encontrar partidas ----------
static func ips() -> Array: # direcciones de casa
	return Array(IP.get_local_addresses()).filter(func(a): return "." in a and (a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.split(".")[1]) in range(16, 32))))
func crear() -> bool:
	cortar(); par = ENetMultiplayerPeer.new()
	if par.create_server(PUERTO, MAXI - 1, 3) != OK: error = "No pude abrir la partida: ¿hay otra abierta en este equipo?"; par = null; return false
	par.host.compress(ENetConnection.COMPRESS_RANGE_CODER); par.peer_disconnected.connect(_se_fue, CONNECT_DEFERRED); modo = "anfitrion"; yo = 0; error = ""; udp = PacketPeerUDP.new(); udp.bind(BUSCA); S0 = {}; _todo(); return true
func buscar() -> void:
	cortar(); modo = "buscando"; hallados = {}; udp = PacketPeerUDP.new(); udp.set_broadcast_enabled(true); udp.bind(0); _tb = 0.0; error = ""
func unirse(ip: String) -> void:
	cortar(); par = ENetMultiplayerPeer.new(); modo = "entrando"; error = ""; _saluda = 12.0
	if not ip.is_valid_ip_address() or par.create_client(ip, PUERTO, 3) != OK: error = "No pude conectarme"; modo = ""; par = null; return
	par.host.compress(ENetConnection.COMPRESS_RANGE_CODER); par.peer_connected.connect(func(_i): _manda(1, ["hola", VERSION, g.robot.nombre, g.robot.look])); var este := par; par.peer_disconnected.connect(func(_i): _perdida() if par == este else null, CONNECT_DEFERRED) # diferido: cerrar la conexión adentro de poll() cuelga el motor
func cortar() -> void: # cierra lo que haya, sin tocar la partida
	if par: par.close()
	if udp: udp.close()
	par = null; udp = null; otros = {}; modo = ""; g.sim.otros = []
func salir() -> void:
	var era := invitado()
	if par:
		for i in ([1] if era else otros.keys()): _manda(i, ["chau"])
		par.host.flush()
	cortar()
	if era: g.vuelve_a_lo_mio()
func _perdida() -> void:
	var era := invitado(); error = "Se cortó la conexión" if era else "No me dejó entrar"; cortar()
	if era: g.vuelve_a_lo_mio(); g.toast("Se cortó la conexión\nVolviste a tu partida")
func _se_fue(i: int) -> void:
	if not otros.has(i): return
	g.toast(otros[i].nombre + " se fue"); g.snd.suena("close"); var h: Variant = otros[i].get("cajas", []); otros.erase(i)
	for b in g.sim.S.boxes:
		if b.at == "h" and b.id in h: g.sim.floorBox(b) # la caja que tenía en la mano vuelve a la vereda
	for f in g.sim.foes + g.ciu.foes:
		if f.get("_ag") is String and f._ag == str(i): f.erase("_ag")
	_reparte(["fue", i])
func _aviso_red() -> void: # el anfitrión contesta a quien pregunta; el que busca pregunta a todo el wifi
	if udp == null: return
	while udp.get_available_packet_count() > 0:
		var b := udp.get_packet(); var ip := udp.get_packet_ip(); var pu := udp.get_packet_port()
		if b.size() > 200: continue
		var v: Variant = bytes_to_var(b) if b.size() > 8 and b[0] == TYPE_ARRAY else null
		if not v is Array or v.size() < 2 or not v[0] is String: continue
		if modo == "anfitrion" and v[0] == "apocalipsis?": udp.set_dest_address(ip, pu); udp.put_packet(var_to_bytes(["apocalipsis!", VERSION, g.robot.nombre, otros.size() + 1, g.sim.S.day]))
		elif modo == "buscando" and v[0] == "apocalipsis!" and v.size() >= 5 and v[1] is int and v[3] is int and v[4] is int: hallados[ip] = {"ver": v[1], "nombre": str(v[2]).left(16), "n": v[3], "dia": v[4]}; g.tableta.sucia = true
	if modo != "buscando": return
	if _tb <= 0:
		_tb = 3.0; _barrido = ["255.255.255.255", "127.0.0.1"]
		for a in ips(): # muchos visores no dejan pasar los avisos generales: se pregunta casa por casa
			for k in range(1, 255): _barrido.append(a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + ".%d" % k)
	for _i in mini(12, _barrido.size()): udp.set_dest_address(_barrido.pop_front(), BUSCA); udp.put_packet(var_to_bytes(["apocalipsis?", VERSION]))

# ---------- mensajes ----------
func _manda(a: int, m: Array, seguro := true, canal := 0) -> void:
	if par == null or par.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	var b := var_to_bytes(m); enviados += b.size(); par.set_target_peer(a); par.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if seguro else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE; par.transfer_channel = canal; par.put_packet(b)
func _reparte(m: Array, menos := 0, seguro := true, canal := 0) -> void:
	for i in otros:
		if i != menos and otros[i].listo: _manda(i, m, seguro, canal)
func pide(que: String, a: Variant = null) -> void: _manda(1, ["pide", que, a])
func difunde(k: String, d: Variant) -> void: # una novedad de acá, para los demás
	if not hay() or k in CALLA: return
	var m := ["ev", k, enc(d, 1, true)]
	if invitado(): _manda(1, m)
	else: _reparte(m)
func cuadro(dt: float) -> void:
	_t += dt; _tb -= dt; _aviso_red()
	if par == null: return
	par.poll()
	while par and par.get_available_packet_count() > 0:
		var de := par.get_packet_peer(); var b := par.get_packet()
		if b.size() < 8 or b[0] != TYPE_ARRAY: continue
		var m: Variant = bytes_to_var(b)
		if m is Array and m.size() and m[0] is String: _recibe(de, m)
	if modo == "entrando":
		_saluda -= dt
		if _saluda < 0: error = "No contestó nadie en esa dirección"; cortar(); g.tableta.sucia = true
	if not activa(): return
	_tp -= dt
	if _tp <= 0: _tp = .045; _pose()
	for i in otros: _suaviza(otros[i], dt)
	if modo == "anfitrion":
		if otros.is_empty(): g.sim.otros = []; return
		g.sim.otros = otros.keys().filter(func(i): return otros[i].listo and otros[i].visto and otros[i].lugar == "" and not otros[i].caido).map(func(i): return {"id": i, "p": Vector2(otros[i].cab.origin.x, otros[i].cab.origin.z), "ag": otros[i].ag})
	_cambios(TURNOS[turno]); turno = (turno + 1) % TURNOS.size()
func _recibe(de: int, m: Array) -> void:
	if modo == "anfitrion" and not otros.has(de) and m[0] != "hola": return
	match m[0]:
		"hola":
			if modo != "anfitrion" or m.size() < 4 or otros.has(de): return
			if not m[1] is int or m[1] != VERSION: _manda(de, ["no", "Las versiones no coinciden: actualicen los dos"]); return
			if otros.size() >= MAXI - 1: _manda(de, ["no", "La partida está llena"]); return
			_todo(); _alta(de, m[2], m[3]); _manda(de, ["bien", S0, de, g.robot.nombre, g.robot.look, otros.keys().filter(func(i): return i != de).map(func(i): return [i, otros[i].nombre, otros[i].look]), [g.cabeza.x, g.cabeza.z]]); otros[de].listo = true
			for i in otros:
				if i != de: _manda(i, ["alta", de, otros[de].nombre, otros[de].look])
			g.toast(otros[de].nombre + " entró a la partida"); g.snd.suena("chime")
		"no":
			if modo == "entrando": error = str(m[1]); cortar(); g.tableta.sucia = true
		"bien":
			if modo != "entrando" or m.size() < 7 or not m[1] is Dictionary: return
			modo = "invitado"; yo = m[2]; S0 = m[1]; _alta(0, m[3], m[4])
			for o in m[5]: _alta(o[0], o[1], o[2])
			var en: Dictionary = S0.get("sf", {}); g.entra_a_otra(_arma(S0), Vector2(m[6][0], m[6][1]))
			for e in en.values(): var q: Dictionary = dec(e.duplicate(true)); q._k = "sf"; g.ciu.foes.append(q)
			S0 = {}; _todo()
		"alta": _alta(m[1], m[2], m[3]); g.toast(otros[m[1]].nombre + " entró a la partida"); g.snd.suena("chime")
		"fue", "chau":
			if modo == "anfitrion": _se_fue(de)
			elif m[0] == "chau": cortar(); g.vuelve_a_lo_mio(); g.toast("El anfitrión cerró la partida\nVolviste a la tuya")
			elif otros.has(m[1]): g.toast(otros[m[1]].nombre + " se fue"); otros.erase(m[1])
		"look":
			var i: int = de if modo == "anfitrion" else int(m[1])
			if otros.has(i): otros[i].nombre = str(m[2]).left(16); otros[i].look = Robot.mira_look(m[3])
			if modo == "anfitrion": _reparte(["look", de, m[2], m[3]], de)
		"p":
			var i: int = de if modo == "anfitrion" else int(m[1])
			if otros.has(i) and m.size() >= 11: _lee_pose(otros[i], m)
			if modo == "anfitrion": m[1] = de; _reparte(m, de, false, 2)
		"d":
			if modo == "anfitrion": _aplica(m[1], m[2], true)
			else: _aplica(m[1], m[2], false)
		"ev":
			var d: Variant = dec(m[2]); g.de_afuera(str(m[1]), d)
			if modo == "anfitrion": _reparte(m, de)
		"pide":
			if modo == "anfitrion": g.pedido(str(m[1]), m[2] if m.size() > 2 else null, otros[de].nombre)
		"pila": # me ponen una pila, o me la devuelven si no entra
			if m[1] is int and m[1] != yo:
				if modo == "anfitrion" and otros.has(m[1]): _manda(m[1], ["pila", m[1], m[2], de, otros[de].nombre])
			elif Robot.es_pila(m[2]): g.recibe_pila(m[2], str(m[4]) if m.size() > 4 else (otros[de].nombre if otros.has(de) else "El anfitrión"))
		"cierre": g.tableta.sum = m[1]; g.tableta.sucia = true; g.pintar(); g.toast("Cerró el día\nMirá el resumen en la tableta")
func _alta(i: int, n: Variant, look: Variant) -> void:
	otros[i] = {"nombre": str(n).left(16), "look": Robot.mira_look(look), "listo": i == 0 or modo == "invitado", "visto": false, "alto": 1.6, "ruido": false, "lugar": "", "cab": Transform3D.IDENTITY, "manos": [null, null], "caido": false, "ag": false, "vivo": 1.0, "tiene": [null, null], "vida": 100.0, "moch": true, "cajas": []}
func mi_look() -> void: # cambié de aspecto
	if invitado(): _manda(1, ["look", yo, g.robot.nombre, g.robot.look])
	elif hay(): _reparte(["look", 0, g.robot.nombre, g.robot.look])
func da_pila(i: int, q: Dictionary) -> void:
	if invitado(): _manda(1, ["pila", i, q])
	else: _manda(i, ["pila", i, q, 0, g.robot.nombre])
# ---------- dónde está cada uno ----------
func _pose() -> void:
	if not hay(): return
	var J := []; var T := []; var K := []
	for p in g.P:
		var H = p.hold; J.append(junta(p.J) if p.on else null)
		if H and H.has("box"): K.append(H.box.id)
		if H and p.fis and not H.has("cua") and not H.has("obj"): var d: Dictionary = {"box": {"p": H.box.p, "n": H.box.n, "id": 0}, "_ab": true} if H.has("box") else enc(H); T.append([d, p.fis.T.basis.get_rotation_quaternion(), p.fis.T.origin])
		else: T.append(null)
	var X: Dictionary = g.sim.pa.X; var m := ["p", yo, g.acc.sitio.k if g.acc.sitio else "", g.cam.global_position, g.cam.global_basis.get_rotation_quaternion(), J, T, g.cam.global_position.y - g.fis.pies, [g.caido(), g.agachado(), g.moch.estado == "", g.ruido > 0], g.robot.nivel() if g.robot.resto >= 60 else g.robot.resto / 60 * .1, X.vida, K, atan2(-g.acc.mn.cuerpo.x, -g.acc.mn.cuerpo.z)]
	if invitado(): _manda(1, m, false, 2)
	else: _reparte(m, 0, false, 2)
static func junta(J: PackedVector3Array) -> Array: # 26 puntos en 78 bytes, relativos a la muñeca
	var b := PackedByteArray(); b.resize(78); var o := J[1]
	for i in 26:
		var v := (J[i] - o) / .0016
		for k in 3: b[i * 3 + k] = clampi(roundi(v[k]) + 128, 0, 255)
	return [o, b]
static func separa(v: Variant) -> Variant:
	if not v is Array or v.size() != 2 or not v[0] is Vector3 or not v[1] is PackedByteArray or v[1].size() != 78: return null
	var J := PackedVector3Array(); J.resize(26)
	for i in 26: J[i] = v[0] + Vector3(v[1][i * 3] - 128, v[1][i * 3 + 1] - 128, v[1][i * 3 + 2] - 128) * .0016
	return J
func _lee_pose(o: Dictionary, m: Array) -> void:
	if not (m[3] is Vector3 and m[4] is Quaternion and m[5] is Array and m[5].size() == 2 and m[6] is Array and m[6].size() == 2 and m[7] is float and m[8] is Array and m[8].size() == 4 and m[3].is_finite() and m[4].is_normalized()): return
	var nuevo: bool = not o.visto or o.lugar != m[2] or o.cab.origin.distance_to(m[3]) > 3; o.lugar = str(m[2]); o.dcab = Transform3D(Basis(m[4]), m[3]); o.dman = [separa(m[5][0]), separa(m[5][1])]; o.tiene = m[6].map(_mano_ok); o.alto = clampf(m[7], .3, 2.5); o.ruido = m[8][3] == true; o.caido = m[8][0] == true; o.ag = m[8][1] == true; o.moch = m[8][2] == true; o.vivo = clampf(float(m[9]), 0, 1); o.vida = float(m[10]); o.cajas = m[11] if m.size() > 11 and m[11] is Array else []; o.dgiro = float(m[12]) if m.size() > 12 else 0.0
	if nuevo: o.cab = o.dcab; o.manos = o.dman.duplicate(); o.giro = o.dgiro; o.visto = true
	if m[8][3] == true and modo == "anfitrion" and o.lugar == "": g.sim.pa.vi.oye(.1)
func _mano_ok(q: Variant) -> Variant: # lo que otro dice que tiene en la mano: solo cosas que existen
	if not q is Array or q.size() != 3 or not q[0] is Dictionary or not q[1] is Quaternion or not q[2] is Vector3 or not cosa_ok(q[0]): return null
	return q
func cosa_ok(d: Dictionary) -> bool:
	if d.has("p"): return Datos.BY.has(d.p) and d.get("n", 1) is int
	if d.has("box"): return d.box is Dictionary and Datos.BY.has(d.box.get("p")) and d.box.get("n") is int
	if d.has("arma"): return d.arma is String and d.get("balas", 0) is int and g.acc.E.ARMAS.has(d.arma)
	if d.has("mun") or d.has("cargador"): return g.robot.mun.has(d.get("mun", d.get("cargador"))) and d.get("n") is int
	if d.has("pila"): return Robot.es_pila(d.pila)
	if d.has("mod"): return Robot.MODS.has(d.mod)
	if d.has("ant"): return g.acc.E.OBJ.has(d.ant)
	if d.has("rod"): return d.rod is int
	return g.fis.FORMA.keys().any(func(k): return d.has(k))
func agarrada(_e: Dictionary) -> bool: return false # al agarrarla deja de estar suelta: no hace falta marcarla
func _suaviza(o: Dictionary, dt: float) -> void:
	if not o.visto: return
	var k := 1 - exp(-dt * 20); o.cab = Transform3D(o.cab.basis.slerp(o.dcab.basis, k), o.cab.origin.lerp(o.dcab.origin, k)); o.giro = lerp_angle(o.giro, o.dgiro, k)
	for i in 2:
		if o.manos[i] == null or o.dman[i] == null: o.manos[i] = o.dman[i]
		else:
			var a: PackedVector3Array = o.manos[i]; var b: PackedVector3Array = o.dman[i]
			for j in 26: a[j] = a[j].lerp(b[j], k)
			o.manos[i] = a
func quien(p: Vector3, r := .5) -> int: # qué compañero está pegado a este punto, o -1
	for i in otros:
		var o: Dictionary = otros[i]
		if o.visto and o.lugar == (g.acc.sitio.k if g.acc.sitio else "") and (o.cab.origin - Vector3(0, .8 if o.caido else .3, 0)).distance_to(p) < r: return i
	return -1
func en_caja(r: Dictionary) -> bool: # el anfitrión manda clientes a la caja donde hay alguien
	var v := Sim.rot(r, .35, -.8); return modo == "anfitrion" and otros.values().any(func(o): return o.visto and o.lugar == "" and Vector2(o.cab.origin.x, o.cab.origin.z).distance_to(v) < 1.55)

# ---------- el estado compartido, por partes ----------
func vivo(k: String) -> Variant: # el objeto de verdad de cada parte
	var s = g.sim; var pa = s.pa
	match k:
		"furn", "boxes", "staff", "dirt": return s.S[k]
		"cust": return s.cust
		"foes": return s.foes
		"ami": return pa.amigos
		"fue": return pa.fuegos
		"sf": return g.ciu.foes if g.ciu else []
		"cos": return s.S.cos
		"S": return s.S
		"X": return pa.X
		"pa": return {"apagon": pa.apagon, "pico": pa.pico, "golpes": pa.golpes, "cerrado": pa.cerrado, "_g": pa._g, "mascota": pa.mascota, "raid": s.raid, "bes": pa.vi.bes, "agu": pa.vi.agu}
	return null
func _vuelca(k: String, d: Dictionary) -> void: # "pa" son variables sueltas: hay que escribirlas de vuelta
	var pa = g.sim.pa
	if k == "pa":
		pa.apagon = float(d.apagon); pa.pico = float(d.pico); pa.golpes = d.golpes; pa.cerrado = d.cerrado == true; pa._g = float(d._g); pa.mascota = d.mascota; g.sim.raid = d.raid; pa.vi.bes = d.bes; pa.vi.agu = d.agu
func _tapa(k: String, c: String) -> bool: return (k == "S" and c in ["id", "px", "furn", "boxes", "staff", "dirt", "cos"]) or (k == "X" and c in MIO)
func enc(v: Variant, prof := 0, ev := false, k := "") -> Variant: # copia plana: las referencias a personas, muebles y cajas van como {"$", "i"}
	if v is Dictionary:
		if prof > 0 and v.has("_k"): var r := {"$": v._k, "i": v.id}; return r.merged({"v": enc(v, 0, true)}) if ev else r
		var o := {}
		for c in v:
			var n := str(c)
			if n.begins_with("_") and not VALE.has(n) and not (k == "pa" and n == "_g") or _tapa(k, n): continue
			o[n] = enc(v[c], prof + 1)
		return o
	if v is Array:
		var o := []; o.resize(v.size())
		for i in v.size(): o[i] = enc(v[i], prof + 1)
		return o
	return null if v is Object or v is Callable else v
func dec(v: Variant) -> Variant:
	if v is Dictionary:
		if v.has("$"):
			var e = busca(str(v["$"]), v.get("i"))
			if e == null: return dec(v.v) if v.has("v") else null
			for c in ["_de", "_ult"]: # por dónde le pegaron, para la sangre: llega con la novedad, antes que el estado
				if v.has("v") and v.v.has(c): e[c] = v.v[c]
			return e
		var o := {}
		for c in v: o[c] = dec(v[c])
		return o
	return v.map(dec) if v is Array else v
func busca(k: String, id: Variant) -> Variant:
	if k in LISTAS:
		for e in vivo(k):
			if e.id == id: return e
	return null
static func igual(a: Variant, b: Variant) -> bool: return (typeof(a) == typeof(b) or (typeof(a) in [2, 3] and typeof(b) in [2, 3])) and a == b
static func con_id(a: Array) -> bool: return a.all(func(e): return e is Dictionary and e.has("id") and not e.has("$"))
func dif(a: Variant, b: Variant, ruta: Array, o: Array, rel: bool) -> void: # [ruta, 0 suma | 1 pone | 2 borra | 3 agrega a la lista | 4 saca de la lista, valor]
	if igual(a, b): return
	if a is Dictionary and b is Dictionary and not a.has("$") and not b.has("$"):
		for c in b:
			if a.has(c): dif(a[c], b[c], ruta + [c], o, rel)
			else: o.append([ruta + [c], 1, b[c]])
		for c in a:
			if not b.has(c): o.append([ruta + [c], 2, null])
	elif a is Array and b is Array and a.size() + b.size() and con_id(a) and con_id(b):
		var A := {}; var B := {}
		for e in a: A[e.id] = e
		for e in b:
			B[e.id] = 1
			if A.has(e.id): dif(A[e.id], e, ruta + ["#%d" % e.id], o, rel)
			else: o.append([ruta, 3, e])
		for e in a:
			if not B.has(e.id): o.append([ruta, 4, e.id])
	elif a is Array and b is Array and a.size() == b.size() and a.all(func(e): return e is Dictionary and not e.has("$")) and b.all(func(e): return e is Dictionary and not e.has("$")):
		for i in a.size(): dif(a[i], b[i], ruta + [i], o, rel)
	elif rel and typeof(a) in [2, 3] and typeof(b) in [2, 3] and ruta.size() and not ruta[-1] in FIJO: o.append([ruta, 0, b - a])
	else: o.append([ruta, 1, b])
func _cambios(k: String, mandar := true) -> void: # lo que cambió acá desde la última vez que se contó
	var ops := []; var L: Variant = vivo(k); var rel := invitado()
	if k in LISTAS:
		if not S0.has(k): S0[k] = {}
		var A: Dictionary = S0[k]; var ids := {}; var n: int = L.size(); var de := 0; var hasta := n
		if k == "furn" and mandar: de = nfurn if nfurn < n else 0; hasta = mini(n, de + 8); nfurn = hasta if hasta < n else 0 # los muebles son muchos: de a tandas
		for i in n:
			var e: Dictionary = L[i]; ids[e.id] = 1; e._k = k
			if i < de or i >= hasta: continue
			if k == "furn" and A.has(e.id) and not Datos.FURN[e.k].has("reg"):
				var h := hash([e.x, e.z, e.r, e.get("slots"), e.get("can"), e.get("oll"), e.get("pl")])
				if _hh.get(e.id) == h: continue
				_hh[e.id] = h
			elif k in RAPIDO and A.has(e.id): # la gente se mueve todo el tiempo: si no cambió nada más, se cuenta solo el movimiento
				var h := hash([e.get("st"), e.get("say"), e.get("list"), e.get("cart"), e.get("mood"), e.get("bag"), e.get("warn"), e.get("fear"), e.get("aim"), e.get("work"), e.get("hp"), e.get("cut"), e.get("her"), e.get("lvl"), e.get("am"), e.get("alarm"), e.get("sienta"), e.get("saluda"), e.get("suc"), e.get("_b") != null, e.get("_ag"), e.get("_choca", 0.0) > 0, e.get("reg") != null, e.get("loot"), e.get("mov"), e.get("l"), e.get("d"), e.get("du")])
				if _hh.get(e.id) == h:
					var a: Dictionary = A[e.id]
					for c in RAPIDO[k]:
						if c == "q":
							if e.q is Quaternion and a.get("q") is Quaternion and e.q.angle_to(a.q) > .02: ops.append([["#%d" % e.id, c], 1, e[c]]); a[c] = e[c]
						elif absf(e.get(c, 0.0) - a.get(c, 0.0)) > .004: ops.append([["#%d" % e.id, c], 1, e[c]]); a[c] = e[c]
					continue
				_hh[e.id] = h
			var v: Dictionary = enc(e)
			if not A.has(e.id): ops.append([[], 3, v]); A[e.id] = v
			elif not igual(A[e.id], v): dif(A[e.id], v, ["#%d" % e.id], ops, rel); A[e.id] = v
		for id in A.keys():
			if not ids.has(id): ops.append([[], 4, id]); A.erase(id)
	elif k in ["S", "X"]:
		if not S0.has(k): S0[k] = {}
		var a: Dictionary = S0[k]
		for c in L:
			var n := str(c)
			if n.begins_with("_") or _tapa(k, n) or (a.has(n) and igual(a[n], L[c])): continue
			var v: Variant = enc(L[c], 1)
			if a.has(n): dif(a[n], v, [n], ops, rel)
			else: ops.append([[n], 1, v])
			a[n] = v
	else:
		var v: Dictionary = enc(L, 0, false, k); var a: Dictionary = S0.get(k, {})
		if not igual(a, v):
			dif(a, v, [], ops, rel)
			S0[k] = v
	if ops.is_empty() or not mandar: return
	if invitado(): _manda(1, ["d", k, ops], true, 1)
	else: _reparte(["d", k, ops], 0, true, 1)
func _todo() -> void: # deja la sombra igual a lo que hay, y a los que ya están les llega lo que falte
	for k in LISTAS + ["S", "X", "pa"]:
		if hay() and modo == "anfitrion" and k != "furn": _cambios(k)
		elif hay() and modo == "anfitrion":
			for _i in vivo("furn").size() / 8 + 1: _cambios(k)
		else: _cambios(k, false)
func _aplica(k: Variant, ops: Variant, de_invitado: bool) -> void:
	if not k is String or not (k in LISTAS or k in ["S", "X", "pa"]) or not ops is Array: return
	var L: Variant = vivo(k); var plano := false; var toca := {}
	if not de_invitado and not S0.has(k): S0[k] = {}
	for q in ops:
		if not q is Array or q.size() != 3 or not q[0] is Array: continue
		var r: Array = q[0]; toca[str(r[-1]) if r.size() else "+"] = 1
		if k in LISTAS and r.is_empty():
			if q[1] == 3 and q[2] is Dictionary and q[2].has("id") and busca(k, q[2].id) == null and (k != "cos" or (q[2].get("d") is Dictionary and (q[2].d.get("box") is Dictionary or cosa_ok(q[2].d)))): var e: Dictionary = dec(q[2]); e._k = k; _completa(k, e); L.append(e); plano = plano or k == "furn"
			elif q[1] == 4: var e = busca(k, q[2]); if e != null: _adios(k, e); Sim.sacar(L, e); plano = plano or k == "furn"
			if not de_invitado:
				if q[1] == 3 and q[2] is Dictionary and q[2].has("id"): S0[k][q[2].id] = q[2]
				elif q[1] == 4: S0[k].erase(q[2])
			continue
		if k == "X" and r.size() and r[0] in MIO: continue
		if de_invitado: _pone(L, r, q[1], dec(q[2]), k)
		else: _pone_local(k, L, r, q)
		if k == "furn" and r[-1] in ["x", "z", "r"]: plano = true
	if k == "pa": _vuelca(k, L)
	if de_invitado and k in ["furn", "cust"]: _ordena_filas()
	if k == "furn": g.sucio = maxi(g.sucio, 1); g.cajero.sucia = true
	if k == "boxes": g.sucio = maxi(g.sucio, 1); g.fis.sucia = true
	if plano or (k == "S" and (toca.has("exp") or toca.has("dep"))): g.sim.layoutChanged(); g.clave = "" if k == "S" else g.clave; g.sucio = 2
	if k == "S" and ops.any(func(q): return q[0].size() and q[0][0] == "price"): g.precios = true
	if (k == "X" and ops.any(func(q): return q[0].size() and q[0][0] == "marca")) or (k == "S" and toca.has("day")): g.sim.pa.vi.etiqueta()
	if k == "X" and ops.any(func(q): return q[0].size() and q[0][0] in ["pint", "cuad"]): g.deco.cargar()
	g.tableta.sucia = true
func _adios(k: String, e: Dictionary) -> void: # una cosa suelta que otro levantó: se va su cuerpo
	if k == "cos" and e.get("_b"): e._b.queue_free(); e._b = null
func _completa(k: String, e: Dictionary) -> void: # lo que las reglas dan por hecho en cada cosa nueva
	if k == "furn": e._stand = {}; e._ch = {}
static func _baja(L: Variant, c: Variant) -> Variant: # un paso adentro de la ruta
	if c is String and c.begins_with("#") and L is Array:
		var id := int(c.substr(1))
		for e in L:
			if e is Dictionary and e.get("id") == id: return e
		return null
	if L is Dictionary: return L.get(c)
	return L[c] if L is Array and c is int and c >= 0 and c < L.size() else null
static func _pone(L: Variant, r: Array, op: Variant, v: Variant, _k := "") -> void:
	var x: Variant = L
	if op in [3, 4]:
		for c in r: x = _baja(x, c)
		if not x is Array: return
		if op == 3 and v is Dictionary and not x.any(func(e): return e.id == v.id): x.append(v)
		elif op == 4:
			for e in x:
				if e.id == v: Sim.sacar(x, e); return
		return
	for i in r.size() - 1: x = _baja(x, r[i])
	if r.is_empty() or x == null: return
	var c: Variant = r[-1]
	if x is Array and (not c is int or c < 0 or c >= x.size()): return
	if not (x is Array or x is Dictionary): return
	if op == 2: x.erase(c) if x is Dictionary else null
	elif op == 0 and typeof(_baja(x, c)) in [2, 3] and typeof(v) in [2, 3]: x[c] += v
	elif op in [0, 1]: x[c] = v
func _pone_local(k: String, L: Variant, r: Array, q: Array) -> void: # llega del anfitrión: si acá hay algo que todavía no se contó, no se pisa
	var A: Variant = S0[k]
	if k in LISTAS: A = A.get(int(str(r[0]).substr(1))); r = r.slice(1); L = busca(k, int(str(q[0][0]).substr(1)))
	if A == null or L == null: return
	if q[1] == 1 or q[1] == 0:
		var a: Variant = A; var l: Variant = L
		for c in r: a = _baja(a, c); l = _baja(l, c)
		if typeof(l) in [2, 3] and typeof(a) in [2, 3] and typeof(q[2]) in [2, 3]: _pone(L, r, 1, q[2] + (l - a))
		elif igual(enc(l, 1), a) or a == null: _pone(L, r, 1, dec(q[2]))
	else: _pone(L, r, q[1], dec(q[2]))
	_pone(A, r, q[1], q[2].duplicate(true) if q[2] is Dictionary or q[2] is Array else q[2])
	if k in LISTAS: _hh.erase(int(str(q[0][0]).substr(1)))
func _ordena_filas() -> void: # dos personas tocaron la misma cola a la vez: queda como dicen los clientes
	for r in g.sim.regs():
		if r.has("_q"): r._q = g.sim.cust.filter(func(c): return is_same(c.reg, r) and c.st in ["queue", "pay"]) if r._q.size() != g.sim.cust.filter(func(c): return is_same(c.reg, r) and c.st in ["queue", "pay"]).size() else r._q
		if r.get("_c") != null and r._c.st != "pay": r.erase("_c"); r.erase("_items"); r.erase("_pay"); r._phase = "idle"
func _arma(T: Dictionary): # la partida del anfitrión, reconstruida acá
	var S: Dictionary = T.S.duplicate(true); S.px = T.X.duplicate(true); S.id = 0
	for k in ["furn", "boxes", "staff", "dirt", "cos"]: S[k] = []
	for e in T.furn.values(): S.furn.append(e.duplicate(true))
	var s = Sim.new(S); s.remoto = true; s.idb = (randi() & 0xFFFFFF) << 20; var vieja = g.sim; g.sim = s # las referencias se buscan en la partida nueva
	for k in ["boxes", "staff", "dirt", "cust", "foes", "ami", "fue", "cos"]:
		for e in T[k].values(): vivo(k).append(e.duplicate(true))
	for k in LISTAS:
		for e in vivo(k):
			e._k = k; _completa(k, e)
			for c in e.keys():
				if e[c] is Dictionary or e[c] is Array: e[c] = dec(e[c])
	_vuelca("pa", dec(T.pa)); s.layoutChanged(); s.ev = []; g.sim = vieja; return s
