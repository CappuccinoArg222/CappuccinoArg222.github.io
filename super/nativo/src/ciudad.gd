extends RefCounted
## La ciudad: manzanas de 66 × 50 m que se arman solas a partir de una semilla, sin fin y siempre iguales. Calles, casas, hospital, subte, shopping…
## con interiores de verdad: paredes con choque, escaleras, sótanos y cuartos secretos. Las cuentas van en otro hilo; acá al final se crean los nodos.
const Datos := preload("res://src/datos.gd"); const E := preload("res://src/extra.gd"); const Lote := preload("res://src/lote.gd"); const Robot := preload("res://src/robot.gd")
const C := .5; const PX := 66.0; const PZ := 50.0; const OX := -14.0; const OZ := -36.0; const NX := 132; const NZ := 100; const BX := 104; const BZ := 72; const ALTO := 3.4 # celda, paso de manzana, esquina de la primera, celdas, parte edificada, alto de un piso
const REF := Vector3(27.2, 0, -5.0); const FER := Vector3(7.0, 0, 30.0); const BUNK := Vector3(-5.0, 0, -1.3) # el refugio al lado del súper, la feria en la plaza de enfrente y la puerta del sótano
enum { REVOQUE, LADRILLO, HORMIGON, BALDOSA, AZULEJO, MADERA, ASFALTO, VEREDA, CHAPA, ALFOMBRA, PANEL, NIEVE, VENTANA, TIERRA, PERSIANA, PAPEL }
const SUP := {"mesa": [.77], "escritorio": [.74], "estante": [.15, .65, 1.15, 1.65], "mostrador": [.98], "mesita": [.5], "gondola": [.53, .98, 1.41], "mesada": [.9], "camilla": [.83], "camah": [.72], "biblioteca": [.99], "cama": [.6], "sofa": [.46], "banco": [.45], "boleteria": [], "cinta": [.86], "pallet": [.14], "quirofano": [.96], "cocina": [.91]}
const ABRE := ["archivador", "casillero", "heladera", "ropero", "vitrina", "expendedora", "cajon", "alacena", "tacho", "contenedor", "auto1", "auto2", "auto3", "cartones"] # se abren y largan lo que tienen
const CUARTO := { # contra la pared, en el medio, cuántas cosas cada metro de pared
	"sala": [["camah", "camah", "camah", "suero", "mesita", "biombo", "silla"], ["camilla", "biombo"], .5], "quir": [["vitrina", "vitrina", "suero", "lavabo", "casillero"], ["quirofano"], .4], "remedios": [["vitrina", "estante", "estante", "archivador"], ["mostrador"], .55], "oficina": [["archivador", "archivador", "biblioteca", "casillero", "silla", "sofa"], ["escritorio"], .42], "bano": [["inodoro", "inodoro", "lavabo", "tacho"], [], .5], "morgue": [["camilla", "casillero", "casillero", "lavabo"], ["camilla", "quirofano"], .5],
	"deposito": [["estante", "estante", "cajon", "cartones", "barril", "casillero", "pallet"], ["pallet", "cajon"], .55], "dormi": [["cama", "mesita", "ropero", "silla", "biblioteca"], [], .42], "estar": [["sofa", "tele", "biblioteca", "mesita", "silla"], ["mesa"], .42], "cocina": [["heladera", "cocina", "mesada", "alacena", "mesada", "silla"], ["mesa"], .5], "local": [["gondola", "estante", "maniqui", "mostrador", "cartones", "maniqui"], ["gondola", "maniqui"], .45], "comidas": [["mostrador", "heladera", "cocina", "mesada", "expendedora"], ["mesa", "silla", "mesa", "sillat"], .45],
	"hall": [["banco", "expendedora", "tacho", "sillat", "banco"], ["mostrador"], .2], "guardia": [["casillero", "casillero", "archivador", "cama", "cajon"], ["escritorio", "mesa"], .5], "maquinas": [["maquina", "tanque", "barril", "casillero"], ["cinta", "maquina"], .4], "secreto": [["estante", "casillero", "cajon", "cama"], ["mesa"], .5]}
const SPEC := { # plan, pisos, sótano, cuartos, [pared, color], [zócalo/piso, color], [afuera, color], cartel, enemigos, peligro
	"hospital": ["pasillo", 2, 1, ["sala", "sala", "quir", "remedios", "oficina", "bano", "deposito"], [AZULEJO, "#a9b8ac"], [BALDOSA, "#9fa89c"], [REVOQUE, "#b4b6a8"], "HOSPITAL", ["palido", "palido", "reptil"], 1.0],
	"shopping": ["atrio", 2, 0, ["local", "local", "local", "comidas", "deposito", "bano"], [REVOQUE, "#b5a990"], [BALDOSA, "#b7aa92"], [HORMIGON, "#a39a8c"], "SHOPPING DEL SOL", ["raider", "palido", "palido", "bug"], 1.0],
	"torre": ["pasillo", 3, 0, ["dormi", "estar", "cocina", "bano", "dormi", "estar"], [PAPEL, "#a8906c"], [MADERA, "#8a6a48"], [LADRILLO, "#a06a50"], "", ["palido", "bug", "reptil"], .7],
	"mercado": ["salon", 1, 0, ["comidas", "deposito", "deposito", "oficina"], [LADRILLO, "#a5826a"], [HORMIGON, "#8f8a80"], [LADRILLO, "#9a7058"], "MERCADO MUNICIPAL", ["palido", "raider", "bug"], .9],
	"cenit": ["salon", 1, 0, ["deposito", "oficina", "guardia", "deposito"], [REVOQUE, "#b8a8a0"], [BALDOSA, "#b5b0a4"], [CHAPA, "#a05848"], "MERCADO CENIT", ["raider", "raider", "bug"], 1.5],
	"fabrica": ["salon", 1, 0, ["guardia", "maquinas", "oficina", "deposito"], [HORMIGON, "#8f8c80"], [HORMIGON, "#78766c"], [LADRILLO, "#8a5a44"], "CONSERVAS LA FE", ["palido", "palido", "reptil", "raider"], 1.2],
	"cuartel": ["pasillo", 2, 1, ["guardia", "guardia", "deposito", "oficina", "dormi", "deposito"], [HORMIGON, "#8a8f78"], [HORMIGON, "#74766a"], [HORMIGON, "#7f8468"], "DEPÓSITO MILITAR 9", ["raider", "raider", "palido"], 1.3],
	"galpon": ["salon", 1, 0, ["guardia", "deposito", "oficina"], [CHAPA, "#7f8f98"], [HORMIGON, "#7f7d74"], [CHAPA, "#5f7f94"], "PUERTO SECO", ["raider", "raider", "bug"], 1.3],
	"casa": ["casa", 1, 0, [], [PAPEL, "#a99478"], [MADERA, "#8a6a48"], [REVOQUE, "#b0a088"], "", ["palido", "bug"], .5],
	"cabana": ["casa", 1, 0, [], [MADERA, "#8a6a4a"], [MADERA, "#7a5a3c"], [MADERA, "#7a5638"], "", ["palido", "reptil"], .6],
	"farmacia": ["chico", 1, 0, ["remedios", "deposito"], [AZULEJO, "#b0bfae"], [BALDOSA, "#a9aca0"], [REVOQUE, "#9fb0a0"], "FARMACIA", ["palido", "bug"], .5],
	"sucursal": ["chico", 1, 0, ["local", "deposito"], [REVOQUE, "#b8ac90"], [BALDOSA, "#b0a890"], [REVOQUE, "#b09a78"], "LOCAL EN ALQUILER", ["bug"], .2]}

class Buf: # una malla en construcción
	var P := PackedVector3Array(); var K := PackedFloat32Array(); var I := PackedInt32Array()
	func q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: float, bajo: float, alto_: float, m: float) -> void: # a, b abajo; c, d arriba; antihorario visto de frente
		var o := P.size(); P.append(a); P.append(b); P.append(c); P.append(d); K.append(bajo); K.append(n); K.append(m); K.append(bajo); K.append(n); K.append(m); K.append(alto_); K.append(n); K.append(m); K.append(alto_); K.append(n); K.append(m)
		I.append(o); I.append(o + 2); I.append(o + 1); I.append(o); I.append(o + 3); I.append(o + 2)
	func malla() -> ArrayMesh:
		var m := ArrayMesh.new()
		if P.is_empty(): return m
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_CUSTOM0] = K; a[Mesh.ARRAY_INDEX] = I; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
class Manzana:
	var i := 0; var j := 0; var o := Vector3.ZERO; var tipo := ""; var G := {}; var buf := {}; var solidos := []; var trastos := []; var rampas := []; var props := []; var luces := []; var nidos := []; var botin := []; var cofres := []; var edif := []; var carteles := []; var secretos := []; var esc := []; var nid := 0; var nodo: Node3D; var mallas := {}; var cuerpo: StaticBody3D; var ocup := {}; var rng := RandomNumberGenerator.new(); var pel := 1.0; var lista := false
	func id() -> String: nid += 1; return "%d.%d.%d" % [i, j, nid]
var s; var semilla := 0; var M := {}; var pend := {}; var medidas := {}; var foes := []; var salida_i := 0; var _mapa := {}; var _nk := {}; var _ck := {}
func _init(sim, medidas_: Dictionary) -> void:
	s = sim; medidas = medidas_; var X: Dictionary = s.pa.X
	if not X.has("ciu"): X.ciu = {"sem": s._rng.randi() % 1000000, "tom": {}, "abi": {}, "mue": {}, "vis": {}}
	semilla = int(X.ciu.sem); _lugares()
func _lugares() -> void: # los lugares de la historia no caen en cualquier lado: cerca los fáciles, lejos los bravos
	var g := RandomNumberGenerator.new(); g.seed = hash(["mapa", semilla]); _mapa = {Vector2i(0, 0): "casa", Vector2i(0, 1): "plaza", Vector2i(1, 0): "avenida", Vector2i(-1, 0): "casas", Vector2i(0, -1): "hospital"}
	var a := ["mercado", "subte", "shopping", "cuartel"]; var b := ["cenit", "fabrica", "puerto", "bosque", "torres", "hospital"]
	for v in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]: _mapa[v] = a.pop_at(g.randi() % a.size())
	var l := [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(2, 1), Vector2i(-2, 1), Vector2i(2, -1), Vector2i(-2, -1), Vector2i(1, 2), Vector2i(-1, -2)]
	while b.size(): _mapa[l.pop_at(g.randi() % l.size())] = b.pop_back()
func tipo(v: Vector2i) -> String:
	if _mapa.has(v): return _mapa[v]
	var g := RandomNumberGenerator.new(); g.seed = hash(["tipo", semilla, v.x, v.y]); return ["torres", "casas", "bosque", "mercado", "hospital", "shopping", "subte", "torres", "casas", "puerto", "fabrica", "plaza", "cuartel"][g.randi() % 13]
func donde(t: String) -> Variant: # la manzana más cercana de un tipo
	var m = null
	for x in range(-3, 4):
		for z in range(-3, 4):
			if tipo(Vector2i(x, z)) == t and (m == null or x * x + z * z < m.length_squared()): m = Vector2i(x, z)
	return m
static func bloque(x: float, z: float) -> Vector2i: return Vector2i(floori((x - OX) / PX), floori((z - OZ) / PZ))
static func origen(v: Vector2i) -> Vector3: return Vector3(OX + v.x * PX, 0, OZ + v.y * PZ)
static func nivel(y: float) -> int: return floori((y + .6) / ALTO)

# ---------- herramientas de construcción (en celdas de la manzana) ----------
static func lin(h: String) -> Color: return Color(h).srgb_to_linear()
func col(c: Color) -> float: # el mismo empaquetado que malla.py
	var f := func(v: float) -> int: return int(roundf(255 * pow(clampf(v / 2, 0, 1), 1 / 2.2)))
	return f.call(c.r) * 65536.0 + f.call(c.g) * 256.0 + f.call(c.b)
static func nor(n: Vector3) -> float: return (roundf(n.x * 127) + 127) * 65536.0 + (roundf(n.y * 127) + 127) * 256.0 + roundf(n.z * 127) + 127
func B(b: Manzana, k: String) -> Buf:
	if not b.buf.has(k): b.buf[k] = Buf.new()
	return b.buf[k]
func bloc(b: Manzana, k: String, a: Vector3, c: Vector3, co: Color, capa: int, den: bool, caras := 63, oc := .74) -> void: # caja; caras: bits de +x -x +y -y +z -z. a y c son esquinas en metros dentro de la manzana
	var u := B(b, k); var m := float(capa) + (32.0 if den else 0.0); var al := col(co); var ba := col(co * oc); a += b.o; c += b.o
	if caras & 1: u.q(Vector3(c.x, a.y, c.z), Vector3(c.x, a.y, a.z), Vector3(c.x, c.y, a.z), Vector3(c.x, c.y, c.z), nor(Vector3.RIGHT), ba, al, m)
	if caras & 2: u.q(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, c.z), Vector3(a.x, c.y, c.z), Vector3(a.x, c.y, a.z), nor(Vector3.LEFT), ba, al, m)
	if caras & 4: u.q(Vector3(a.x, c.y, c.z), Vector3(c.x, c.y, c.z), Vector3(c.x, c.y, a.z), Vector3(a.x, c.y, a.z), nor(Vector3.UP), al, al, m)
	if caras & 8: u.q(Vector3(a.x, a.y, a.z), Vector3(c.x, a.y, a.z), Vector3(c.x, a.y, c.z), Vector3(a.x, a.y, c.z), nor(Vector3.DOWN), ba, ba, m)
	if caras & 16: u.q(Vector3(a.x, a.y, c.z), Vector3(c.x, a.y, c.z), Vector3(c.x, c.y, c.z), Vector3(a.x, c.y, c.z), nor(Vector3.BACK), ba, al, m)
	if caras & 32: u.q(Vector3(c.x, a.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, c.y, a.z), Vector3(c.x, c.y, a.z), nor(Vector3.FORWARD), ba, al, m)
