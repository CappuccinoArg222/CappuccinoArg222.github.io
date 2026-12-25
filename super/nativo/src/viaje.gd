extends RefCounted
## El sueño: un pasillo que no termina, un teléfono y sombras que miran. Es lo único que no está en la ciudad. Sin gráficos: mundo.gd dibuja "piezas".
const M := 3.0; const C := .5; const VEC := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]; const TINTE := [Color(.6, .5, .75), Color(.5, .45, .6), Color(.7, .3, 1.0)]; const REPISAS := 12
var s; var k := "pesadilla"; var G := AStarGrid2D.new(); var mods := {}; var piezas := {}; var cofres := []; var foes := []; var luces := []; var salida := Vector3.ZERO; var yo := Vector2.ZERO; var t := 0.0; var agach := false; var paz := false; var vecinos := []
func _init(sim, _lugar := "") -> void: s = sim; _pesadilla()
func azar() -> float: return s.rnd()
func uno(a: Array) -> Variant: return a[mini(a.size() - 1, int(azar() * a.size()))]
func pon(n: String, x: float, y: float, z: float, r := 0.0, c := Color.WHITE, e := Vector3.ONE) -> void:
	if not piezas.has(n): piezas[n] = []
	piezas[n].append([Transform3D(Basis(Vector3.UP, r) * Basis.from_scale(e), Vector3(x, y, z)), c])
static func cel(x: float, z: float) -> Vector2i: return Vector2i(floori(x / C), floori(z / C))
static func pto(c: Vector2i) -> Vector2: return Vector2((c.x + .5) * C, (c.y + .5) * C)
func libre(x: float, z: float) -> bool: var c := cel(x, z); return G.is_in_boundsv(c) and not G.is_point_solid(c)
func ve(a: Vector2, b: Vector2) -> bool: # nada tapa la vista
	var n := ceili(a.distance_to(b) / .25)
	for i in range(1, n):
		var p := a.lerp(b, i / float(n))
		if not libre(p.x, p.y): return false
	return true
func _grilla() -> void:
	var a := Vector2i(999, 999); var b := -a
	for m in mods: a = a.min(m); b = b.max(m)
	G.region = Rect2i(a.x * 6 - 4, a.y * 6 - 4, (b.x - a.x + 1) * 6 + 8, (b.y - a.y + 1) * 6 + 8); G.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; G.update(); G.fill_solid_region(G.region, true)
func _cierra(m: Vector2i, d: Vector2i, puerta: bool) -> void: # borde con pared: esa fila de celdas no se pisa, salvo la puerta
	for i in 6:
		if puerta and i in [2, 3]: continue
		G.set_point_solid(m * 6 + (Vector2i(5 if d.x > 0 else 0, i) if d.x else Vector2i(i, 5 if d.y > 0 else 0)), true)
func _paredes(T: Array, piso: String) -> void: # un salón abierto: paredes solo en el borde
	_grilla()
	for m in mods:
		G.fill_solid_region(Rect2i(m * 6, Vector2i(6, 6)), false); var c := Vector3((m.x + .5) * M, 0, (m.y + .5) * M); pon(piso, c.x, 0, c.z, 0, T[1]); pon("k_techo", c.x, 2.9, c.z, 0, T[1])
		for d in VEC:
			if not mods.has(m + d): _cierra(m, d, false); var w := c + Vector3(d.x, 0, d.y) * M / 2; pon("k_pared2", w.x, 0, w.z, atan2(-d.x, -d.y), T[0])
func _pesadilla() -> void: # un pasillo que no termina, un teléfono y sombras que miran
	for z in 8: mods[Vector2i(0, -z)] = z
	_paredes(TINTE, "k_piso"); salida = Vector3(1.5, 0, 2.86); pon("k_salida", 1.5, 0, 2.86, PI)
	for z in range(1, 7):
		for e in [-1, 1]:
			pon("mueble.gondola", 1.5 + e * 1.12, 0, -z * M + 1.5, -e * PI / 2, Color(.55, .45, .75), Vector3(1.3, 1.0 + z * .09, 1.0))
			for i in 6: G.set_point_solid(Vector2i(0 if e < 0 else 5, -z * 6 + i), true); G.set_point_solid(Vector2i(1 if e < 0 else 4, -z * 6 + i), true)
		if z % 2:
			_enemigo("palido", 1.4 + (z % 4) * .1, -z * M + .4)
	pon("k_mesa", 1.5, 0, -20.0); G.fill_solid_region(Rect2i(2, -41, 2, 2), true); cofres.append({"id": s.nid(), "n": "tel", "x": 1.5, "z": -20.0, "px": 1.5, "pz": -19.0, "a": 0.0, "h": 1.3, "ab": 0.0, "bot": {}})
	luces = [[Vector3(1.5, 1.7, -19.6), Color(1, .2, .2), 2.2], [Vector3(1.5, 2.5, -3), Color(.5, .3, 1), .9], [Vector3(1.5, 2.5, -9), Color(.4, .3, 1), .8], [Vector3(1.5, 2.5, -15), Color(.8, .25, .7), .8]]
func _centro(m: Vector2i) -> Variant:
	for c in [Vector2i(2, 2), Vector2i(3, 3), Vector2i(2, 3), Vector2i(3, 2), Vector2i(1, 3), Vector2i(4, 2), Vector2i(3, 1), Vector2i(2, 4), Vector2i(1, 1), Vector2i(4, 4)]:
		if not G.is_point_solid(m * 6 + c): return m * 6 + c
	return null
func _enemigo(kind: String, x: float, z: float) -> Dictionary: # las sombras: solo miran, y se deshacen de cerca
	foes.append({"id": s.nid(), "exp": 1, "seed": int(azar() * 900000), "kind": kind, "x": x, "z": z, "ang": 0.0, "hp": 9.0, "max": 9.0, "st": "vaga", "t": 0.0, "hurt": 0.0, "gone": false, "work": false, "mov": false, "loot": [], "cut": 0, "golpe": 0.0, "aim": false, "sombra": 1}); return foes[-1]
static func repisa(i: int) -> Vector3: return Vector3(3.36 + (i % 6) * .456, .93 + (i / 6) * .52, -2.74)
func tick(dt: float) -> void:
	t += dt
	for f in foes: f.ang = lerp_angle(f.ang, atan2(yo.x - f.x, yo.y - f.z), minf(1, dt * 2)); if Vector2(f.x, f.z).distance_to(yo) < 2.3: f.gone = true; s.emit("sombra", f)
	foes = foes.filter(func(f): return not f.gone)
func abre(c: Dictionary, dt: float) -> bool: # atender el teléfono
	if c.ab >= 1: return false
	c.ab += dt / .6
	if c.ab >= 1: s.emit("despierta"); return true
	return false
