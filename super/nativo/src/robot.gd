extends RefCounted
## El robot de cada jugador: cómo se ve, la pila que lleva puesta, las de repuesto, el cargador y las mejoras. Es de cada visor, no de la partida: viaja con uno.
static var ARCHIVO := "user://robot.dat"
const PILAS := {"comun": ["Pila común", 480.0, "#d9a441", 900, 1], "reforzada": ["Pila reforzada", 1080.0, "#5fd08a", 2200, 4], "atomica": ["Pila atómica", 2700.0, "#6fb8ff", 6500, 10]} # nombre, segundos de vida, color, precio, nivel
const MODS := { # nombre, qué hace, chatarra, nivel
	"tanque": ["Ahorrador", "La pila dura un 40 % más", 20, 2], "blindaje": ["Blindaje", "Recibís un 30 % menos de daño", 30, 4], "propulsor": ["Propulsor", "Te movés un 25 % más rápido", 25, 3],
	"solar": ["Panel solar", "En la calle y de día, la pila se carga sola", 35, 6], "reparador": ["Reparador", "Te arregla de a poco, también en las peleas", 40, 7], "servos": ["Servos", "Brazos más fuertes y manos más rápidas para revisar", 30, 5]}
const CUERPOS := ["Olla", "Radio", "Televisor", "Escafandra", "Cafetera"]; const GORROS := ["Nada", "Antena", "Hélice", "Galera", "Lámpara", "Periscopio", "Corona", "Moño"]; const INSIGNIAS := ["Nada", "Estrella", "Corazón", "Tuerca", "Mate", "Trébol"]
const COLORES := ["#2f8f86", "#d98a2b", "#e8dcc0", "#5a7f3c", "#3f5f9a", "#8a4a8f", "#c95f7f", "#3a3a40", "#8fb8c9", "#a8402c", "#d9c23a", "#7a5a3a"]; const LUCES := ["#7dfff0", "#ffc24a", "#9dff6a", "#ff7ad0", "#8fb0ff", "#ff7a4a"]
const SIN := 60.0 # lo que se aguanta sin pila
var nombre := ""; var look := {"cuerpo": 0, "gorro": 1, "insignia": 1, "c1": 0, "c2": 2, "luz": 0}; var puesta = null; var carga = null; var pilas := [null, null, null, null, null, null]; var mods := [null, null, null]; var caja := []; var arm := [null, null, null]; var mun := {"pistola": 0, "fusil": 0, "recortada": 0, "rayos": 0}; var bolsa := [] # armas en las fundas, balas y lo que se juntó explorando
var resto := SIN; var apagado := false; var _aviso := 99; var _bajo := false; var _g := 0.0

func _init(guardado = null) -> void:
	nombre = "Robot-%02d" % (randi() % 90 + 10); look = {"cuerpo": randi() % 5, "gorro": randi() % 8, "insignia": randi() % 6, "c1": randi() % 12, "c2": randi() % 12, "luz": randi() % 6}
	if look.c1 == look.c2: look.c2 = (look.c1 + 2) % 12
	puesta = nueva("comun"); pilas[0] = nueva("comun"); pilas[1] = nueva("comun")
	if guardado is Dictionary: _lee(guardado)
static func nueva(t: String, c := 1.0) -> Dictionary: return {"t": t, "c": c}
static func es_pila(q: Variant) -> bool: return q is Dictionary and PILAS.has(q.get("t")) and (q.get("c") is float or q.get("c") is int)
static func mira_look(v: Variant) -> Dictionary: # lo que llega de afuera se recorta a lo que existe
	var o := {}; var d: Dictionary = v if v is Dictionary else {}
	for k in {"cuerpo": 5, "gorro": 8, "insignia": 6, "c1": 12, "c2": 12, "luz": 6}: var n: Variant = d.get(k, 0); o[k] = posmod(n, {"cuerpo": 5, "gorro": 8, "insignia": 6, "c1": 12, "c2": 12, "luz": 6}[k]) if n is int else 0
	return o