func choca(b: Manzana, a: Vector3, c: Vector3) -> void: b.solidos.append([a + b.o, c + b.o])
func tapa(b: Manzana, l: int, r: Rect2i, v := true) -> void:
	if b.G.has(l): b.G[l].fill_solid_region(r.intersection(b.G[l].region), v)
func grilla(b: Manzana, l: int, r: Rect2i, solido: bool) -> void:
	var g := AStarGrid2D.new(); g.region = r; g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update()
	if solido: g.fill_solid_region(r, true)
	b.G[l] = g
static func resta(l: Array, h: Rect2i) -> Array: # rectángulos menos un agujero
	var o := []
	for r in l:
		var x: Rect2i = r.intersection(h)
		if x.size.x <= 0 or x.size.y <= 0: o.append(r); continue
		if x.position.y > r.position.y: o.append(Rect2i(r.position, Vector2i(r.size.x, x.position.y - r.position.y)))
		if x.end.y < r.end.y: o.append(Rect2i(r.position.x, x.end.y, r.size.x, r.end.y - x.end.y))
		if x.position.x > r.position.x: o.append(Rect2i(r.position.x, x.position.y, x.position.x - r.position.x, x.size.y))
		if x.end.x < r.end.x: o.append(Rect2i(x.end.x, x.position.y, r.end.x - x.end.x, x.size.y))
	return o
func losa(b: Manzana, k: String, l: Array, y: float, co: Color, capa: int, den: bool, techo = null) -> void: # piso con choque; techo: [clave, color, capa] de lo que se ve desde abajo
	for r in l:
		var a := Vector3(r.position.x * C, y - .22, r.position.y * C); var c := Vector3(r.end.x * C, y, r.end.y * C); bloc(b, k, a, c, co, capa, den, 4); choca(b, a, c)
		if techo != null: bloc(b, techo[0], a, c, techo[1], techo[2], true, 8, 1.0)
func muro(b: Manzana, ej: int, f: int, a: int, z: int, l: int, al: float, hu: Array, k: String, de: Array, af = null) -> void: # pared a lo largo de x (ej 0) o z (1), en la fila f, de a hasta z. hu: huecos [desde, hasta]. af: [lado, color, capa] si da a la calle
	hu = hu.duplicate(); hu.sort_custom(func(p, q): return p[0] < q[0]); var y := l * ALTO; var w := (f + .5) * C; var segs := []; var p: float = a + (.3 if af != null else 0.0); var fin: float = z - (.3 if af != null else 0.0); var p0 := p
	for h in hu:
		if h[0] > p: segs.append([p, h[0], y, y + al])
		segs.append([h[0], h[1], y + 2.25, y + al]); p = h[1]
	if p < fin: segs.append([p, fin, y, y + al])
	for e in segs:
		var bajo: bool = e[2] < y + .1; var q0 := Vector3(e[0] * C, e[2], w - .1) if ej == 0 else Vector3(w - .1, e[2], e[0] * C); var q1 := Vector3(e[1] * C, e[3], w + .1) if ej == 0 else Vector3(w + .1, e[3], e[1] * C); var mas := 16 if ej == 0 else 1; var men := 32 if ej == 0 else 2; var pun := 3 if ej == 0 else 48; var ca := mas | men | pun | (0 if bajo else 8)
		if af != null:
			ca &= ~(mas if af[0] > 0 else men)
			if e[0] == p0: ca &= ~(2 if ej == 0 else 32)
			if e[1] == fin: ca &= ~(1 if ej == 0 else 16)
			bloc(b, "ext", q0, q1, af[1], af[2], false, (mas if af[0] > 0 else men) | (0 if bajo else 8))
		bloc(b, k, q0, q1, de[1], de[0], true, ca); choca(b, q0, q1)
		if bajo and e[1] > e[0]: tapa(b, l, Rect2i(floori(e[0]), f, ceili(e[1]) - floori(e[0]), 1) if ej == 0 else Rect2i(f, floori(e[0]), 1, ceili(e[1]) - floori(e[0])))
func escalera(b: Manzana, k: String, r: Rect2i, eje: int, sen: int, l: int, de: Color) -> void: # sube del piso l al l+1 a lo largo de eje, en el sentido sen
	var n := 14; var L := r.size.x if eje == 0 else r.size.y; var y := l * ALTO; var a := Vector3(r.position.x * C, y, r.position.y * C); var c := Vector3(r.end.x * C, y, r.end.y * C)
	for i in n:
		var t0 := i / float(n); var t1 := (i + 1) / float(n)
		if sen < 0: var t := t0; t0 = 1 - t1; t1 = 1 - t
		var q0 := Vector3(lerpf(a.x, c.x, t0) if eje == 0 else a.x, y, a.z if eje == 0 else lerpf(a.z, c.z, t0)); var q1 := Vector3(lerpf(a.x, c.x, t1) if eje == 0 else c.x, y + ALTO * (i + 1) / n, c.z if eje == 0 else lerpf(a.z, c.z, t1)); bloc(b, k, q0, q1, de * (1.0 if i % 2 else .86), HORMIGON, true, 55)
	var lg := L * C; var an := atan2(ALTO, lg); var h := sqrt(lg * lg + ALTO * ALTO); var m := (a + c) / 2 + Vector3(0, ALTO / 2, 0) + b.o; var bs := Basis(Vector3.BACK, an * sen) if eje == 0 else Basis(Vector3.RIGHT, -an * sen); b.rampas.append([Transform3D(bs, m - bs.y * .11), Vector3(h, .22, r.size.y * C) if eje == 0 else Vector3(r.size.x * C, .22, h)])
	tapa(b, l, r); tapa(b, l + 1, r); var me := Vector3((a.x + c.x) / 2, 0, (a.z + c.z) / 2) + b.o; var d := (Vector3.RIGHT if eje == 0 else Vector3.BACK) * sen * (lg / 2 + .3); b.esc.append({"l": l, "a": me - d + Vector3(0, y, 0), "b": me + d + Vector3(0, y + ALTO, 0)})
	for q in [[me - d, l], [me + d, l + 1]]: # al pie y arriba de la escalera no va nada
		for i in range(-3, 4):
			for j in range(-3, 4): b.ocup[Vector3i(floori((q[0].x - b.o.x) / C) + i, q[1], floori((q[0].z - b.o.z) / C) + j)] = 1
func pon(b: Manzana, n: String, x: float, y: float, z: float, r := 0.0, l := 0, c := Color.WHITE, e := 1.0) -> Dictionary: # una cosa; x, z en metros de la manzana
	var o := b.o + Vector3(x, y, z); var t := Transform3D(Basis(Vector3.UP, r).scaled(Vector3.ONE * e), o); var p := {"n": n, "p": o, "l": l, "f": Lote.fila(t, c.r, c.g, c.b), "t": t}; b.props.append(p); return p
func medida(n: String) -> AABB: return medidas.get("c_" + n, AABB(Vector3(-.3, 0, 0), Vector3(.6, 1, .5)))
func planta(b: Manzana, n: String, x: float, y: float, z: float, r: float, l: int, solido := true) -> Variant: # cosa con choque; null si no entra
	var q := medida(n); var t := Transform3D(Basis(Vector3.UP, r), Vector3(x, 0, z)); var bb := t * q; var c := Rect2i(floori((bb.position.x + .04) / C), floori((bb.position.z + .04) / C), 0, 0); c = c.expand(Vector2i(ceili((bb.end.x - .04) / C), ceili((bb.end.z - .04) / C))); c.size = c.size.max(Vector2i.ONE)
	for u in range(c.position.x, c.end.x):
		for v in range(c.position.y, c.end.y):
			if b.ocup.has(Vector3i(u, l, v)) or not b.G[l].is_in_bounds(u, v): return null
	for u in range(c.position.x, c.end.x):
		for v in range(c.position.y, c.end.y): b.ocup[Vector3i(u, l, v)] = 1
	if solido: # los estantes chocan tabla por tabla: así se puede meter la mano y dejar cosas
		tapa(b, l, c); var a := bb.position + b.o + Vector3(0, y, 0); var fi := bb.end + b.o + Vector3(0, y, 0); var s: Array = SUP.get(n, [])
		if n in ["arbol", "pino", "farol", "poste", "semaforo"]: var o := b.o + Vector3(x, y, t.origin.z); b.trastos.append([o - Vector3(.16, 0, .16), o + Vector3(.16, 3, .16)])
		elif s.is_empty(): b.trastos.append([a, fi])
		elif s.size() == 1: b.trastos.append([a, Vector3(fi.x, a.y - bb.position.y + s[0], fi.z)])
		else:
			for h in s: b.trastos.append([Vector3(a.x, a.y - bb.position.y + h - .05, a.z), Vector3(fi.x, a.y - bb.position.y + h, fi.z)])
	return pon(b, n, x, y, z, r, l)

# ---------- edificios ----------
func edificio(b: Manzana, R: Rect2i, k: String, frente := 1) -> void: # frente: 1 mira a +z, -1 a -z
	var S: Array = SPEC[k]; var plan: String = S[0]; var n: int = S[1]; var sub: int = S[2]; var g := b.rng; var de := [S[4][0], lin(S[4][1])]; var pi := [S[5][0], lin(S[5][1])]; var af := [S[6][0], lin(S[6][1]) * g.randf_range(.8, 1.1)]; var alto := ALTO if n > 1 or plan in ["casa", "chico"] else ALTO * 1.55; var e := {"k": k, "r": Rect2(R.position.x * C + b.o.x, R.position.y * C + b.o.z, R.size.x * C, R.size.y * C), "n0": -sub, "n1": n, "alto": alto, "id": b.id()}; b.edif.append(e)
	var cu := [] # cuartos: {r, l, t, puertas}
	for l in range(-sub, n):
		if not b.G.has(l): grilla(b, l, Rect2i(0, 0, NX, NZ), true)
		tapa(b, l, R, false)
	var hoyos := {} # por piso: agujeros de escalera
	for l in range(-sub, n + 1): hoyos[l] = []
	if plan in ["pasillo", "atrio"]: _pasillos(b, R, S, k, cu, hoyos, de, frente, 5 if plan == "pasillo" else 24)
	elif plan == "salon": _salon(b, R, S, cu, de, alto, frente)
	else: _casa(b, R, S, cu, de, plan == "chico", frente)
	# envolvente
	for l in range(-sub, n):
		var ki := "i%d" % l; var pu: Array = cu.filter(func(c): return c.l == l and c.has("calle")).map(func(c): return c.calle); var x0 := R.position.x; var z0 := R.position.y; var x1 := R.end.x; var z1 := R.end.y
		for q in [[0, z0, x0, x1, -1, 32], [0, z1 - 1, x0, x1, 1, 16], [1, x0, z0, z1, -1, 2], [1, x1 - 1, z0, z1, 1, 1]]:
			var hu := pu.filter(func(p): return p[0] == q[0] and p[1] == q[1]).map(func(p): return [p[2], p[3]]) if l == 0 else []; muro(b, q[0], q[1], q[2], q[3], l, alto, hu, ki, de, [q[4], af[1], af[0]] if l >= 0 else null)
			if l < 0: continue
			var w := 0 # ventanas: de afuera son vidrio sucio; de adentro, claridad
			for t in range(q[2] + 4, q[3] - 5, 7 + int(k == "torre") * -1):
				if hu.any(func(h): return t < h[1] + 1 and t + 3 > h[0] - 1): continue
				w += 1; var y := l * ALTO + 1.05; var u0: float = t * C; var u1: float = (t + 3) * C; var f0: float = (q[1] + .5) * C; var tab := g.randf() < .3; var ou: float = .115 * q[4]
				var a0 := Vector3(u0, y, f0 + minf(ou, 0)) if q[0] == 0 else Vector3(f0 + minf(ou, 0), y, u0); var a1 := Vector3(u1, y + 1.25, f0 + maxf(ou, 0)) if q[0] == 0 else Vector3(f0 + maxf(ou, 0), y + 1.25, u1); bloc(b, "ext", a0, a1, Color(1, 1, 1) if not tab else lin("#7a5a3c"), VENTANA if not tab else MADERA, false, q[5], 1.0)
				var bi := {32: 16, 16: 32, 2: 1, 1: 2}[q[5]] as int; var i0 := Vector3(u0, y, f0 - maxf(ou, 0)) if q[0] == 0 else Vector3(f0 - maxf(ou, 0), y, u0); var i1 := Vector3(u1, y + 1.25, f0 - minf(ou, 0)) if q[0] == 0 else Vector3(f0 - minf(ou, 0), y + 1.25, u1); bloc(b, ki, i0, i1, lin("#8fa6b4") * (1.5 if not tab else .25), VENTANA, true, bi, 1.0); B(b, ki).K[-1] += 64.0; B(b, ki).K[-4] += 64.0; B(b, ki).K[-7] += 64.0; B(b, ki).K[-10] += 64.0
				if w % 5 == 0 and l >= 0 and not tab and g.randf() < .6: b.luces.append([b.o + (i0 + i1) / 2 + Vector3(-q[4] * .5 if q[0] else 0.0, .2, 0.0 if q[0] else -q[4] * .5), Color(.45, .6, .75), .7, l])
	for l in range(-sub, n + 1):
		var ls := [R]
		for h in hoyos.get(l, []): ls = resta(ls, h)
		var y := l * ALTO if l < n else (n - 1) * ALTO + alto; var te = null if l == -sub else ["i%d" % (l - 1), lin("#a5a598"), PANEL if k != "cabana" else MADERA]
		if l < n: losa(b, "i%d" % l, ls, y + (.03 if l == 0 else 0.0), pi[1], pi[0], true, te)
		else: losa(b, "ext", [R], y + .2, lin("#c9d2d6"), NIEVE, false, te) # azotea nevada
	if sub: b.set_meta("hoyos", b.get_meta("hoyos", []) + hoyos[0])
	var yt := (n - 1) * ALTO + alto - .1; var A := Vector3(R.position.x * C, 0, R.position.y * C); var Z := Vector3(R.end.x * C, 0, R.end.y * C) # parapeto
	for q in [[A + Vector3(0, yt, 0), Vector3(Z.x, yt + .75, A.z + .2)], [Vector3(A.x, yt, Z.z - .2), Z + Vector3(0, yt + .75, 0)], [A + Vector3(0, yt, 0), Vector3(A.x + .2, yt + .75, Z.z)], [Vector3(Z.x - .2, yt, A.z), Z + Vector3(0, yt + .75, 0)]]: bloc(b, "ext", q[0], q[1], af[1] * .9, af[0], false, 55)
	if S[7]:
		var c := Vector3((R.position.x + R.size.x / 2.0) * C, minf(yt - .5, 3.05), (R.end.y if frente > 0 else R.position.y) * C + .25 * frente); b.carteles.append([S[7], b.o + c, 0.0 if frente > 0 else PI, 1.0 if S[7].length() < 14 else .8]); var w: float = S[7].length() * .24 + .5; bloc(b, "ext", c + Vector3(-w, -.45, -.12), c + Vector3(w, .45, .02 if frente > 0 else .12) - (Vector3(0, 0, .14) if frente < 0 else Vector3.ZERO), lin("#4a3226"), CHAPA, false, 63)
	# un cuarto escondido por edificio
	var cand := cu.filter(func(c): return c.has("una") and c.t != "hall" and c.l < 90); var sec = cand[g.randi() % cand.size()] if cand.size() > 3 else null
	if sec != null: sec.t = "secreto"; sec.sec = 1; b.secretos.append({"id": b.id(), "h": sec.una, "l": sec.l, "de": de})
	e.cu = cu
	for c in cu: _reserva(b, c)
	for c in cu: _amuebla(b, c, k, S)
	_mision(b, cu, k)
	for c in cu:
		if c.t == "secreto" or c.get("paz", false): continue
		var ar: float = c.r.get_area() * C * C
		if (c.l == 0 and c.has("calle")) or g.randf() > ar / 140.0 * S[9] * b.pel: continue
		var en: String = S[8][g.randi() % S[8].size()]; b.nidos.append({"id": b.id(), "k": en, "p": _libre_en(b, c.r, c.l), "l": c.l})
	if k == "cenit": b.nidos.append({"id": b.id(), "k": "boss", "p": _libre_en(b, cu[-1].r, 0), "l": 0}); b.nidos.append({"id": "patrona", "k": "boss", "p": _libre_en(b, cu[0].r, 0), "l": 0})
