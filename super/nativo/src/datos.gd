extends RefCounted
## Catálogo y números del juego: los mismos que la versión web (datos.json lo genera herramientas/exportar.py).
const Extra := preload("res://src/extra.gd")
static var LIC: Array
static var PROD: Array
static var BY := {}
static var FURN: Dictionary
static var EXP: Array
static var DEPO: Array
static var ROLES: Dictionary
static var NAMES: Array
static var UPG: Dictionary
static var WALLS: Array
static var FLOORS: Array
static var LOANS: Array
static var EVENTS: Array
static var GOALS: Array
static var TUT: Array
static var STORE: Dictionary
static var C := {}
static var X: Dictionary # lo demás: carteles, fuegos, patas
static var _lay := {}
const LAST := 50

static func ent(v: Variant) -> Variant: # JSON trae todo con decimales
	if v is float and v == floorf(v) and absf(v) < 1e15: return int(v)
	if v is Array:
		for i in v.size(): v[i] = ent(v[i])
	elif v is Dictionary:
		for k in v: v[k] = ent(v[k])
	return v

static func cargar() -> void:
	X = ent(JSON.parse_string(FileAccess.get_file_as_string("res://datos/datos.json")))
	X.TUT = [["Agarrá una caja de la vereda", "Acercá la mano y apretá el botón de agarre, o cerrá el puño."], ["Reponé una góndola", "Apoyá la caja en un estante y apretá el gatillo. Con las manos, esperá."], ["Revisá los precios", "Menú, Negocio, Precios. Caro vende menos."], ["Abrí el súper", "Tocá el cartel CERRADO junto a la puerta."], ["Cobrale a un cliente", "Atrás de la caja, pasá cada producto por el lector."], ["Comprá mercadería", "Menú, Negocio, Comprar. Llega en camión a la vereda."], X.TUT[6]]; LIC = X.LIC; PROD = X.PROD; FURN = X.FURN; EXP = X.EXP; DEPO = X.DEPO; ROLES = X.ROLES; NAMES = X.NAMES; UPG = X.UPG; WALLS = X.WALLS; FLOORS = X.FLOORS; LOANS = X.LOANS; EVENTS = X.EVENTS; GOALS = X.GOALS; TUT = X.TUT; STORE = X.STORE
	for k in Extra.FURN: FURN[k] = Extra.FURN[k].duplicate(true)
	GOALS.append_array(Extra.GOALS)
	for p in PROD: BY[p.id] = p
	for k in X.C: C[k] = Color(X.C[k])

static func need(l: int) -> int: return roundi(46 * pow(l, 1.6) + 50)
static func size(n: int) -> Vector2i: return Vector2i(8 + (n + 1) / 2, 8 + n / 2)
static func lic(id: String) -> Dictionary:
	for l in LIC:
		if l.id == id: return l
	return {}

static func miles(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3: o = "." + s.right(3) + o; s = s.left(-3)
	return s + o
static func peso(c: int) -> String: return ("−" if c < 0 else "") + "$ " + miles(absi(c) / 100) + "," + "%02d" % (absi(c) % 100)
static func pesoK(c: int) -> String: return ("−" if c < 0 else "") + "$ " + miles(roundi(absi(c) / 100.0))

## cuántas unidades entran en un espacio, y cómo se acomodan: [nx, ny, nz, cap]
static func layout(p: Dictionary, s: Dictionary) -> Array:
	var k: String = "%s|%s|%s|%s" % [p.id, s.w, s.d, s.h]
	if _lay.has(k): return _lay[k]
	var nx := maxi(1, floori(s.w / (p.w + .012) + 1e-9)); var nz := maxi(1, floori(s.d / (p.d + .008) + 1e-9)); var ny := maxi(1, mini(3, floori((s.h - .03) / p.h + 1e-9))) if p.h < .17 else 1
	var r := [nx, ny, nz, mini(48, nx * ny * nz)]; _lay[k] = r; return r
static func fuente(nombre: String) -> FontFile: var f := FontFile.new(); f.data = FileAccess.get_file_as_bytes("res://datos/%s.dat" % nombre); f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY; return f