func _lee(v: Dictionary) -> void:
	look = mira_look(v.get("look")); nombre = str(v.get("nombre", nombre)).left(16); puesta = v.puesta if es_pila(v.get("puesta")) else null; carga = v.carga if es_pila(v.get("carga")) else null; resto = clampf(float(v.get("resto", SIN)), 1, SIN)
	for i in 6: pilas[i] = v.pilas[i] if v.get("pilas") is Array and i < v.pilas.size() and es_pila(v.pilas[i]) else null
	for i in 3: mods[i] = v.mods[i] if v.get("mods") is Array and i < v.mods.size() and MODS.has(v.mods[i]) else null
	if v.get("arm") is Array and v.arm.size() == 3:
		for i in 3: arm[i] = v.arm[i] if v.arm[i] is Dictionary and v.arm[i].get("arma") is String else null
	for k in mun: mun[k] = maxi(0, int(v.mun.get(k, 0))) if v.get("mun") is Dictionary else 0
	bolsa = v.bolsa.filter(func(d): return d is Dictionary) if v.get("bolsa") is Array else []
	caja = v.get("caja", []).filter(func(k): return MODS.has(k)) if v.get("caja") is Array else []
func datos() -> Dictionary: return {"v": 1, "nombre": nombre, "look": look, "puesta": puesta, "carga": carga, "pilas": pilas, "mods": mods, "caja": caja, "resto": resto, "arm": arm, "mun": mun, "bolsa": bolsa}
static func abrir():
	var v: Variant = FileAccess.open(ARCHIVO, FileAccess.READ).get_var() if FileAccess.file_exists(ARCHIVO) else null
	return new(v)
func guardar() -> void:
	var f := FileAccess.open(ARCHIVO + ".nueva", FileAccess.WRITE)
	if f: f.store_var(datos()); f.close(); DirAccess.rename_absolute(ARCHIVO + ".nueva", ARCHIVO)

func tiene(k: String) -> bool: return mods.has(k)
func nivel() -> float: return puesta.c if puesta else 0.0
func dura(q: Dictionary) -> float: return PILAS[q.t][1] * (1.4 if tiene("tanque") else 1.0)
func tick(dt: float, sol := false, enchufe := true) -> Array: # devuelve avisos: "baja", "sin", un número que se cuenta en voz alta, "apagado", "vuelve"
	var ev := []; _g += dt
	if apagado: return ev
	if carga and enchufe: carga.c = minf(1, carga.c + dt / (PILAS[carga.t][1] * .5))
	if puesta and puesta.c > 0:
		puesta.c = clampf(puesta.c + (dt / 240.0 if sol and tiene("solar") else -dt / dura(puesta)), 0, 1)
		if resto < SIN: resto = SIN; _aviso = 99; ev.append("vuelve")
		if puesta.c < .15 and not _bajo: _bajo = true; ev.append("baja")
		elif puesta.c > .2: _bajo = false
		if puesta.c > 0: return ev
	if resto >= SIN: ev.append("sin"); _aviso = 60
	resto = maxf(0, resto - dt)
	for n in [45, 30, 20, 10, 5, 4, 3, 2, 1]:
		if resto <= n and _aviso > n: _aviso = n; ev.append(n); break
	if resto <= 0: apagado = true; ev.append("apagado")
	return ev
func enchufa() -> void: # descansar en el refugio carga todo
	for q in pilas + [puesta, carga]:
		if q != null: q.c = 1.0
	guardar()
func prende() -> void: # alguien le puso una pila, o lo levantaron con la de emergencia
	apagado = false; resto = SIN; _aviso = 99
	if puesta == null: puesta = nueva("comun", .25)
	elif puesta.c < .25: puesta.c = .25
func guarda(q: Dictionary) -> bool: # la primera bahía libre; si no hay pila puesta, va directo ahí
	if puesta == null: puesta = q; return true
	for i in 6:
		if pilas[i] == null: pilas[i] = q; return true
	return false
func recibe(q: Dictionary) -> bool: # se la puso un compañero: va adentro si hace falta
	if puesta == null or puesta.c <= .02 or apagado:
		var v = puesta; puesta = q
		if v != null and v.c > .02: guarda(v)
		if apagado: prende()
		return true
	return guarda(q)
func suma_mod(k: String) -> bool:
	if mods.has(k) or caja.has(k): return false
	var i := mods.find(null)
	if i >= 0: mods[i] = k
	else: caja.append(k)
	return true