func _libre_en(b: Manzana, r: Rect2i, l: int) -> Vector3:
	for _i in 12:
		var c := Vector2i(r.position.x + b.rng.randi() % maxi(1, r.size.x), r.position.y + b.rng.randi() % maxi(1, r.size.y))
		if b.G[l].is_in_boundsv(c) and not b.G[l].is_point_solid(c): return b.o + Vector3((c.x + .5) * C, l * ALTO, (c.y + .5) * C)
	return b.o + Vector3(r.get_center().x * C, l * ALTO, r.get_center().y * C)
func _pasillos(b: Manzana, R: Rect2i, S: Array, k: String, cu: Array, hoyos: Dictionary, de: Array, frente: int, an: int) -> void: # pasillo o patio central a lo largo de x, cuartos a los dos lados
	var g := b.rng; var x0 := R.position.x + 1; var x1 := R.end.x - 1; var z0 := R.position.y + 1; var z1 := R.end.y - 1; var n: int = S[1]; var sub: int = S[2]; var ze := 14; var za := z0 + ze if frente > 0 else z1 - ze - 1; var fa := 1 if frente > 0 else -1 # za: pared del lado de la escalera
	var c0 := za + 1 if frente > 0 else za - an; var c1 := c0 + an; var zb := c1 if frente > 0 else c0 - 1; var ex := x0 + 2 + g.randi() % maxi(1, (x1 - x0) / 3) if an == 5 else x1 + 99 # dónde va la caja de la escalera
	for l in range(-sub, n):
		var ki := "i%d" % l; var pas := {"r": Rect2i(x0, c0, x1 - x0, an), "l": l, "t": "pasillo", "paz": false}; cu.append(pas)
		if l == 0: pas.calle = [1, R.position.x if g.randf() < .5 else R.end.x - 1, c0 + an / 2 - 2, c0 + an / 2 + 3]
		if an > 10:
			if l > 0:
				var h := Rect2i(x0 + 6, c0 + 6, x1 - x0 - 12, an - 12); var bar := lin("#6a6f6a"); hoyos[l].append(h); tapa(b, l, h); for q in [[Vector3(h.position.x * C, 0, h.position.y * C), Vector3(h.end.x * C, 1.05, h.position.y * C + .06)], [Vector3(h.position.x * C, 0, h.end.y * C - .06), Vector3(h.end.x * C, 1.05, h.end.y * C)], [Vector3(h.end.x * C - .06, 0, h.position.y * C), Vector3(h.end.x * C, 1.05, h.end.y * C)]]: var y := Vector3(0, l * ALTO, 0); bloc(b, ki, q[0] + y, q[1] + y, bar, VENTANA, true); choca(b, q[0] + y, q[1] + y)
				var m := h.position.y + h.size.y / 2; escalera(b, "i%d" % (l - 1), Rect2i(h.position.x, m - 3, 13, 5), 0, -1, l - 1, lin("#8f8f88")); for q in [[h.position.y, m - 3], [m + 2, h.end.y]]: var y := l * ALTO; var a := Vector3(h.position.x * C, y, q[0] * C); var c := Vector3(h.position.x * C + .06, y + 1.05, q[1] * C); bloc(b, ki, a, c, bar, VENTANA, true); choca(b, a, c)
			else:
				for q in range(x0 + 27, x1 - 6, 11): if g.randf() < .75: var no: String = ["banco", "kiosco", "tacho", "mesa", "carrito", "arbol"][g.randi() % 6]; planta(b, no, q * C, .03, (c0 + an / 2) * C + (g.randf() - .5) * 4, g.randi() % 4 * PI / 2, 0)
		for lado in 2:
			var fila := za if lado == 0 else zb; var r0 := (z0 if frente > 0 else za + 1) if lado == 0 else (zb + 1 if frente > 0 else z0); var r1 := (za if frente > 0 else z1) if lado == 0 else (z1 if frente > 0 else zb); var x := x0; var hu := []; var ent := false
			while x < x1:
				var w: int = 11 + g.randi() % 8 if k != "shopping" else 13 + g.randi() % 8; var esc := false
				if lado == 0 and an == 5 and n + sub > 1:
					if x == ex: esc = true; w = 13
					elif x < ex and x + w + 1 > ex - 9: w = ex - x - 1
				if not esc and x1 - x - w < 9: w = x1 - x
				if w < 6 and not esc: x += w + 1; continue
				var r := Rect2i(x, r0, w, r1 - r0); var fin := x + w >= x1; var t: String = S[3][g.randi() % S[3].size()]
				if k == "hospital" and l < 0: t = ["morgue", "morgue", "deposito"][g.randi() % 3]
				if esc: t = "escalera"
				elif lado == 1 and l == 0 and not ent and (x + w > (x0 + x1) / 2 or fin): t = "hall"; ent = true
				var c := {"r": r, "l": l, "t": t, "pu": []}; cu.append(c); var pa := w - 2 if t in ["escalera", "hall"] else (mini(w - 4, 8) if k == "shopping" else 3); var d := x + 1 + g.randi() % maxi(1, w - pa - 1); hu.append([d, d + pa]); c.pu.append([0, fila, d, d + pa])
				if t == "hall": var q := x + w / 2 - 3; c.calle = [0, R.end.y - 1 if frente > 0 else R.position.y, q, q + 6]; c.pu.append(c.calle)
				if not fin: # pared con el vecino
					var hv := []
					if g.randf() < .2 and t not in ["escalera", "hall", "bano"] and x + w + 1 != ex and r.size.y > 8: var q := r0 + 2 + g.randi() % (r.size.y - 6); hv = [[q, q + 3]]; c.pu.append([1, x + w, q, q + 3])
					muro(b, 1, x + w, r0, r1, l, ALTO, hv, ki, de)
					if hv.is_empty() and not esc: c.una = [0, fila, d, d + pa] # una sola puerta: sirve para esconderlo
				if esc: _caja_escalera(b, r, l, n, sub, hoyos, ki, frente)
				elif r.size.y > 19 and t != "hall": # cuarto hondo: se parte en dos
					var m := r0 + r.size.y / 2; var q := x + 1 + g.randi() % maxi(1, w - 4); muro(b, 0, m, x, x + w, l, ALTO, [[q, q + 3]], ki, de); var otro := Rect2i(x, m + 1, w, r1 - m - 1) if (lado == 0) != (frente > 0) else Rect2i(x, r0, w, m - r0); c.r = Rect2i(x, r0, w, m - r0) if (lado == 0) != (frente > 0) else Rect2i(x, m + 1, w, r1 - m - 1); c.pu.append([0, m, q, q + 3]); c.erase("una"); cu.append({"r": otro, "l": l, "t": S[3][g.randi() % S[3].size()], "pu": [[0, m, q, q + 3]], "una": [0, m, q, q + 3]})
				x += w + 1
			muro(b, 0, fila, x0, x1, l, ALTO, hu, ki, de)
		for q in range(x0 + 5, x1 - 4, 12): # tubos: algunos todavía andan
			var p := pon(b, "fluor", q * C, (l + 1) * ALTO - .24, (c0 + (an / 2.0 if an == 5 else 3.0)) * C, 0, l)
			if g.randf() < .38: var ro := g.randf() < .3; b.luces.append([p.p + Vector3(0, -.35, 0), Color(1, .22, .12) if ro else Color(.75, .95, .8), .9, l])
func _caja_escalera(b: Manzana, r: Rect2i, l: int, n: int, sub: int, hoyos: Dictionary, ki: String, frente: int) -> void: # tres franjas: sube, pasa, sube
	for q in [l - 1, l]:
		if q < -sub or q >= n - 1: continue
		var par := posmod(q, 2) == 0; var f := Rect2i(r.position.x + (0 if par else 9), r.position.y + (2 if frente > 0 else r.size.y - 12), 4, 10)
		if q == l: escalera(b, ki, f, 1, -frente, l, lin("#8f8c84"))
		else:
			hoyos[l].append(f); tapa(b, l, f); var x := (f.end.x if par else f.position.x) * C; var y := l * ALTO; var a := Vector3(x - .04, y, f.position.y * C); var c := Vector3(x + .04, y + 1.05, f.end.y * C); bloc(b, ki, a, c, lin("#5a5f5a"), VENTANA, true); choca(b, a, c)
			var zf := (f.end.y if frente > 0 else f.position.y) * C; a = Vector3(f.position.x * C, y, zf - .04); c = Vector3(f.end.x * C, y + 1.05, zf + .04); bloc(b, ki, a, c, lin("#5a5f5a"), VENTANA, true); choca(b, a, c)
func _salon(b: Manzana, R: Rect2i, S: Array, cu: Array, de: Array, alto: float, frente: int) -> void: # una nave grande con filas de cosas y cuartos al fondo
	var g := b.rng; var x0 := R.position.x + 1; var x1 := R.end.x - 1; var z0 := R.position.y + 1; var z1 := R.end.y - 1; var hon := 13; var zf := z0 + hon if frente > 0 else z1 - hon - 1; var na := Rect2i(x0, zf + 1, x1 - x0, z1 - zf - 1) if frente > 0 else Rect2i(x0, z0, x1 - x0, zf - z0); var en := x0 + (x1 - x0) / 2 - 4
	cu.append({"r": na, "l": 0, "t": "nave", "pu": [], "calle": [0, R.end.y - 1 if frente > 0 else R.position.y, en, en + 8]}); cu.append({"r": Rect2i(0, 0, 0, 0), "l": 0, "t": "puerta", "calle": [1, R.position.x if g.randf() < .5 else R.end.x - 1, na.position.y + 3, na.position.y + 7], "paz": true}); var x := x0; var hu := []; var i := 0
	while x < x1:
		var w := 14 + g.randi() % 9
		if x1 - x - w < 12: w = x1 - x
		var d := x + 1 + g.randi() % (w - 5); hu.append([d, d + 3]); var c := {"r": Rect2i(x, z0 if frente > 0 else zf + 1, w, hon), "l": 0, "t": S[3][i % S[3].size()], "pu": [[0, zf, d, d + 3]], "una": [0, zf, d, d + 3]}; cu.append(c); i += 1
		if x + w < x1: muro(b, 1, x + w, c.r.position.y, c.r.end.y, 0, alto, [], "i0", de)
		x += w + 1
	muro(b, 0, zf, x0, x1, 0, alto, hu, "i0", de)
	for u in range(x0 + 8, x1 - 6, 12): # columnas
		for v in range(na.position.y + 6, na.end.y - 4, 12): var a := Vector3(u * C, 0, v * C); bloc(b, "i0", a, a + Vector3(.5, alto, .5), de[1] * .9, HORMIGON, true, 51); choca(b, a, a + Vector3(.5, alto, .5)); tapa(b, 0, Rect2i(u, v, 1, 1)); b.ocup[Vector3i(u, 0, v)] = 1
	for u in range(x0 + 6, x1 - 4, 14):
		for v in range(na.position.y + 5, na.end.y, 14):
			var p := pon(b, "fluor", u * C, alto - .02, v * C, 0, 0)
			if g.randf() < .34: b.luces.append([p.p + Vector3(0, -1.4, 0), Color(.8, .95, .85) if g.randf() < .7 else Color(1, .5, .2), 1.3, 0])
func _casa(b: Manzana, R: Rect2i, S: Array, cu: Array, de: Array, chico: bool, frente: int) -> void: # cuatro ambientes, o local con trastienda
	var g := b.rng; var x0 := R.position.x + 1; var x1 := R.end.x - 1; var z0 := R.position.y + 1; var z1 := R.end.y - 1; var zf := R.end.y - 1 if frente > 0 else R.position.y; var m := (z0 + int((z1 - z0) * (.36 if frente > 0 else .62))); var q := x0 + 2 + g.randi() % maxi(1, x1 - x0 - 8); var del := Rect2i(x0, m + 1, x1 - x0, z1 - m - 1) if frente > 0 else Rect2i(x0, z0, x1 - x0, m - z0); var atr := Rect2i(x0, z0, x1 - x0, m - z0) if frente > 0 else Rect2i(x0, m + 1, x1 - x0, z1 - m - 1)
	if chico: muro(b, 0, m, x0, x1, 0, ALTO, [[q, q + 3]], "i0", de); var e := x0 + (x1 - x0) / 2 - 2; cu.append({"r": del, "l": 0, "t": S[3][0], "pu": [[0, m, q, q + 3]], "calle": [0, zf, e, e + 4]}); cu.append({"r": atr, "l": 0, "t": S[3][1], "pu": [[0, m, q, q + 3]]}); return
	var ma := x0 + int((x1 - x0) * g.randf_range(.4, .6)); var h1 := x0 + 1 + g.randi() % maxi(1, ma - x0 - 4); var h2 := ma + 1 + g.randi() % maxi(1, x1 - ma - 5); muro(b, 0, m, x0, x1, 0, ALTO, [[h1, h1 + 3], [h2, h2 + 3]], "i0", de); muro(b, 1, ma, atr.position.y, atr.end.y, 0, ALTO, [], "i0", de); var v := del.position.y + 1 + g.randi() % maxi(1, del.size.y - 5); muro(b, 1, ma, del.position.y, del.end.y, 0, ALTO, [[v, v + 3]], "i0", de); var iz := g.randf() < .5; var ce := (x0 + (ma - x0) / 2 - 1) if iz else (ma + (x1 - ma) / 2 - 1)
	cu.append({"r": Rect2i(x0, del.position.y, ma - x0, del.size.y), "l": 0, "t": "estar" if iz else "cocina", "pu": [[0, m, h1, h1 + 3], [1, ma, v, v + 3]]}); cu.append({"r": Rect2i(ma + 1, del.position.y, x1 - ma - 1, del.size.y), "l": 0, "t": "cocina" if iz else "estar", "pu": [[0, m, h2, h2 + 3], [1, ma, v, v + 3]]}); cu[0 if iz else 1].calle = [0, zf, ce, ce + 3]
	cu.append({"r": Rect2i(x0, atr.position.y, ma - x0, atr.size.y), "l": 0, "t": "dormi", "pu": [[0, m, h1, h1 + 3]], "una": [0, m, h1, h1 + 3]}); cu.append({"r": Rect2i(ma + 1, atr.position.y, x1 - ma - 1, atr.size.y), "l": 0, "t": ["bano", "dormi", "deposito"][g.randi() % 3], "pu": [[0, m, h2, h2 + 3]], "una": [0, m, h2, h2 + 3]})
	if g.randf() < .5: b.luces.append([b.o + Vector3(ma * C, 2.6, m * C), Color(1, .7, .4), .9, 0])

# ---------- muebles y botín ----------
func _reserva(b: Manzana, c: Dictionary) -> void: # delante de las puertas no va nada, tampoco del lado del vecino
	for p in c.get("pu", []) + ([c.calle] if c.has("calle") else []):
		for t in range(p[2] - 1, p[3] + 1):
			for d in range(-3, 4) if not is_same(p, c.get("calle")) else range(-8, 9): b.ocup[Vector3i(t, c.l, p[1] + d) if p[0] == 0 else Vector3i(p[1] + d, c.l, t)] = 1
func _amuebla(b: Manzana, c: Dictionary, k: String, S: Array) -> void:
	var g := b.rng; var y: float = c.l * ALTO + (.03 if c.l == 0 else 0.0); var r: Rect2i = c.r
	_reserva(b, c)
	if c.t == "nave": _nave(b, r, k); return
	if c.t in ["escalera", "puerta"]: return
	if c.t == "pasillo":
		for _i in r.size.x / 9:
			if g.randf() < .7: var no: String = {"hospital": ["camilla", "suero", "sillat", "banco"], "cuartel": ["cajon", "barril", "cartones"]}.get(k, ["cartones", "sillat", "tacho", "banco"])[g.randi() % (4 if k != "cuartel" else 3)]; var u := r.position.x + 2 + g.randi() % maxi(1, r.size.x - 4); _pone(b, no, Vector2(u * C, r.position.y * C + .02), 0.0, y, c.l, c, k)
		return
	var T: Array = CUARTO[c.t]; var L := (r.size.x + r.size.y) * 2 * C; var n := int(L * T[2] * g.randf_range(.7, 1.15))
	for _i in n:
		var no: String = T[0][g.randi() % T[0].size()]; var la := g.randi() % 4; var w := medida(no).size.x / 2 + .06; var a := r.position.x * C if la < 2 else r.position.y * C; var z := r.end.x * C if la < 2 else r.end.y * C
		if z - a < w * 2: continue
		var t := g.randf_range(a + w, z - w); var p: Vector2 = [Vector2(t, r.position.y * C + .02), Vector2(t, r.end.y * C - .02), Vector2(r.position.x * C + .02, t), Vector2(r.end.x * C - .02, t)][la]; _pone(b, no, p, [0.0, PI, PI / 2, -PI / 2][la], y, c.l, c, k)
	if T[1].size() and r.size.x > 8 and r.size.y > 8:
		for _i in maxi(1, r.get_area() / 160):
			var no: String = T[1][g.randi() % T[1].size()]; _pone(b, no, Vector2((r.position.x + 4 + g.randf() * (r.size.x - 8)) * C, (r.position.y + 4 + g.randf() * (r.size.y - 8)) * C), g.randi() % 4 * PI / 2, y, c.l, c, k)
	if g.randf() < .3: pon(b, "escombro", (r.position.x + 2 + g.randf() * maxf(1, r.size.x - 4)) * C, y, (r.position.y + 2 + g.randf() * maxf(1, r.size.y - 4)) * C, g.randf() * TAU, c.l, Color.WHITE, .6)
	if g.randf() < .2 or c.t == "secreto": b.luces.append([b.o + Vector3(r.get_center().x * C, y + 2.5, r.get_center().y * C), Color(1, .72, .4) if c.t == "secreto" else [Color(.7, .9, .8), Color(1, .3, .15), Color(1, .75, .45)][g.randi() % 3], .9, c.l])
	if c.t == "secreto":
		for i in 5: _suelto(b, k, 3, b.o + Vector3((r.get_center().x + (i % 3 - 1) * 1.2) * C, y + .1, (r.get_center().y + (i / 3 - .5) * 1.6) * C), c.l)
func _nave(b: Manzana, r: Rect2i, k: String) -> void: # filas de góndolas, puestos, cintas o contenedores
	var g := b.rng; var y := .03; var c := {"t": "nave", "l": 0}; var fi: Array = {"mercado": ["mostrador", "gondola", "cajon", "mostrador", "pallet", "barril"], "cenit": ["gondola", "gondola", "gondola", "heladera"], "fabrica": ["cinta", "maquina", "tanque", "cinta", "barril"]}.get(k, ["estante", "cajon", "pallet", "cartones", "barril"]); var pasoz := 8 if k == "cenit" else 10
	for v in range(r.position.y + 6, r.end.y - 6, pasoz):
		var x := r.position.x + 5
		while x < r.end.x - 6: var no: String = fi[g.randi() % fi.size()]; var w := int(medida(no).size.x / C) + 1; if g.randf() < .82: _pone(b, no, Vector2((x + w / 2.0) * C, v * C), 0.0 if g.randf() < .6 else PI, y, 0, c, k); x += w + (1 if g.randf() < .75 else 5)
	for _i in 8: _pone(b, ["carrito", "cartones", "sillat", "tacho"][g.randi() % 4], Vector2((r.position.x + 3 + g.randf() * (r.size.x - 6)) * C, (r.position.y + 3 + g.randf() * (r.size.y - 6)) * C), g.randf() * TAU, y, 0, c, k)
func _pone(b: Manzana, no: String, p: Vector2, a: float, y: float, l: int, c: Dictionary, k: String) -> void:
	var g := b.rng; var q = planta(b, no, p.x, y, p.y, a, l)
	if q == null: return
	if ABRE.has(no): _cofre(b, q, no, l, k, .6 if c.t != "secreto" else 1.0)
	elif SUP.has(no):
		for h in SUP[no]:
			if g.randf() < (.2 if c.t != "secreto" else .8) and (k != "sucursal"): var m := medida(no); _suelto(b, k, 1, q.t * Vector3((g.randf() - .5) * m.size.x * .7, h + .09, m.get_center().z), l)
	if no == "escritorio" and g.randf() < .6: var e := pon(b, "compu", 0, 0, 0); e.t = q.t * Transform3D(Basis.IDENTITY, Vector3(.3, .74, .35)); e.p = e.t.origin; e.l = l; e.f = Lote.fila(e.t)
func _cofre(b: Manzana, q: Dictionary, no: String, l: int, k: String, pr: float) -> void:
	var it := []
	if b.rng.randf() < pr:
		for _i in 1 + b.rng.randi() % 3: it.append(azar_botin(b.rng, k, b.pel, 0))
	var m := medida(no); b.cofres.append({"id": b.id(), "n": no, "t": q.t, "l": l, "m": m, "it": it, "p": q.t * Vector3(0, minf(1.2, m.size.y * .7), m.end.z)})
func _suelto(b: Manzana, k: String, rico: int, p: Vector3, l: int) -> void: b.botin.append({"id": b.id(), "d": azar_botin(b.rng, k, b.pel, rico), "p": p, "l": l})
func azar_botin(g: RandomNumberGenerator, k: String, pel: float, rico: int) -> Dictionary: # qué aparece: balas y botellas primero, armas casi nunca
	var q := g.randf(); var ar: float = (.03 + .02 * pel) * (3.0 if rico > 2 else 1.0) * (2.2 if k in ["cuartel", "galpon"] else 1.0)
	if q < ar: return {"arma": ["pistola", "pistola", "cano", "machete", "recortada", "fusil" if pel > 1.2 else "pistola", "rayos" if pel > 1.5 else "cano"][g.randi() % 7], "balas": g.randi() % 3, "mag": true, "ab": false}
	q = g.randf()
	if q < .24: var m: String = ["pistola", "pistola", "recortada", "fusil", "rayos"][g.randi() % (3 if pel < 1.1 else 5)]; return {"mun": m, "n": {"pistola": 6, "recortada": 3, "fusil": 12, "rayos": 8}[m] + g.randi() % 5}
	if q < .37: return {"bot": 1}
	if k in ["hospital", "farmacia"] and q < .58: return {"vd": 0.0} if g.randf() < .7 else {"yodo": 1}
	if q < .42: return {"vd": 0.0}
	if q < .52: var t := "comun" if g.randf() < .65 else ("reforzada" if g.randf() < .75 else "atomica"); return {"pila": {"t": t, "c": g.randf_range(.45, 1.0)}}
	if q < .54 + rico * .02: return {"mod": Robot.MODS.keys()[g.randi() % Robot.MODS.size()]}
	if q < .60 + rico * .03: return {"ant": E.OBJ.keys()[g.randi() % E.OBJ.size()]}
	if q < .64: return {"semi": E.SEMI.keys()[g.randi() % E.SEMI.size()], "n": 2}
	if q < .67: return {"nafta": 1}
	if q < .82: return {"chat": 3 + g.randi() % 5}
	var li: Array = {"hospital": ["perfumeria", "limpieza"], "farmacia": ["perfumeria", "limpieza"], "torre": ["conservas", "bebidas", "desayuno"], "shopping": ["bazar", "golosinas", "perfumeria"]}.get(k, ["conservas", "bebidas", "basico", "bodega", "golosinas"]); var ps := Datos.PROD.filter(func(p): return p.lic in li and p.w < .3); var p: Dictionary = ps[g.randi() % ps.size()]; return {"p": p.id, "n": 1}
func _mision(b: Manzana, cu: Array, k: String) -> void: # el objeto de la historia, en el cuarto más escondido
	var m: String = {"farmacia": "farmacia", "fabrica": "fabrica", "cuartel": "deposito", "galpon": "puerto", "cenit": "cenit"}.get(k, "")
	if m == "" or cu.is_empty(): return
	var c = cu.filter(func(q): return q.t not in ["pasillo", "escalera", "nave", "puerta", "hall", "secreto"]); c = c[-1] if c.size() else cu[-1]; var p := _libre_en(b, c.r, c.l); pon(b, "mesita", p.x - b.o.x, p.y, p.z - b.o.z, 0, c.l); b.botin.append({"id": "mis." + m, "d": {"mis": m}, "p": p + Vector3(0, .54, .22), "l": c.l}); b.luces.append([p + Vector3(0, 1.8, .4), Color(1, .85, .5), 1.0, c.l])

# ---------- manzanas ----------
func armar(b: Manzana) -> void:
	var v := Vector2i(b.i, b.j); b.o = origen(v); b.tipo = tipo(v); b.rng.seed = hash([semilla, b.i, b.j]); var g := b.rng; b.pel = .55 + minf(1.6, v.length() * .32); grilla(b, 0, Rect2i(0, 0, NX, NZ), false)
	match b.tipo:
		"casa": _hogar(b)
		"plaza": _plaza(b, v == Vector2i(0, 1))
		"avenida": edificio(b, Rect2i(4, 40, 40, 30), "farmacia"); edificio(b, Rect2i(50, 38, 44, 32), "sucursal"); relleno(b, Rect2i(2, 2, 44, 32), 4); edificio(b, Rect2i(50, 2, 50, 33), "torre", -1)
		"casas": _casas(b, "casa")
		"bosque": _casas(b, "cabana")
		"hospital": edificio(b, Rect2i(6, 8, 92, 50), "hospital"); planta(b, "auto1", 8, 0, 32.5, 1.4, 0); _verde(b, Rect2i(4, 60, 96, 10), 5)
		"shopping": edificio(b, Rect2i(4, 3, 96, 64), "shopping")
		"mercado": edificio(b, Rect2i(8, 6, 88, 58), "mercado")
		"cenit": edificio(b, Rect2i(8, 6, 88, 54), "cenit")
		"fabrica": edificio(b, Rect2i(5, 5, 92, 56), "fabrica"); planta(b, "tanque", 50, 0, 34, PI, 0)
		"cuartel": edificio(b, Rect2i(8, 12, 88, 46), "cuartel"); for x in [3, 12, 40, 49]: _pone(b, "contenedor", Vector2(x, 33), 0, 0, 0, {"t": ""}, "cuartel")
		"puerto": _puerto(b)
		"subte": _subte(b)
		_: # torres: tres edificios de departamentos con la medianera pegada
			var x := 2
			for i in 3: var w := 30 + g.randi() % 4; _torre(b, Rect2i(x, 34, w, 36), i != 1 or g.randf() < .6); x += w + 1
			relleno(b, Rect2i(2, 2, 40, 28), 3 + g.randi() % 4); relleno(b, Rect2i(46, 2, 54, 28), 4 + g.randi() % 4)
	_calle(b); b.nid = maxi(b.nid, 5000)
	for _i in 2 + int(b.pel * 2): # los que andan afuera
		if v != Vector2i.ZERO and v != Vector2i(0, 1): var p := _libre_en(b, Rect2i(0, 72, NX, 28) if g.randf() < .6 else Rect2i(104, 0, 28, NZ), 0); b.nidos.append({"id": b.id(), "k": ["palido", "bug", "raider", "reptil"][g.randi() % (3 if b.pel < 1 else 4)], "p": p, "l": 0})
	b.lista = true
func _torre(b: Manzana, R: Rect2i, abierta: bool) -> void:
	if abierta: edificio(b, R, "torre")
	else: relleno(b, R, 6)
func relleno(b: Manzana, R: Rect2i, n: int) -> void: # edificio cerrado, solo fachada
	var g := b.rng; var c := lin(["#a89a84", "#8f7a68", "#a5806a", "#8a8f8a", "#b0a48c"][g.randi() % 5]); var ca: int = [REVOQUE, LADRILLO, HORMIGON][g.randi() % 3]; var a := Vector3(R.position.x * C, 0, R.position.y * C); var z := Vector3(R.end.x * C, n * ALTO, R.end.y * C); bloc(b, "ext", a, z, c, ca, false, 51, .6); bloc(b, "ext", Vector3(a.x, z.y - .1, a.z), z + Vector3(0, .1, 0), Color(.75, .8, .85), NIEVE, false, 4); choca(b, a, z); tapa(b, 0, R)
	for l in n:
		for q in [[0, z.z, R.position.x, R.end.x, 16], [0, a.z, R.position.x, R.end.x, 32], [1, z.x, R.position.y, R.end.y, 1], [1, a.x, R.position.y, R.end.y, 2]]:
			var y := l * ALTO + (1.05 if l else .1); var h := 1.3 if l else 2.4
			for t in range(q[2] + 3, q[3] - 4, 6):
				var t0: float = t * C; var t1: float = (t + 3) * C; var ou := .03 if q[4] in [16, 1] else -.03; var f: float = q[1]; var pe: bool = l == 0; var w0 := Vector3(t0, y, minf(f, f + ou)) if q[0] == 0 else Vector3(minf(f, f + ou), y, t0); var w1 := Vector3(t1, y + h, maxf(f, f + ou)) if q[0] == 0 else Vector3(maxf(f, f + ou), y + h, t1); bloc(b, "ext", w0, w1, Color(1, 1, 1) if not pe else lin("#7f8a88"), VENTANA if not pe else PERSIANA, false, q[4], 1.0)
				if l and g.randf() < .18: var bo := .8 if q[4] in [16, 1] else -.8; bloc(b, "ext", Vector3(t0 - .2, y - .95, minf(f, f + bo)) if q[0] == 0 else Vector3(minf(f, f + bo), y - .95, t0 - .2), Vector3(t1 + .2, y - .75, maxf(f, f + bo)) if q[0] == 0 else Vector3(maxf(f, f + bo), y - .75, t1 + .2), c * .8, HORMIGON, false)
func _calle(b: Manzana) -> void:
	var g := b.rng; var ls := [Rect2i(0, 0, BX, BZ)]
	for h in b.get_meta("hoyos", []): ls = resta(ls, h)
	for e in b.edif: var r := Rect2i(roundi((e.r.position.x - b.o.x) / C), roundi((e.r.position.y - b.o.z) / C), roundi(e.r.size.x / C), roundi(e.r.size.y / C)); ls = resta(ls, r)
	if b.tipo == "casa": ls = resta(ls, Rect2i(18, 36, 46, 36)) # el local tiene su propio piso
	losa(b, "ext", ls, 0, lin("#8a857a"), VEREDA if not b.tipo in ["plaza", "bosque", "casas"] else TIERRA, false)
	if b.tipo == "casa": choca(b, Vector3(9, -.22, 18), Vector3(32, 0, 36))
	losa(b, "ext", [Rect2i(0, 72, NX, 8), Rect2i(0, 94, NX, 6), Rect2i(104, 0, 7, 72), Rect2i(125, 0, 7, 72)], 0, lin("#a09a8e"), VEREDA, false); losa(b, "ext", [Rect2i(0, 80, NX, 14), Rect2i(111, 0, 14, 80), Rect2i(111, 94, 14, 6)], -.12, lin("#6a6c70"), ASFALTO, false)
	for q in [[Vector3(0, -.12, 39.9), Vector3(66, 0, 40), 16], [Vector3(0, -.12, 47), Vector3(66, 0, 47.1), 32], [Vector3(55.4, -.12, 0), Vector3(55.5, 0, 36), 1], [Vector3(62.5, -.12, 0), Vector3(62.6, 0, 36), 2]]: bloc(b, "ext", q[0], q[1], lin("#8f8a80"), HORMIGON, false, q[2])
	for x in range(3, 52, 5): bloc(b, "ext", Vector3(x, -.13, 43.4), Vector3(x + 2, -.112, 43.6), lin("#c9c4b0"), HORMIGON, false, 4)
	for z in range(3, 36, 5): bloc(b, "ext", Vector3(58.9, -.13, z), Vector3(59.1, -.112, z + 2), lin("#c9c4b0"), HORMIGON, false, 4)
	for i in 6: bloc(b, "ext", Vector3(53.2, -.13, 40.4 + i * 1.1), Vector3(55, -.11, 41 + i * 1.1), lin("#c9c4b0"), HORMIGON, false, 4)
	var hogar := b.tipo == "casa"
	for x in [6.0, 24.0, 42.0]: planta(b, "farol", x if not hogar or x != 24.0 else 12.0, 0, 39.4, 0, 0); planta(b, "farol", x + 7, 0, 47.6, PI, 0)
	for z in [8.0, 26.0]: planta(b, "poste", 63.4, 0, z, PI / 2, 0); planta(b, "arbol", 53.2, 0, z + 6, g.randf() * TAU, 0)
	for x in [15.0, 33.0, 50.0]:
		if not hogar and g.randf() < .7: planta(b, "arbol", x, 0, 38.4, g.randf() * TAU, 0)
		if g.randf() < .6: planta(b, ["tacho", "contenedor", "parada", "kiosco", "arbol"][g.randi() % 5], x - 5, 0, 48.6, PI, 0)
	planta(b, "semaforo", 52.6, 0, 39.3, 0, 0)
	for i in 8: # autos abandonados, sin cortar la calle
		if g.randf() > .8 or (hogar and i < 2): continue
		var no: String = ["auto1", "auto2", "auto3"][g.randi() % 3] if i else "colectivo"; var enz := i > 2; var x := g.randf_range(6, 46) if not enz else 57.4 + g.randi() % 2 * 3.4; var z := 41.7 + g.randi() % 2 * 3.4 if not enz else g.randf_range(5, 32); var q = planta(b, no, x, -.12, z, (PI / 2 if not enz else 0.0) + g.randf_range(-.25, .25), 0)
		if q != null and no != "colectivo": _cofre(b, q, no, 0, "calle", .45); b.cofres[-1].p = q.t * Vector3(0, .9, -2.0)
	for _i in 4 if hogar else 9: planta(b, ["cartones", "tacho", "barril", "cajon", "carrito", "pallet"][g.randi() % 6], g.randf_range(2, 64) if not hogar else g.randf_range(30, 62), 0, [38.2, 48.3, 41.0][g.randi() % 3], g.randf() * TAU, 0)
	for _i in 0 if hogar else 6: pon(b, "escombro", g.randf_range(2, 64), 0, 37 + g.randi() % 2 * 11, g.randf() * TAU, 0, Color.WHITE, .8)
func _verde(b: Manzana, R: Rect2i, n: int) -> void:
	for _i in n: planta(b, ["arbol", "pino", "banco", "arbol", "pino"][b.rng.randi() % 5], (R.position.x + 2 + b.rng.randf() * (R.size.x - 4)) * C, 0, (R.position.y + 2 + b.rng.randf() * (R.size.y - 4)) * C, b.rng.randf() * TAU, 0)
func _hogar(b: Manzana) -> void: # la manzana del súper: el local al medio, el refugio al lado, un patio atrás y el refugio 9 abajo
	tapa(b, 0, Rect2i(16, 35, 48, 37)); relleno(b, Rect2i(1, 4, 40, 26), 3); relleno(b, Rect2i(46, 2, 56, 28), 5); relleno(b, Rect2i(0, 32, 8, 38), 2)
	var de := [MADERA, lin("#a88a68")]; var r := Rect2i(81, 55, 20, 15); var x := Vector3(REF.x - b.o.x, 0, REF.z - b.o.z) # refugio de 9 × 6 m por dentro
	var R := Rect2i(int((x.x - .5) / C), int((x.z - 3.5) / C), 20, 14); r = R; b.edif.append({"k": "refugio", "r": Rect2(R.position.x * C + b.o.x, R.position.y * C + b.o.z, R.size.x * C, R.size.y * C), "n0": 0, "n1": 1, "alto": ALTO, "id": "ref", "paz": true}); tapa(b, 0, R, false); var af := [REVOQUE, lin("#a88f70")]
	muro(b, 0, R.position.y, R.position.x, R.end.x, 0, ALTO, [], "i0", de, [-1, af[1], af[0]]); muro(b, 0, R.end.y - 1, R.position.x, R.end.x, 0, ALTO, [[R.end.x - 5, R.end.x - 2]], "i0", de, [1, af[1], af[0]]); muro(b, 1, R.position.x, R.position.y, R.end.y, 0, ALTO, [], "i0", de, [-1, af[1], af[0]]); muro(b, 1, R.end.x - 1, R.position.y, R.end.y, 0, ALTO, [], "i0", de, [1, af[1], af[0]])
	losa(b, "i0", [R], .03, lin("#8a6a48"), MADERA, true); losa(b, "ext", [R], ALTO + .2, lin("#c9d2d6"), NIEVE, false, ["i0", lin("#a08a6c"), MADERA]); b.carteles.append(["REFUGIO", b.o + Vector3((R.position.x + 7) * C, 2.7, R.end.y * C + .06), 0.0, .7])
	for q in [["r_cama", 7.9, -2.3, -PI / 2], ["r_sofa", 4.5, 2.35, PI], ["r_alfombra", 4.5, .6, 0.0], ["r_mesa", 4.5, .7, 0.0], ["r_cocina", .55, -1.4, PI / 2], ["r_radio", 1.6, 2.6, PI], ["r_repisa", 4.5, -2.8, 0.0], ["r_plantas", 8.5, .8, -PI / 2]]: pon(b, "*" + q[0], x.x + q[1], .03, x.z + q[2], q[3], 0)
	for q in [[7.0, -2.9, 8.9, -1.3], [3.4, 2.0, 5.6, 2.9], [0, -2.4, .9, -.3], [3.0, -2.95, 6.0, -2.5], [1.0, 2.3, 2.2, 2.9]]: choca(b, x + Vector3(q[0], 0, q[1]), x + Vector3(q[2], .75, q[3]))
	b.luces.append_array([[REF + Vector3(4.5, 2.2, .5), Color(1, .72, .4), 2.0, 0], [REF + Vector3(7.8, 1.4, -2.2), Color(1, .6, .35), 1.2, 0], [REF + Vector3(1.0, 2.0, -1.4), Color(1, .8, .5), 1.4, 0], [REF + Vector3(4.5, 2.2, -2.2), Color(1, .85, .6), 1.3, 0]])
	# refugio 9: se baja por la puerta tapiada del depósito
	var g := b.rng; var H := Rect2i(1, 5, 60, 62); grilla(b, -1, H, true); var dh := [HORMIGON, lin("#8f947f")]; var hb := Rect2i(8, 67, 10, 4); b.set_meta("hoyos", [hb]); tapa(b, -1, Rect2i(2, 6, 58, 60), false)
	grilla(b, -1, Rect2i(0, 4, 62, 68), true); tapa(b, -1, Rect2i(2, 6, 58, 60), false); tapa(b, -1, Rect2i(2, 66, 6, 5), false)
	for w in [[1, 7, 66, 71, []], [0, 65, 7, 61, []], [0, 71, 1, 19, []], [1, 1, 5, 71, []], [1, 60, 5, 66, []], [0, 5, 1, 61, []]]: muro(b, w[0], w[1], w[2], w[3], -1, ALTO, w[4], "i-1", dh)
	for w in [[0, 66, 7, 18], [0, 71, 7, 18]]: muro(b, 0, w[1], w[2], w[3], 0, ALTO, [], "i0", dh)
	muro(b, 1, 7, 66, 72, 0, ALTO, [], "i0", dh); escalera(b, "i-1", hb, 0, 1, -1, lin("#8f8c84")); losa(b, "i-1", [Rect2i(1, 5, 60, 67)], -ALTO, lin("#78796c"), HORMIGON, true); bloc(b, "i0", Vector3(3.5, ALTO - .3, 33), Vector3(9, ALTO, 36), dh[1], PANEL, true, 8)
	for q in resta([Rect2i(1, 5, 60, 67)], hb): bloc(b, "i-1", Vector3(q.position.x * C, -.3, q.position.y * C), Vector3(q.end.x * C, -.22, q.end.y * C), lin("#8a8a7c"), PANEL, true, 8, 1.0)
	b.edif.append({"k": "bunker", "r": Rect2(b.o.x, b.o.z + 2, 31, 34), "n0": -1, "n1": 0, "alto": ALTO, "id": "bunker"}); var cu := []; var xm := 30
	for w in [[1, 20, 6, 65, [[36, 39], [12, 15], [55, 58]]], [1, 42, 6, 65, [[20, 23], [48, 51]]], [0, 26, 2, 20, [[9, 12]]], [0, 44, 2, 20, [[8, 11]]], [0, 34, 21, 42, [[28, 31]]], [0, 40, 43, 60, [[50, 53]]]]: muro(b, w[0], w[1], w[2], w[3], -1, ALTO, w[4], "i-1", dh)
	for q in [[Rect2i(2, 6, 18, 20), "dormi"], [Rect2i(2, 27, 18, 17), "guardia"], [Rect2i(2, 45, 18, 20), "hall"], [Rect2i(21, 6, 21, 28), "dormi"], [Rect2i(21, 35, 21, 30), "comidas"], [Rect2i(43, 6, 17, 34), "deposito"], [Rect2i(43, 41, 17, 24), "maquinas"]]: cu.append({"r": q[0], "l": -1, "t": q[1], "pu": [[1, 20, 36, 39], [1, 20, 12, 15], [1, 20, 55, 58], [1, 42, 20, 23], [1, 42, 48, 51], [0, 26, 9, 12], [0, 44, 8, 11], [0, 34, 28, 31], [0, 40, 50, 53], [0, 65, 2, 7]]})
	for c in cu:
		_amuebla(b, c, "cuartel", SPEC.cuartel)
		if c.t != "hall": b.nidos.append({"id": b.id(), "k": ["palido", "bug", "reptil"][g.randi() % 3], "p": _libre_en(b, c.r, -1), "l": -1})
	for i in 3: var c: Dictionary = cu[[1, 3, 6][i]]; var p := _libre_en(b, c.r, -1); b.botin.append({"id": "mis.sotano%d" % i, "d": {"mis": "sotano", "i": i}, "p": p + Vector3(0, .06, 0), "l": -1}); b.luces.append([p + Vector3(0, 1.7, 0), Color(1, .8, .4), 1.1, -1])
func _plaza(b: Manzana, feria: bool) -> void:
	_verde(b, Rect2i(4, 4, 96, 64), 34)
	planta(b, "hamaca", 40, 0, 8, .3, 0); planta(b, "hamaca", 44, 0, 28, 1.2, 0)
	for q in [[24.0, 0, 6.5], [27.5, 0, 6.5]]: bloc(b, "ext", Vector3(q[0], 0, q[2]), Vector3(q[0] + 2.4, .5, q[2] + 2.4), lin("#8f8a80"), HORMIGON, false, 55); choca(b, Vector3(q[0], 0, q[2]), Vector3(q[0] + 2.4, .5, q[2] + 2.4))
	if not feria: b.nidos.append({"id": b.id(), "k": "reptil", "p": _libre_en(b, Rect2i(20, 20, 60, 30), 0), "l": 0}); return
	var f := FER - b.o; b.edif.append({"k": "feria", "r": Rect2(FER.x - .6, FER.z - 3.6, 13, 7.4), "n0": 0, "n1": 1, "alto": 3.2, "id": "feria", "paz": true, "abierto": true})
	for q in [["f_tiro", 2.2, -2.8, 0.0], ["f_latas", 6.2, -2.8, 0.0], ["f_maquina", 9.6, -2.5, 0.0], ["f_premios", 3.6, 2.8, PI]]: pon(b, "*" + q[0], f.x + q[1], 0, f.z + q[2], q[3], 0); choca(b, f + Vector3(q[1] - 1.3, 0, q[2] - .25), f + Vector3(q[1] + 1.3, .95, q[2] + .5))
	for i in 3: pon(b, "*b_guirnalda", f.x + 1.6 + i * 4.0, 2.75, f.z - .2, 0, 0)
	b.carteles.append(["FERIA DEL PÁRAMO", FER + Vector3(5, 3.5, 4.2), 0.0, .8]); b.luces.append_array([[FER + Vector3(2.2, 2.3, -1.6), Color(1, .55, .3), 2.0, 0], [FER + Vector3(6.2, 2.3, -1.6), Color(1, .8, .4), 2.0, 0], [FER + Vector3(9.6, 1.8, -1.6), Color(.4, .8, 1), 1.8, 0]])
func _casas(b: Manzana, k: String) -> void:
	var g := b.rng
	for f in 2:
		for i in 4:
			var w := 17 + g.randi() % 4; var d := 18 + g.randi() % 5; var x := 3 + i * 25 + g.randi() % 3; var z := 46 + (4 if k == "casa" else 0) - 0 if f else 4 + g.randi() % 4
			if k == "cabana" and i == 2: continue
			edificio(b, Rect2i(x, mini(z, 70 - d), w, d), k, 1 if f else -1)
	_verde(b, Rect2i(2, 28, 100, 16), 16 if k == "casa" else 26); _verde(b, Rect2i(2, 2, 100, 68), 6 if k == "casa" else 26)
	if k == "cabana": planta(b, "tumba", 30, 0, 18, 0, 0); planta(b, "tumba", 31.2, 0, 18, 0, 0); _suelto(b, k, 3, b.o + Vector3(30.6, .1, 18.6), 0)
func _puerto(b: Manzana) -> void:
	var g := b.rng; edificio(b, Rect2i(4, 4, 96, 30), "galpon")
	for f in 3:
		var x := 3.0
		while x < 48:
			if g.randf() < .82: _contenedor(b, x, 19.4 + f * 5.4, g.randi() % 2 if f != 1 else 0, g.randf() < .45)
			x += 7.0 if g.randf() < .8 else 9.5
func _contenedor(b: Manzana, x: float, z: float, pila: int, abierto: bool) -> void: # 6 × 2,5 × 2,6 m; el abierto se puede pisar
	var c := lin(["#7a3a2a", "#2f5a7a", "#5f6b3a", "#8a7a3a", "#5a5f64"][b.rng.randi() % 5]); var a := Vector3(x, 0, z); var h := Vector3(6, 2.6, 2.5); var r := Rect2i(floori(x / C), floori(z / C), 12, 5)
	if not abierto: bloc(b, "ext", a, a + h, c, CHAPA, false, 55); choca(b, a, a + h); tapa(b, 0, r); return
	for q in [[Vector3.ZERO, Vector3(6, 2.6, .1)], [Vector3(0, 0, 2.4), h], [Vector3(5.9, 0, 0), h], [Vector3(0, 2.5, 0), h]]: bloc(b, "ext", a + q[0], a + q[1], c, CHAPA, false); choca(b, a + q[0], a + q[1])
	tapa(b, 0, Rect2i(r.position, Vector2i(12, 1))); tapa(b, 0, Rect2i(r.position + Vector2i(0, 4), Vector2i(12, 1))); _pone(b, "cajon", Vector2(x + 5.2, z + .4), 0.0, .02, 0, {"t": "secreto"}, "galpon"); _suelto(b, "galpon", 2, b.o + a + Vector3(4.2, .1, 1.5), 0)
	if pila: bloc(b, "ext", a + Vector3(0, 2.6, 0), a + h + Vector3(0, 2.6, 0), c * .8, CHAPA, false, 55); choca(b, a + Vector3(0, 2.6, 0), a + h + Vector3(0, 2.6, 0))
func _subte(b: Manzana) -> void: # la plaza de arriba y la estación de abajo: andenes, vías, un tren parado y la cabina de control
	var g := b.rng; var R := Rect2i(2, 4, 100, 60); grilla(b, -1, R, true); var ki := "i-1"; var de := [AZULEJO, lin("#a8a488")]; var pi := lin("#8f8a7c"); var hu := []; b.edif.append({"k": "subte", "r": Rect2(b.o.x + 1, b.o.z + 2, 50, 30), "n0": -1, "n1": 0, "alto": ALTO, "id": b.id()}); tapa(b, -1, Rect2i(3, 5, 98, 58), false)
	for q in [[Rect2i(14, 52, 10, 5), 1], [Rect2i(78, 11, 10, 5), -1]]: # bocas
		var h: Rect2i = q[0]; hu.append(h); escalera(b, ki, h, 0, q[1], -1, lin("#8f8c84")); var y0 := Vector3(h.position.x * C - .1, 0, h.position.y * C - .1); var w := h.size.x * C + .2; var bl := Vector3(h.position.x * C - .1 if q[1] > 0 else h.end.x * C, 0, h.position.y * C)
		for e in [[y0, y0 + Vector3(w, 1, .1)], [y0 + Vector3(0, 0, 2.6), y0 + Vector3(w, 1, 2.7)], [bl, bl + Vector3(.1, 1, 2.5)]]: bloc(b, "ext", e[0], e[1], lin("#3f6a4a"), CHAPA, false); choca(b, e[0], e[1])
		b.carteles.append(["SUBTE", b.o + Vector3((h.end.x if q[1] > 0 else h.position.x) * C, 2.6, (h.position.y + 2.5) * C), PI / 2 * q[1], .9]); tapa(b, 0, h); pon(b, "farol", (h.end.x if q[1] > 0 else h.position.x) * C, 0, (h.position.y - .6) * C, 0, 0)
	b.set_meta("hoyos", hu); var ls := [R]; losa(b, ki, [Rect2i(2, 4, 100, 22), Rect2i(2, 42, 100, 22)], -ALTO, pi, BALDOSA, true); losa(b, ki, [Rect2i(2, 26, 100, 16)], -ALTO - 1.0, lin("#5a564c"), TIERRA, true); tapa(b, -1, Rect2i(2, 26, 100, 16))
	for q in [[0, 4, 2, 102], [0, 63, 2, 102], [1, 2, 4, 64], [1, 101, 4, 64]]: muro(b, q[0], q[1], q[2], q[3], -1, ALTO, [], ki, de)
	for h in hu: ls = resta(ls, h)
	for r in ls: bloc(b, ki, Vector3(r.position.x * C, -.4, r.position.y * C), Vector3(r.end.x * C, -.22, r.end.y * C), lin("#8a8a7c"), PANEL, true, 8, 1.0)
	for z in [13.0, 21.0]: bloc(b, ki, Vector3(1, -ALTO - 1, z - (.1 if z < 15 else 0.0)), Vector3(51, -ALTO, z + (0.0 if z < 15 else .1)), lin("#b0a24a"), HORMIGON, true, 16 if z < 15 else 32); choca(b, Vector3(1, -ALTO - 1, z - .15), Vector3(51, -ALTO, z + .15))
	for x in range(9, 48, 7):
		for z in [10.0, 23.5]: var a := Vector3(x, -ALTO, z); bloc(b, ki, a, a + Vector3(.5, ALTO, .5), lin("#6f7f6a"), AZULEJO, true, 51); choca(b, a, a + Vector3(.5, ALTO, .5)); tapa(b, -1, Rect2i(x * 2, int(z * 2), 1, 1))
	var tr := Vector3(12, -ALTO, 18.2); var ro := lin("#a83a2a") # tren: se entra por el andén de adelante
	for v in 2:
		var a := tr + Vector3(v * 14.5, 0, 0); for q in [[Vector3(0, 0, 0), Vector3(14, 2.7, .1)], [Vector3(0, 0, 2.6), Vector3(3, 2.7, 2.7)], [Vector3(4.5, 0, 2.6), Vector3(9.5, 2.7, 2.7)], [Vector3(11, 0, 2.6), Vector3(14, 2.7, 2.7)], [Vector3(0, 0, .1), Vector3(.1, 2.7, 2.6)], [Vector3(13.9, 0, .1), Vector3(14, 2.7, 2.6)], [Vector3(0, 2.6, 0), Vector3(14, 2.75, 2.7)], [Vector3(0, -.3, 0), Vector3(14, .02, 2.75)]]: bloc(b, ki, a + q[0], a + q[1], ro if q[1].y > 1 else lin("#4a4a44"), CHAPA if q[1].y > 1 else ALFOMBRA, true); choca(b, a + q[0], a + q[1])
		for x in [1.6, 7.0, 12.2]:
			pon(b, "banco", a.x + x, a.y + .02, a.z + .12, 0, -1)
			if g.randf() < .6: _suelto(b, "subte", 1, b.o + a + Vector3(x + .4, .55, .5), -1)
		tapa(b, -1, Rect2i(int(a.x * 2), 36, 28, 6), false); for q in [[0, 6], [9, 19], [22, 28]]: tapa(b, -1, Rect2i(int(a.x * 2) + q[0], 41, q[1] - q[0], 1))
	var c1 := {"r": Rect2i(3, 5, 98, 20), "l": -1, "t": "anden", "pu": []}
	muro(b, 1, 82, 43, 63, -1, ALTO, [[50, 53]], ki, de); muro(b, 1, 20, 5, 25, -1, ALTO, [[12, 15]], ki, de) # cuartos de servicio en las puntas
	var cu := [{"r": Rect2i(83, 43, 18, 20), "l": -1, "t": "oficina", "pu": [[1, 82, 50, 53]]}, {"r": Rect2i(3, 5, 17, 20), "l": -1, "t": "deposito", "pu": [[1, 20, 12, 15]]}]
	for c in cu: _reserva(b, c)
	for c in cu: _amuebla(b, c, "subte", SPEC.cuartel)
	for r in [Rect2i(26, 44, 54, 18), Rect2i(24, 6, 50, 18)]:
		for _i in 9: _pone(b, ["banco", "expendedora", "tacho", "molinete", "boleteria", "cartones", "banco"][g.randi() % 7], Vector2((r.position.x + 1 + g.randf() * (r.size.x - 2)) * C, (r.position.y if r.position.y > 30 else r.position.y) * C + (.1 if g.randf() < .5 else g.randf() * 7)), 0.0, -ALTO, -1, c1, "subte")
	for x in range(6, 50, 6):
		for z in [8.0, 26.0]:
			var p := pon(b, "fluor", x, -.42, z, 0, -1)
			if g.randf() < .3: b.luces.append([p.p + Vector3(0, -.4, 0), Color(.8, .95, .8) if g.randf() < .6 else Color(1, .25, .12), .9, -1])
	for r in [Rect2i(26, 44, 54, 18), Rect2i(24, 6, 60, 18), Rect2i(83, 43, 18, 20), Rect2i(3, 5, 17, 20), Rect2i(26, 44, 54, 18)]: b.nidos.append({"id": b.id(), "k": ["palido", "reptil", "bug", "palido"][g.randi() % 4], "p": _libre_en(b, r, -1), "l": -1})
	var p := _libre_en(b, cu[0].r, -1); pon(b, "mesita", p.x - b.o.x, p.y, p.z - b.o.z, 0, -1); b.botin.append({"id": "mis.subte", "d": {"mis": "subte"}, "p": p + Vector3(0, .54, .22), "l": -1}); b.luces.append([p + Vector3(0, 1.8, .4), Color(1, .85, .5), 1.0, -1]); _verde(b, Rect2i(26, 6, 48, 60), 14); _verde(b, Rect2i(4, 6, 90, 40), 8)

# ---------- en juego: manzanas que aparecen y desaparecen alrededor de los jugadores ----------
var raiz: Node3D; var mats := {}; var _forma := {}; var cerca := []; var adentro = null; var piso_ := 0; var techo := 0.0; var _pp := Vector3.INF; var lotes := {}; var luces := []; var _hilo := -1; var _haciendo = null; var fuente: Font; var rotulos := []
func montar(padre: Node3D, mat_ciudad: Material, mat_cosas: Material, mallas: Dictionary, f: Font) -> void:
	raiz = Node3D.new(); raiz.add_to_group("ciudad"); padre.add_child(raiz); mats = {"c": mat_ciudad, "m": mat_cosas}; fuente = f
	for k in mallas:
		if k.begins_with("c_"): lotes[k.substr(2)] = Lote.new(raiz, mallas[k], mat_cosas)
	for k in [] if mallas.is_empty() else ["r_cama", "r_sofa", "r_alfombra", "r_mesa", "r_cocina", "r_radio", "r_repisa", "r_plantas", "f_tiro", "f_latas", "f_maquina", "f_premios", "b_guirnalda"]: lotes["*" + k] = Lote.new(raiz, mallas[k], mat_cosas)
func desmontar() -> void:
	if _hilo >= 0: WorkerThreadPool.wait_for_task_completion(_hilo); _hilo = -1; _haciendo = null
	for v in M.keys(): _borra(v)
	for k in lotes: lotes[k].mi.queue_free()
	lotes = {}; raiz.queue_free()
func pide(v: Vector2i) -> void: # arma una manzana ya mismo
	if not M.has(v): var b := Manzana.new(); b.i = v.x; b.j = v.y; armar(b); _nace(b)
func trae(puntos: Array, ya := false) -> void: # puntos: dónde están los jugadores
	if _haciendo != null and (ya or WorkerThreadPool.is_task_completed(_hilo)): WorkerThreadPool.wait_for_task_completion(_hilo); _nace(_haciendo); _haciendo = null; _hilo = -1
	var q := {}
	for p in puntos:
		for x in [-34.0, 0.0, 34.0]:
			for z in [-30.0, 0.0, 30.0]: var v := bloque(p.x + x, p.z + z); q[v] = minf(q.get(v, 1e9), absf(x) + absf(z))
	for v in M.keys():
		if not q.has(v) and not puntos.any(func(p): return Vector2(p.x - origen(v).x - 26, p.z - origen(v).z - 18).length() < 95): _borra(v)
	if _haciendo != null: return
	var l: Array = q.keys().filter(func(v): return not M.has(v)); l.sort_custom(func(a, b): return q[a] < q[b])
	for v in l:
		if ya: pide(v)
		else: var b := Manzana.new(); b.i = v.x; b.j = v.y; _haciendo = b; _hilo = WorkerThreadPool.add_task(armar.bind(b)); return
func _nace(b: Manzana) -> void:
	var v := Vector2i(b.i, b.j); M[v] = b; b.nodo = Node3D.new(); raiz.add_child(b.nodo); var X: Dictionary = s.pa.X.ciu
	if mats.c == null: b.buf = {} # sin gráficos: solo las cuentas
	for k in b.buf: var m := MeshInstance3D.new(); m.mesh = b.buf[k].malla(); m.material_override = mats.c; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.nodo.add_child(m); b.mallas[k] = m; m.visible = k == "ext"
	b.buf = {}; b.cuerpo = StaticBody3D.new(); b.cuerpo.collision_layer = 1; b.cuerpo.collision_mask = 0; var rid := b.cuerpo.get_rid()
	for q in b.solidos: PhysicsServer3D.body_add_shape(rid, forma(q[1] - q[0]), Transform3D(Basis.IDENTITY, (q[0] + q[1]) / 2))
	for q in b.rampas: PhysicsServer3D.body_add_shape(rid, forma(q[1]), q[0])
	b.solidos = []; b.nodo.add_child(b.cuerpo); var mu := StaticBody3D.new(); mu.collision_layer = 16; mu.collision_mask = 0
	for q in b.trastos: PhysicsServer3D.body_add_shape(mu.get_rid(), forma(q[1] - q[0]), Transform3D(Basis.IDENTITY, (q[0] + q[1]) / 2))
	b.trastos = []; b.nodo.add_child(mu)
	for c in b.carteles: var l := Label3D.new(); l.text = c[0]; l.font = fuente; l.font_size = 64; l.pixel_size = .0075 * c[3]; l.outline_size = 10; l.modulate = Color("#d8c9a0"); l.outline_modulate = Color("#2a1a12"); l.position = c[1] + Vector3(0, 0, .05).rotated(Vector3.UP, c[2]); l.rotation.y = c[2]; l.visibility_range_end = 55; b.nodo.add_child(l)
	for q in b.secretos: _tapa_secreto(b, q, X.abi.has(q.id))
	for n in b.nidos:
		if not s.remoto and not X.mue.has(n.id) and (n.id != "patrona" or (s.pa.flag("huyo") and s.pa.X.fin == "")): nace_enemigo(n.k, n.p, n.l, n.id)
	b.nidos = []; _pp = Vector3.INF; s.emit("manzana", v)
func _borra(v: Vector2i) -> void:
	if not M.has(v): return
	M[v].nodo.queue_free(); M.erase(v); _pp = Vector3.INF; s.emit("manzana_fuera", v)
	if not s.remoto: foes = foes.filter(func(f): return bloque(f.x, f.z) != v)
func forma(t: Vector3) -> RID:
	t = (t.abs() / .02).round() * .02; var k := Vector3i(t * 100)
	if not _forma.has(k): var c := BoxShape3D.new(); c.size = t.max(Vector3.ONE * .02); c.margin = .01; _forma[k] = c
	return _forma[k].get_rid()
func _tapa_secreto(b: Manzana, q: Dictionary, abierto: bool) -> void: # una pared floja, un poco más clara y con marcas en el piso
	var h: Array = q.h; var y: float = q.l * ALTO; var w: float = (h[1] + .5) * C; var a := Vector3(h[2] * C, y, w - .08) if h[0] == 0 else Vector3(w - .08, y, h[2] * C); var c := Vector3(h[3] * C, y + 2.25, w + .08) if h[0] == 0 else Vector3(w + .08, y + 2.25, h[3] * C); q.p = b.o + (a + c) / 2; q.t = c - a; q.ej = h[0]; q.ab = 1.0 if abierto else 0.0
	var g := b.G[q.l] as AStarGrid2D; g.fill_solid_region(Rect2i(h[2], h[1], h[3] - h[2], 1) if h[0] == 0 else Rect2i(h[1], h[2], 1, h[3] - h[2]), not abierto)
	if abierto: return
	var u := Buf.new(); b.buf = {"s": u}; var o := b.o; b.o = Vector3.ZERO; bloc(b, "s", (a - c) / 2, (c - a) / 2, q.de[1] * 1.18, q.de[0], true); b.o = o; b.buf = {}; var m := MeshInstance3D.new(); m.mesh = u.malla(); m.material_override = mats.c; m.position = q.p; b.nodo.add_child(m); q.m = m; var st := StaticBody3D.new(); st.collision_mask = 0; PhysicsServer3D.body_add_shape(st.get_rid(), forma(q.t), Transform3D.IDENTITY); m.add_child(st)
func empuja_secreto(q: Dictionary, dt: float) -> bool: # se corre de costado al empujarla
	if q.ab >= 1: return false
	q.ab = minf(1, q.ab + dt / 1.6); q.m.position = q.p + (Vector3.RIGHT if q.ej == 0 else Vector3.BACK) * q.ab * 1.45
	if q.ab < 1: return false
	s.pa.X.ciu.abi[q.id] = 1; abre_secreto(q); return true
func abre_secreto(q: Dictionary) -> void:
	for v in M:
		if M[v].secretos.has(q): var h: Array = q.h; (M[v].G[q.l] as AStarGrid2D).fill_solid_region(Rect2i(h[2], h[1], h[3] - h[2], 1) if h[0] == 0 else Rect2i(h[1], h[2], 1, h[3] - h[2]), false)

func en_edificio(p: Vector3) -> Variant: # [edificio, piso] o null
	var b = M.get(bloque(p.x, p.z))
	if b == null: return null
	var l := nivel(p.y)
	for e in b.edif:
		if e.r.has_point(Vector2(p.x, p.z)) and l >= e.n0 and (l < e.n1 or (e.n1 == 0 and l < 0)): return [e, l]
	return null
func mira(ojo: Vector3, pies: float) -> void: # qué se dibuja: el interior del edificio en el que estás y las cosas de cerca
	piso_ = nivel(pies); adentro = en_edificio(Vector3(ojo.x, pies, ojo.z))
	if ojo.distance_to(_pp) < 2.5: return
	_pp = ojo; var P := Vector2(ojo.x, ojo.z)
	for v in M:
		var b: Manzana = M[v]
		for k in b.mallas:
			if k == "ext": continue
			var l := int(k.substr(1)); var c: bool = b.edif.any(func(e): return e.r.grow(9.0 if adentro == null else 3.0).has_point(P)); b.mallas[k].visible = c and (absi(l - piso_) <= 1 if adentro != null else l == 0 or (l == -1 and b.tipo in ["subte", "casa"]))
	for k in lotes: lotes[k].begin()
	luces = []
	for v in M:
		var b: Manzana = M[v]
		if absf(b.o.x + 33 - P.x) > 75 or absf(b.o.z + 25 - P.y) > 68: continue
		for p in b.props:
			var d := Vector2(p.p.x, p.p.z).distance_to(P); var den: bool = p.p.y > .02 or p.l != 0
			if d < (24.0 if den else 62.0) and (absi(p.l - piso_) <= 1): lotes[p.n].buf.append_array(p.f)
		for q in b.luces:
			if q[3] == piso_ and Vector2(q[0].x, q[0].z).distance_to(P) < 26: luces.append(q)
	for k in lotes: lotes[k].end()
	luces.sort_custom(func(a, b): return a[0].distance_squared_to(ojo) < b[0].distance_squared_to(ojo))

# ---------- caminos y enemigos ----------
func libre(x: float, z: float, l := 0) -> bool:
	var v := bloque(x, z)
	if not M.has(v) or not M[v].G.has(l): return false
	var g: AStarGrid2D = M[v].G[l]; var c := Vector2i(floori((x - origen(v).x) / C), floori((z - origen(v).z) / C)); return g.is_in_boundsv(c) and not g.is_point_solid(c)
func ve(a: Vector2, b: Vector2, l: int) -> bool:
	var n := ceili(a.distance_to(b) / .4)
	for i in range(1, n):
		var p := a.lerp(b, i / float(n))
		if not libre(p.x, p.y, l): return false
	return true
func camino(a: Vector2, b: Vector2, l: int) -> Array: # dentro de la manzana por la grilla; hacia afuera, derecho
	var v := bloque(a.x, a.y)
	if not M.has(v) or not M[v].G.has(l): return []
	var g: AStarGrid2D = M[v].G[l]; var o := origen(v); var i := Vector2i(floori((a.x - o.x) / C), floori((a.y - o.z) / C)); var j := Vector2i(floori((b.x - o.x) / C), floori((b.y - o.z) / C)).clamp(g.region.position, g.region.end - Vector2i.ONE)
	if not g.is_in_boundsv(i): return []
	return Array(g.get_id_path(i, j, true)).map(func(c): return Vector2(o.x + (c.x + .5) * C, o.z + (c.y + .5) * C))
func nace_enemigo(kind: String, p: Vector3, l: int, id := "") -> Dictionary:
	var N: int = s.S.lvl; var boss := kind == "boss"; var g: RandomNumberGenerator = s._rng; var v := bloque(p.x, p.z); var le := v.length(); var hp: float = 1.0 if kind == "bug" else (((14 + N / 2) * 1.6 if boss else {"palido": 2.6, "reptil": 2.2}.get(kind, 3.0) + N / 14.0 + le * .5) * s.pa.vi.k_hp())
	foes.append({"id": s.nid(), "exp": 1, "seed": g.randi() % 900000, "kind": kind, "x": p.x, "z": p.z, "y": p.y, "l": l, "ang": g.randf() * TAU, "hp": hp, "max": hp, "st": "vaga", "t": 0.0, "hurt": 0.0, "gone": false, "work": false, "mov": false, "loot": [], "cut": 0, "pz": {}, "caida": 0.0, "hunde": 0.0, "golpe": 0.0, "aim": false, "tira": boss or (kind == "raider" and g.randf() < .55), "to": null, "cam": [], "rec": g.randf(), "sv": 0.0, "ult": Vector2.ZERO, "nido": id}); var f: Dictionary = foes[-1]
	if boss: f.j = "patrona" if id == "patrona" else ["caldera", "martillo", "enjambre"][g.randi() % 3]; f.tira = f.j == "patrona"
	return f
func tick(dt: float, js: Array) -> void: # js: jugadores {id, p: Vector3 de los pies, ag, ruido}
	for f in foes:
		var c = null; var cd := 1e9
		for q in js: var d: float = Vector2(q.p.x - f.x, q.p.z - f.z).length() + absf(q.p.y - f.y) * 2; if d < cd: cd = d; c = q
		if c != null and (cd < 34 or f.st in ["down", "caza"]): _paso(f, c, js, dt)
	if foes.any(func(f): return f.gone):
		for f in foes:
			if f.gone and f.nido: s.pa.X.ciu.mue[f.nido] = 1
		foes = foes.filter(func(f): return not f.gone)
func _paso(f: Dictionary, u: Dictionary, js: Array, dt: float) -> void:
	f.t -= dt; f.hurt = maxf(0, f.hurt - dt); f.golpe = maxf(0, f.golpe - dt * 2.5); f.mov = false; f.rec -= dt
	if s.cae(f, dt) or f.has("_ag"): return
	var p := Vector2(f.x, f.z); var ob := Vector2(u.p.x, u.p.z); var mismo: bool = absf(u.p.y - f.y) < 1.4; var d := p.distance_to(ob); var bug: bool = f.kind == "bug"; var rep: bool = f.kind == "reptil"; var g: RandomNumberGenerator = s._rng; var l: int = f.l
	if f.has("esc"): # en la escalera
		var e: Dictionary = f.esc; e.t += dt * 1.5 / e.L; var q: Vector3 = e.a.lerp(e.b, minf(1, e.t)); f.x = q.x; f.y = q.y; f.z = q.z; f.mov = true; f.ang = atan2(e.b.x - e.a.x, e.b.z - e.a.z)
		if e.t >= 1: f.l = e.l; f.erase("esc")
		return
	if f.st == "vaga":
		if f.rec <= 0:
			f.rec = .35 + g.randf() * .3; var de := Vector2(sin(f.ang), cos(f.ang)).dot((ob - p).normalized()); var alc := (2.2 if de < -.2 else 13.0) * (.5 if u.ag else 1.0)
			var oyo: bool = js.any(func(q): return q.ruido and Vector2(q.p.x, q.p.z).distance_to(p) < 24 and absf(q.p.y - f.y) < 4)
			if (mismo and d < (alc if ve(p, ob, l) else (1.0 if u.ag else 2.4))) or f.hurt > 0: f.st = "caza"; f.sv = 0.0; f.ult = ob; s.emit("ruge", f); return
			if oyo: f.dis = 8.0; f.ult = ob; f.cam = []
			if f.get("dis", 0.0) <= 0 and g.randf() < .14: var q := p + Vector2(g.randf() - .5, g.randf() - .5) * 7; f.to = q if libre(q.x, q.y, l) and ve(p, q, l) else null
		if f.get("dis", 0.0) > 0: f.dis -= dt; _sigue(f, f.ult, 1.0, dt)
		elif f.to != null: _anda(f, f.to, .45, dt)
		return
	var veo: bool = mismo and ve(p, ob, l)
	if veo: f.sv = 0.0; f.ult = ob
	else:
		f.sv += dt
		if f.sv > (9 if not mismo else 6) and d > 3.5 or d > 48: f.st = "vaga"; f.to = null; f.cam = []; s.emit("perdido", f); return
	var cojo: float = .38 if f.get("cojo", false) else 1.0; var ataca := .85 if bug else 1.15; f._cp = f.get("_cp", 0.0) - dt
	if not mismo: # busca la escalera que lo acerque
		var m = null; var md := 1e9; var b = M.get(bloque(f.x, f.z)); var sube: bool = u.p.y > f.y
		if b != null:
			for e in b.esc:
				if (e.l == l) if sube else (e.l == l - 1): var q: Vector3 = e.a if sube else e.b; var k := Vector2(q.x, q.z).distance_to(p); if k < md: md = k; m = e
		if m == null: return
		var a: Vector3 = m.a if sube else m.b; var z: Vector3 = m.b if sube else m.a
		if md < .7: f.esc = {"a": Vector3(f.x, f.y, f.z), "b": z, "t": 0.0, "L": a.distance_to(z), "l": l + (1 if sube else -1)}; return
		_sigue(f, Vector2(a.x, a.z), 2.0 * cojo, dt); return
	if f.tira and d < 14 and d > 2 and not f.cut & 68 and veo and f.get("_cree", 0.0) <= Time.get_ticks_msec() / 1000.0: # se planta y dispara
		f.aim = true; f.ang = lerp_angle(f.ang, atan2(ob.x - f.x, ob.y - f.z), minf(1, dt * 6))
		if f._cp <= 0: f._cp = 1.9 + g.randf(); f.golpe = 1.0; s.emit("balazo", {"a": Vector3(f.x, f.y + 1.35, f.z), "d": 9 if f.kind == "boss" else 6, "q": u.id})
		return
	f.aim = false
	if d < ataca:
		f.ang = lerp_angle(f.ang, atan2(ob.x - f.x, ob.y - f.z), minf(1, dt * 8))
		if f._cp <= 0 and not (f.cut & 6 == 6 and not bug): f._cp = 1.25; f.golpe = 1.0; s.pa.golpea({"bug": 4.0, "palido": 10.0, "reptil": 12.0, "boss": 15.0}.get(f.kind, 8.0), u.id)
		return
	var vel := {"bug": 2.2, "palido": 1.3, "reptil": 3.1, "boss": 1.5}.get(f.kind, 1.8) as float
	if f.kind == "palido":
		vel = 2.9 if f.get("furia", 0.0) > 0 else 1.05; f.furia = f.get("furia", 0.0) - dt
		if f.furia < -4.5: f.furia = 1.4; s.emit("ruge", f) # camina, se frena y de golpe corre
	elif rep and d < 5.5: vel = 4.6 # el salto final
	vel *= cojo * (.35 if f.hurt > 0 else 1.0)
	if veo: _anda(f, ob, vel, dt)
	else: _sigue(f, f.ult, vel, dt)
	for o in foes: # que no se encimen
		if not is_same(o, f) and o.st != "down" and o.l == l:
			var w := Vector2(f.x - o.x, f.z - o.z); var L := w.length()
			if L < .55 and L > .001:
				w *= (.55 - L) / L * .5
				if libre(f.x + w.x, f.z + w.y, l): f.x += w.x; f.z += w.y
func _sigue(f: Dictionary, a: Vector2, v: float, dt: float) -> void:
	if f.get("rc", 0.0) <= 0 or f.cam.is_empty(): f.rc = .7; f.cam = camino(Vector2(f.x, f.z), a, f.l)
	f.rc -= dt; var p := Vector2(f.x, f.z)
	while f.cam.size() and p.distance_to(f.cam[0]) < .35: f.cam.pop_front()
	if f.cam.size(): _anda(f, f.cam[0], v, dt)
	elif ve(p, a, f.l): _anda(f, a, v, dt)
func _anda(f: Dictionary, a: Vector2, v: float, dt: float) -> void:
	var d := a - Vector2(f.x, f.z); var L := d.length()
	if L < .06: f.to = null; return
	d *= minf(v * dt, L) / L
	if libre(f.x + d.x, f.z + d.y, f.l) or not libre(f.x, f.z, f.l): f.x += d.x; f.z += d.y
	elif libre(f.x + d.x, f.z, f.l): f.x += d.x
	elif libre(f.x, f.z + d.y, f.l): f.z += d.y
	else: f.to = null; f.cam = []; return
	f.ang = lerp_angle(f.ang, atan2(d.x, d.y), minf(1, dt * 9)); f.mov = true
	f.y = f.l * ALTO
func distrae(p: Vector3) -> int:
	var n := 0
	for f in foes:
		if f.st in ["vaga", "caza"] and (f.st == "vaga" or f.sv > .6) and Vector2(f.x, f.z).distance_to(Vector2(p.x, p.z)) < 14 and absf(f.y - p.y) < 2: f.st = "vaga"; f.dis = 7.0; f.ult = Vector2(p.x, p.z); f.cam = []; n += 1
	return n
func espalda(f: Dictionary, yo: Vector3) -> bool: return f.st == "vaga" and Vector2(sin(f.ang), cos(f.ang)).dot((Vector2(yo.x - f.x, yo.z - f.z)).normalized()) < .1
