extends RefCounted
## Reglas del juego, sin gráficos. Port de super/src/sim.js. Las claves que empiezan con "_" son de la sesión y no se guardan.
## Los diccionarios se comparan siempre con is_same(): "==" en Godot compara todo el contenido.
const Datos := preload("res://src/datos.gd")
const Paramo := preload("res://src/paramo.gd")
const OPEN := 480; const CLOSE := 1260; const DAY := 600.0
const C := .5; const X0 := -8.0; const Z0 := -22.0; const NX := 64; const NZ := 56; const N := NX * NZ
const DOOR := [3.0, 5.0]; const GATE := [-3.5, -2.0]; const DEPX := -5.0; const MAXC := 34; const LEJOS := 65535
const DIRS := [[1, 0, 5], [-1, 0, 5], [0, 1, 5], [0, -1, 5], [1, 1, 7], [1, -1, 7], [-1, 1, 7], [-1, -1, 7]]
const VA := {"seco": "góndola", "frio": "heladera", "congelado": "freezer", "fresco": "exhibidor de frescos"}
var S: Dictionary; var ev := []; var cust := []; var foes := []; var raid = null; var spawnT := 2.0
var R := PackedByteArray(); var B := PackedByteArray(); var NB := PackedInt32Array(); var F := {}; var nuevos := 0; var obra := 0; var amb := 0; var RE := PackedByteArray(); var _rng := RandomNumberGenerator.new(); var pa: Paramo; var gore := true; var remoto := false; var idb := 0; var otros := [] # copia de la partida de otro; otros: compañeros en el mismo lugar {id, p, ag}

func _init(save = null, seed_ := -1) -> void:
	if seed_ >= 0: _rng.seed = seed_
	else: _rng.randomize()
	if save != null:
		S = save; S.cos = S.get("cos", []).filter(func(e): return not e.d.has("box"))
		for b in S.boxes:
			if b.at != "f" and b.at != "r": floorBox(b)
		pa = Paramo.new(self); pa.agendar()
	else:
		S = {"v": 1, "cos": [], "id": 100, "day": 1, "t": float(OPEN), "phase": "pre", "money": 35000, "xp": 0.0, "lvl": 1, "rep": 50.0, "lic": ["basico"], "exp": 0, "dep": 0, "furn": [], "boxes": [], "price": {}, "mk": {}, "staff": [], "upg": {}, "loans": [], "goals": [], "st": {}, "today": {}, "hist": [], "dirt": [], "wall": 0, "floor": 0, "event": null, "tut": 0, "tutd": 0, "orders": [], "truck": [], "won": false, "raidAt": 0, "raidBoss": false}
		pa = Paramo.new(self)
		for p in Datos.PROD: S.mk[p.id] = 1.0; S.price[p.id] = market(p)
		add("caja", 6.5, -2, 3); add("gondola", 1, -7.75, 0); add("gondola", 3, -7.75, 0); add("gondola", .25, -4, 1)
		for p in ["fideos", "arroz", "yerba", "aceite"]: dropBox(p, Datos.BY[p].box)
		newDay(true)
	layoutChanged()

static func limpio(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k in v:
			var n := str(k) # "f._q = x" guarda la clave como StringName, no como String
			if not n.begins_with("_"): o[n] = limpio(v[k])
		return o
	if v is Array: return v.map(limpio)
	return v
func guardar() -> Dictionary: return limpio(S)
static func ix(a: Array, o: Variant) -> int:
	for i in a.size():
		if is_same(a[i], o): return i
	return -1
static func sacar(a: Array, o: Variant) -> void:
	var i := ix(a, o)
	if i >= 0: a.remove_at(i)

func rnd() -> float: return _rng.randf()
func emit(k: String, d: Variant = null) -> void: ev.append([k, d])
func stat(k: String, n := 1) -> void: S.st[k] = S.st.get(k, 0) + n; S.today[k] = S.today.get(k, 0) + n
func dim() -> Vector2i: return Datos.size(S.exp)
func ambience() -> int: return amb
func products() -> Array: return Datos.PROD.filter(func(p): return S.lic.has(p.lic) or (pa and pa.vi and pa.vi.vende(p)))
func fuera_de(f: Dictionary) -> bool: return f.st == "down" or f.kind == "bug" # no cuenta como asaltante
func upg(k: String) -> int: return S.upg.get(k, 0)
func regs() -> Array: return S.furn.filter(func(f): return Datos.FURN[f.k].get("reg", false))
func auto(r: Dictionary) -> bool: return Datos.FURN[r.k].get("auto", false)
func furn(id: Variant) -> Variant:
	for f in S.furn:
		if f.id == id: return f
	return null

# ---------- precios ----------
func market(p: Dictionary) -> int: return roundi(p.cost * 1.72 * (.5 + .5 * S.mk[p.id]) / 5.0) * 5
func cost(p: Dictionary) -> int: return roundi(p.cost * S.mk[p.id] * (S.event.get("cost", 1) if S.event else 1) * (1 - .02 * upg("mayorista")) * pa.k_cost())
func want(p: Dictionary) -> float: return 1 / (1 + exp((S.price[p.id] / float(market(p)) - 1.26) * 15))
func setPrice(id: String, v: float) -> void: S.price[id] = clampi(roundi(v / 5.0) * 5, 5, 999995); emit("tags")

# ---------- grilla y caminos ----------
static func cx(x: float) -> int: return floori((x - X0) / C)
static func cz(z: float) -> int: return floori((z - Z0) / C)
static func wx(i: int) -> float: return X0 + (i % NX + .5) * C
static func wz(i: int) -> float: return Z0 + (i / NX + .5) * C
static func cel(x: float, z: float) -> int: return clampi(cz(z), 0, NZ - 1) * NX + clampi(cx(x), 0, NX - 1)
static func rot(f: Dictionary, x: float, z: float) -> Vector2:
	match int(f.r) % 4:
		0: return Vector2(f.x + x, f.z + z)
		1: return Vector2(f.x + z, f.z - x)
		2: return Vector2(f.x - x, f.z - z)
	return Vector2(f.x - z, f.z + x)
static func dims(f: Dictionary) -> Vector2i:
	var d: Dictionary = Datos.FURN[f.k]
	return Vector2i(d.d, d.w) if f.r % 2 else Vector2i(d.w, d.d)
static func snap(k: String, r: int, x: float, z: float) -> Vector2:
	var d := dims({"k": k, "r": r}); return Vector2((floorf(x / C - d.x / 2.0 + .5) + d.x / 2.0) * C, (floorf(z / C - d.y / 2.0 + .5) + d.y / 2.0) * C)
func region(i: int) -> int:
	var x := wx(i); var z := wz(i); var q := dim()
	if z > 0 and z < 3.6: return 3
	if z < 0 and z > -q.y and x > 0 and x < q.x: return 1
	if S.dep and x < 0 and x > DEPX and z < 0 and z > -Datos.DEPO[S.dep - 1].d: return 2
	return 0
func layoutChanged() -> void:
	R.resize(N); B.resize(N); B.fill(0); F = {}; obra += 1
	for i in N: R[i] = region(i)
	amb = 0
	for f in S.furn:
		f._stand = {}; amb = mini(60, amb + Datos.FURN[f.k].get("deco", 0))
		for i in cells(f): B[i] = 1
	NB.resize(N * 8); NB.fill(-1)
	for i in N:
		if R[i] and not B[i]:
			for k in 8:
				var j := vecino(i, k)
				if j >= 0: NB[i * 8 + k] = j
	RE = flood(B); emit("layout")
func cells(f: Dictionary) -> PackedInt32Array:
	var d := dims(f); var a := roundi((f.x - X0) / C - d.x / 2.0); var b := roundi((f.z - Z0) / C - d.y / 2.0); var o := PackedInt32Array()
	for i in d.x:
		for j in d.y: o.append((b + j) * NX + a + i)
	return o
func walk(x: float, z: float) -> bool:
	var a := cx(x); var b := cz(z)
	if a < 0 or b < 0 or a >= NX or b >= NZ: return false
	var i := b * NX + a; return R[i] > 0 and not B[i]
func link(a: int, b: int, Q := B) -> bool: # paredes finas con puertas
	if a < 0 or b < 0 or a >= N or b >= N: return false
	var p := R[a]; var q := R[b]
	if not p or not q or Q[a] or Q[b]: return false
	if p == q: return true
	var s := p + q
	if s == 4 and p != 2: return wx(a) > DOOR[0] and wx(a) < DOOR[1] and a % NX == b % NX
	if s == 3: return wz(a) > GATE[0] and wz(a) < GATE[1] and a / NX == b / NX
	return false
func vecino(i: int, k: int) -> int:
	var d: Array = DIRS[k]; var x: int = i % NX + d[0]; var z: int = i / NX + d[1]
	if x < 0 or z < 0 or x >= NX or z >= NZ: return -1
	var j := z * NX + x
	if d[0] and d[1]: return j if R[i] == R[j] and link(i, i + d[0]) and link(i, i + d[1] * NX) and link(i + d[0], j) else -1
	return j if link(i, j) else -1
func flood(Q: PackedByteArray) -> PackedByteArray: # todo lo alcanzable a pie desde la vereda
	var o := PackedByteArray(); o.resize(N); var s := cel(4, 1.6); var q := PackedInt32Array([s]); o[s] = 1; var h := 0
	while h < q.size():
		var i := q[h]; h += 1
		for j in [i + 1, i - 1, i + NX, i - NX]:
			if j >= 0 and j < N and not o[j] and link(i, j, Q): o[j] = 1; q.append(j)
	return o
func field(t: int) -> PackedInt32Array: # distancias desde todas las celdas hasta t
	if F.has(t): return F[t]
	nuevos += 1
	var f := PackedInt32Array(); f.resize(N); f.fill(LEJOS); f[t] = 0; var q := {0: [t]}; var d := 0; var top := 0
	while d <= top:
		if q.has(d):
			for i in q[d]:
				if f[i] != d: continue
				var b: int = i * 8
				for k in 8:
					var j := NB[b + k]
					if j < 0: continue
					var v := d + (5 if k < 4 else 7)
					if f[j] <= v: continue
					f[j] = v
					if q.has(v): q[v].append(j)
					else: q[v] = [j]; top = maxi(top, v)
			q.erase(d)
		d += 1
	if F.size() > 400: F.clear()
	F[t] = f; return f
func go(a: Dictionary, x: float, z: float, sp: float, dt: float, tol := .06) -> bool: # avanza a hacia (x,z); true al llegar
	var dx: float = x - a.x; var dz: float = z - a.z; var L := sqrt(dx * dx + dz * dz); a.mov = L > tol
	if L < tol: return true
	var i := cel(a.x, a.z); var t := cel(x, z)
	if i != t and L > .75:
		if a.get("_gi") != i or a._gt != t or a._go != obra: # próxima celda: se recalcula solo al cambiar de celda, de destino o de muebles
			if nuevos and not F.has(t): return false # un solo mapa de caminos nuevo por paso: así no se traba el cuadro
			var f := field(t); var best: float = f[i]; var bj := i
			if f[i] == LEJOS:
				for e in DIRS:
					var j: int = i + e[0] + e[1] * NX
					if j >= 0 and j < N and f[j] < best: best = f[j]; bj = j
				if best == LEJOS: a.x = x; a.z = z; return true # encerrado por un mueble recién movido: aparece en destino
			else:
				var be := 1e9
				for k in 8:
					var j := NB[i * 8 + k]
					if j < 0 or f[j] >= f[i]: continue
					var v := f[j] + (5 if k < 4 else 7); var e := Vector2(wx(j) - x, wz(j) - z).length()
					if v < best + .1 or (v == best and e < be): best = v; bj = j; be = e
			a._gi = i; a._gt = t; a._go = obra; a._gx = wx(bj); a._gz = wz(bj)
		dx = a._gx - a.x; dz = a._gz - a.z
	var l := maxf(sqrt(dx * dx + dz * dz), 1e-6); var s := minf(sp * dt, l); a.x += dx / l * s; a.z += dz / l * s; a.ang = atan2(dx, dz); return false
func reach(x: float, z: float) -> bool: return RE[cel(x, z)] > 0
func stand(f: Dictionary, k: int) -> Variant: # punto libre frente a un espacio
	if f._stand.has(k): return f._stand[k]
	var d: Dictionary = Datos.FURN[f.k]; var s: Dictionary = d.slots[k] if d.has("slots") else {"x": 0, "f": 1}; var sg: float = s.get("f", 1); var r = null
	for o in [[0, .3], [.5, .3], [-.5, .3], [0, .6]]:
		var p := rot(f, clampf(s.x + o[0], -d.w / 4.0 + .2, d.w / 4.0 - .2), sg * (d.d * C / 2 + o[1]))
		if walk(p.x, p.y) and reach(p.x, p.y): r = p; break
	f._stand[k] = r; return r

# ---------- muebles ----------
func nid() -> int:
	S.id += 1; return idb + S.id - 1 # en una copia los números arrancan lejos, para no chocar con los del anfitrión
func add(k: String, x: float, z: float, r: int) -> Dictionary:
	var f := {"id": nid(), "k": k, "x": x, "z": z, "r": r, "_stand": {}}
	if Datos.FURN[k].has("slots"): f.slots = Datos.FURN[k].slots.map(func(_s): return {"p": "", "n": 0})
	S.furn.append(f); return f
func canPlace(k: String, x: float, z: float, r: int, yo = null) -> String:
	var f := {"id": -1, "k": k, "x": x, "z": z, "r": r}; var cs := cells(f); var D: Dictionary = Datos.FURN[k]; var reg: bool = D.has("slots") or D.has("reg") or D.has("online"); var mias := cells(yo) if yo else PackedInt32Array()
	for i in cs:
		if i < 0 or i >= N or (R[i] != 1 and (reg or R[i] != 2)): return "Fuera del local"
		if B[i] and not mias.has(i): return "Lugar ocupado"
		var X := wx(i); var Z := wz(i)
		if Z > -1.1 and X > DOOR[0] - .1 and X < DOOR[1] + .1: return "Tapa la entrada"
		if S.dep and X < 1 and X > -1 and Z > GATE[0] - .1 and Z < GATE[1] + .1: return "Tapa el depósito"
	var Q := B.duplicate()
	for i in mias: Q[i] = 0
	for i in cs: Q[i] = 1
	var re := flood(Q); var todos: Array = S.furn.filter(func(g): return not is_same(g, yo)); todos.append(f)
	var libre := func(g: Dictionary, s: float) -> bool:
		var d: Dictionary = Datos.FURN[g.k]
		for a in ([-.75, -.25, .25, .75] if d.w > 2 else [-.25, .25]):
			var p := rot(g, a, s * (d.d * C / 2 + .25)); var i := cel(p.x, p.y)
			if R[i] and not Q[i] and re[i]: return true
		return false
	for g in todos:
		var d: Dictionary = Datos.FURN[g.k]
		if d.has("deco"): continue
		if not libre.call(g, 1.0) or ((g.k == "doble" or (d.has("reg") and not d.has("auto"))) and not libre.call(g, -1.0)): return "Necesita espacio libre al frente" if is_same(g, f) else "Bloquea a otro mueble"
	return ""
func buyFurn(k: String, x: float, z: float, r: int) -> Variant:
	var d: Dictionary = Datos.FURN[k]
	if S.lvl < d.lvl or S.money < d.cost or canPlace(k, x, z, r) != "": return null
	pay(d.cost, "muebles"); var f := add(k, x, z, r); layoutChanged(); emit("cash"); return f
func moveFurn(f: Dictionary, x: float, z: float, r: int) -> bool:
	if canPlace(f.k, x, z, r, f) != "": return false
	f.x = x; f.z = z; f.r = r; layoutChanged(); return true
func busy(f: Dictionary) -> bool:
	for c in cust:
		if is_same(c.f, f) or is_same(c.reg, f): return true
	for s in f.get("slots", []):
		if s.n: return true
	for b in S.boxes:
		if b.at == "r" and b.f == f.id: return true
	return false
func sellFurn(f: Dictionary) -> String:
	if busy(f): return "Vacialo antes de venderlo"
	if Datos.FURN[f.k].has("reg") and regs().size() < 2: return "Necesitás al menos una caja"
	sacar(S.furn, f); earn(roundi(Datos.FURN[f.k].cost * .5), false)
	for s in S.staff:
		if s.get("f") == f.id: s.f = null
	layoutChanged(); return ""

# ---------- dinero y nivel ----------
func pay(c: int, k: String) -> void: S.money -= c; S.today["g_" + k] = S.today.get("g_" + k, 0) + c
func earn(c: int, rev := true) -> void:
	S.money += c
	if rev: S.st.rev = S.st.get("rev", 0) + c; S.today.rev = S.today.get("rev", 0) + c
func gain(x: float) -> void:
	S.xp += x
	while S.xp >= Datos.need(S.lvl): S.xp -= Datos.need(S.lvl); S.lvl += 1; emit("level", S.lvl)
	if S.lvl >= Datos.LAST and S.lic.size() == Datos.LIC.size() and S.exp == Datos.EXP.size() and not S.won: S.won = true; emit("win")
func happy(d: float) -> void: S.rep = clampf(S.rep + d, 0, 100)
func goalVal(k: String) -> int:
	match k:
		"revK": return S.st.get("rev", 0) / 100
		"lic": return S.lic.size()
		"furn": return S.furn.size()
		"staff": return S.staff.size()
		"exp": return S.exp
		"days": return S.day - 1
	return S.st.get(k, 0)
func checkGoals() -> void:
	for i in Datos.GOALS.size():
		var g: Array = Datos.GOALS[i]
		if not S.goals.has(i) and goalVal(g[1]) >= g[2]: S.goals.append(i); S.money += g[3] * 100; emit("goal", {"t": g[0], "r": g[3]})

# ---------- compras ----------
func buyLic(id: String) -> bool:
	var l := Datos.lic(id)
	if S.lic.has(id) or S.lvl < l.lvl or S.money < l.cost: return false
	pay(l.cost, "licencias"); S.lic.append(id); gain(20 + l.lvl * 8); emit("lic", l); return true
func expand() -> bool:
	if S.exp >= Datos.EXP.size(): return false
	var e: Dictionary = Datos.EXP[S.exp]
	if S.lvl < e.lvl or S.money < e.cost: return false
	pay(e.cost, "local"); S.exp += 1; layoutChanged(); emit("build"); gain(30); return true
func expandDepo() -> bool:
	if S.dep >= Datos.DEPO.size(): return false
	var e: Dictionary = Datos.DEPO[S.dep]
	if S.lvl < e.lvl or S.money < e.cost: return false
	if not S.dep:
		for f in S.furn:
			for i in cells(f):
				if wx(i) < 1 and wz(i) > GATE[0] and wz(i) < GATE[1]: emit("msg", "Corré el mueble que tapa la pared del depósito (izquierda)"); return false
	pay(e.cost, "local"); S.dep += 1; layoutChanged(); emit("build"); return true
func buyUpg(k: String) -> bool:
	var u: Dictionary = Datos.UPG[k]; var n := upg(k); var c := upgCost(k)
	if n >= u.max or S.lvl < u.lvl + n * 3 or S.money < c: return false
	pay(c, "mejoras"); S.upg[k] = n + 1; emit("cash"); return true
func upgCost(k: String) -> int: return roundi(Datos.UPG[k].cost * pow(2.1, upg(k)) / 1000.0) * 1000
func cuantos(role: String) -> int: return S.staff.filter(func(s): return s.role == role).size()
func hire(role: String) -> bool:
	var r: Dictionary = Datos.ROLES[role]
	if S.lvl < r.lvl or S.money < r.hire or cuantos(role) >= r.max: return false
	pay(r.hire, "personal"); var s := {"id": nid(), "role": role, "name": Datos.NAMES[_rng.randi() % Datos.NAMES.size()], "lvl": 1, "x": 4.0, "z": 1.5, "ang": 0.0, "seed": _rng.randi() % 1000000, "f": null}; pa.vi.nace_empleado(s); S.staff.append(s); emit("hire", s); return true
func train(s: Dictionary) -> bool:
	var c := trainCost(s)
	if s.lvl >= 5 or S.money < c: return false
	pay(c, "personal"); s.lvl += 1; emit("cash"); return true
func trainCost(s: Dictionary) -> int: return roundi(Datos.ROLES[s.role].hire * .7 * s.lvl)
func wage(s: Dictionary) -> int: return roundi(Datos.ROLES[s.role].wage * (1 + .25 * (s.lvl - 1)) * (pa.vi.k_sueldo(s) if pa and pa.vi else 1.0))
func fire(s: Dictionary) -> void: release(s); sacar(S.staff, s)
func debe(i: int) -> Variant:
	for l in S.loans:
		if l.i == i: return l
	return null
func loan(i: int) -> bool:
	var l: Dictionary = Datos.LOANS[i]
	if S.lvl < l.lvl or debe(i): return false
	S.loans.append({"i": i, "left": 10, "q": roundi(l.amt * 1.15 / 10)}); S.money += l.amt; emit("cash"); return true
func cartCost(cart: Dictionary) -> int:
	var a := 0
	for id in cart: a += cost(Datos.BY[id]) * Datos.BY[id].box * cart[id]
	return a
func order(cart: Dictionary) -> bool:
	var c := cartCost(cart)
	if cart.is_empty() or S.money < c: return false
	pay(c, "mercadería"); S.truck.append({"t": 14.0, "cart": cart.duplicate()}); emit("truck"); return true

# ---------- cajas de mercadería: at = f piso, r estantería, h mano del jugador, s empleado ----------
func dropBox(p: String, n: int) -> Dictionary: var b := {"id": nid(), "p": p, "n": n, "at": "f"}; S.boxes.append(b); floorBox(b); return b
func _hay(b: Dictionary, x: float, z: float, y: float, dx: float, dz: float) -> bool:
	for o in S.boxes:
		if o.at == "f" and o.has("x") and absf(o.x - x) < dx and absf(o.z - z) < dz and absf(o.y - y) < .1 and not is_same(o, b): return true
	return false
func floorBox(b: Dictionary) -> void:
	b.at = "f"; b.erase("f")
	for y in 5:
		for k in 24:
			var x := 6.3 + (k % 8) * .6; var z := .75 + (k / 8) * .5
			if not _hay(b, x, z, y * .32, .3, .3): b.x = x; b.z = z; b.y = y * .32; b.r = 0.0; return
	b.x = 6.0; b.z = 2.5; b.y = 0.0; b.r = 0.0
func settle() -> void:
	for b in S.boxes:
		if b.at == "f" and b.y > 0 and not _hay(b, b.x, b.z, b.y - .32, .4, .35): b.y = maxf(0, snappedf(b.y - .32, .01))
func rackFree(f: Dictionary) -> int:
	for i in Datos.FURN[f.k].get("rack", 0):
		if not S.boxes.any(func(b): return b.at == "r" and b.f == f.id and b.i == i): return i
	return -1
func putRack(b: Dictionary, f: Dictionary) -> bool:
	var i := rackFree(f)
	if i < 0: return false
	b.at = "r"; b.f = f.id; b.i = i; emit("boxes"); return true
func putFloor(b: Dictionary, x: float, z: float, on = null) -> bool:
	if on:
		x = on.x; z = on.z; var y: float = on.y
		for o in S.boxes:
			if o.at == "f" and absf(o.x - x) < .4 and absf(o.z - z) < .35 and not is_same(o, b): y = maxf(y, o.y)
		if y > 1.2: return false
		b.y = y + .32
	else:
		if not walk(x, z): return false
		b.y = 0.0
	b.at = "f"; b.x = x; b.z = z; b.r = b.get("r", 0.0); b.erase("f"); emit("boxes"); return true
func take(b: Dictionary, who := "h") -> void: b.at = who; b.erase("f"); settle(); emit("boxes")
func empty(b: Dictionary) -> bool:
	if b.n > 0: return false
	sacar(S.boxes, b); emit("recycle"); return true
func cap(f: Dictionary, k: int, p: Dictionary) -> int: return Datos.layout(p, Datos.FURN[f.k].slots[k])[3]
func fits(f: Dictionary, k: int, id: String) -> String:
	var p: Dictionary = Datos.BY[id]
	if not f.has("slots"): return "Eso no va acá"
	if Datos.FURN[f.k].keep != p.keep: return "%s va en: %s" % [p.name, VA[p.keep]]
	var s: Dictionary = f.slots[k]
	if s.n and s.p != id: return "Ese espacio tiene otro producto"
	if s.p == id and s.n >= cap(f, k, p): return "Espacio lleno"
	return ""
func put(f: Dictionary, k: int, id: String) -> bool:
	if fits(f, k, id) != "": return false
	var s: Dictionary = f.slots[k]; s.p = id; s.n += 1; emit("items"); return true
func pull(f: Dictionary, k: int) -> String:
	var s: Dictionary = f.slots[k]
	if not s.n: return ""
	s.n -= 1; emit("items"); return s.p
func stockOf(id: String) -> int:
	var n := 0
	for f in S.furn:
		for s in f.get("slots", []):
			if s.p == id: n += s.n
	return n
func boxedOf(id: String) -> int:
	var n := 0
	for b in S.boxes:
		if b.p == id: n += b.n
	for t in S.truck: n += t.cart.get(id, 0) * Datos.BY[id].box
	return n

# ---------- jornada ----------
func open() -> bool:
	if S.phase != "pre": return false
	S.phase = "open"; spawnT = 2; emit("open"); return true
func newDay(first := false) -> void:
	S.t = float(OPEN); S.phase = "pre"; S.today = {}; cust = []; foes = []; raid = null
	for r in regs(): r.erase("_q"); r.erase("_c"); r.erase("_items"); r.erase("_pay"); r._phase = "idle"
	var boss: bool = S.day % 10 == 0 and S.lvl >= 8; S.raidAt = OPEN + 120 + _rng.randi() % 480 if not first and S.lvl >= 5 and (boss or rnd() < .34 * pa.k_asalto()) else 0; S.raidBoss = boss
	if not first:
		for p in Datos.PROD: S.mk[p.id] = clampf(S.mk[p.id] + (rnd() - .5) * .16 + (1 - S.mk[p.id]) * .12, .78, 1.28)
	var es := Datos.EVENTS.filter(func(e): return e.lvl <= S.lvl); S.event = es[_rng.randi() % es.size()] if es.size() and rnd() < .42 else null
	if not first and pa.vi.fecha(): S.event = Datos.Extra.FECHAS[pa.vi.fecha()].merged({"lvl": 1})
	S.orders = []
	if S.furn.any(func(f): return Datos.FURN[f.k].has("online")):
		for i in 1 + floori(rnd() * (1 + S.lvl / 14.0)): newOrder()
	pa.dia(first); emit("day")
func newOrder() -> void:
	var ps := products(); var o := {"id": nid(), "name": Datos.NAMES[_rng.randi() % Datos.NAMES.size()], "items": [], "pay": 500}
	for i in 2 + floori(rnd() * minf(5, 1 + S.lvl / 9.0)):
		var p: Dictionary = ps[_rng.randi() % ps.size()]
		if not o.items.any(func(q): return q.p == p.id): var n := 1 + _rng.randi() % 4; o.items.append({"p": p.id, "n": n, "d": 0}); o.pay += roundi(n * market(p) * 1.4)
	S.orders.append(o)
func fillOrder(id: String) -> bool:
	for o in S.orders:
		for q in o.items:
			if q.p == id and q.d < q.n:
				q.d += 1
				if o.items.all(func(w): return w.d >= w.n): sacar(S.orders, o); earn(o.pay); stat("online"); gain(20 + o.pay / 200); happy(1); emit("online", o)
				return true
	return false
func bills() -> Dictionary:
	var q := dim(); var pw := 0.0; var sv := 0.0
	for f in S.furn: pw += Datos.FURN[f.k].get("power", 0); sv = maxf(sv, Datos.FURN[f.k].get("saves", 0))
	var su := 0; var cu := 0
	for s in S.staff: su += wage(s)
	for l in S.loans: cu += l.q
	return {"alquiler": q.x * q.y * 22 + (Datos.DEPO[S.dep - 1].d * 90 if S.dep else 0), "luz": roundi(400 + pw * (1 - .12 * upg("energia")) * (1 - sv) * pa.k_luz()), "sueldos": su, "cuotas": cu}
func endDay() -> Variant:
	if S.phase != "closed" or raid != null or pa.golpes != null or pa.vi.agu != null: return null
	var b := bills(); var t: Dictionary = S.today; var ex := 0
	for k in b: pay(b[k], k); ex += b[k]
	for l in S.loans: l.left -= 1
	S.loans = S.loans.filter(func(l): return l.left > 0); happy(-S.orders.size())
	var g := func(k): return t.get(k, 0)
	var r := {"day": S.day, "rev": g.call("rev"), "cogs": g.call("cogs"), "exp": ex, "net": g.call("rev") - g.call("cogs") - ex, "cust": g.call("cust"), "units": g.call("units"), "lost": g.call("lost"), "pricey": g.call("pricey"), "missing": g.call("missing"), "bills": b, "rep": roundi(S.rep), "help": false, "sueno": S.lvl >= 4 and S.day - int(pa.X.sueD) >= 5 and rnd() < .3}
	if (S.money < 0 and r.net < 0) or (S.money < 4000 and S.boxes.is_empty() and not S.furn.any(func(f): return f.get("slots", []).any(func(q): return q.n))): # red de seguridad
		r.help = true; S.money = 30000; happy(-8); var e := []
		for i in S.staff.size():
			if i % 2: e.append(S.staff[i])
		for s in e: fire(s)
	S.hist.append(r)
	if S.hist.size() > 30: S.hist.pop_front()
	S.day += 1; newDay(); checkGoals(); return r

# ---------- clientes ----------
func rate() -> float:
	var h: float = (S.t - OPEN) / (CLOSE - OPEN); var curve := .65 + .75 * exp(-pow((h - .32) / .13, 2)) + .9 * exp(-pow((h - .8) / .14, 2)); var v := {}
	for f in S.furn:
		for s in f.get("slots", []):
			if s.n: v[s.p] = 1
	return (24 + S.lvl * 2.1 + v.size() * .6) * (.45 + S.rep / 95.0) * (1 + .06 * upg("publicidad")) * (S.event.get("all", 1) if S.event else 1) * (1 + ambience() / 400.0) * curve * pa.k_gente() / DAY
func spawn() -> Dictionary:
	var ps := products(); var w := []; var tw := 0.0; var list := []
	for p in ps: var v: float = (S.event.m.get(p.lic, 1) if S.event else 1) * (1.3 if p.keep == "fresco" else 1.0) * pa.vi.k_prod(p) / (1 + p.cost / 900.0); w.append(v); tw += v
	for i in 1 + floori(rnd() * minf(7.5, 2.7 + S.lvl / 9.0) * (1 + .06 * upg("fidelidad"))):
		var q := rnd() * tw; var j := 0
		while j < ps.size() - 1:
			q -= w[j]
			if q <= 0: break
			j += 1
		var p: Dictionary = ps[j]
		if not list.any(func(l): return l.p == p.id): list.append({"p": p.id, "n": 1 + floori(rnd() * rnd() * (6.0 if p.cost < 60 else 3.8 + S.lvl / 40.0))})
	var c := {"id": nid(), "seed": _rng.randi() % 1000000, "x": -7.0 if rnd() < .5 else 21.0, "z": 1.6 + rnd() * 1.6, "ang": 0.0, "st": "in", "list": list, "cart": [], "w": 0.0, "sp": 1.05 + rnd() * .4, "thief": S.lvl >= 9 and rnd() < .035 * (1 - .15 * upg("alarma")), "mood": 0, "f": null, "k": 0, "reg": null, "warn": false, "say": "", "sayT": 0.0, "took": false, "fear": false, "mov": false, "alarm": false, "gone": false, "bag": false}
	cust.append(c); return c
func say(c: Dictionary, t: String) -> void: c.say = t; c.sayT = 3.5; emit("dice", c)
func find(id: String, c: Dictionary) -> Variant:
	var best = null; var bd := 1e9
	for f in S.furn:
		if not f.has("slots"): continue
		for k in f.slots.size():
			var s: Dictionary = f.slots[k]
			if s.p != id or s.n < 1: continue
			var p = stand(f, k)
			if p == null: continue
			var d := Vector2(p.x - c.x, p.y - c.z).length() + rnd() * 2
			if d < bd: bd = d; best = [f, k]
	return best
func stepCust(c: Dictionary, dt: float) -> void:
	if c.sayT > 0:
		c.sayT -= dt
		if c.sayT <= 0: c.say = ""; c.sayT = 0.0
	c.fear = raid != null and c.st != "out" and c.st != "flee" and c.z < 0 and foes.any(func(f): return f.z < 1.5 and f.st != "down")
	if c.fear: c.mov = false; return
	match c.st:
		"in":
			if pa.pico > 0 and c.z > .4: c.st = "out"; return
			if go(c, 4 + (c.seed % 10 - 4.5) * .08, -.7, c.sp, dt, .45): c.st = "next"; emit("chime")
		"next":
			if c.list.is_empty():
				if c.thief and c.cart.size(): c.st = "flee"; say(c, "...")
				elif c.cart.is_empty():
					c.st = "out"
					if c.mood == 0: happy(.02)
				else: c.st = "queue"; c.reg = null; c.w = 0.0
				return
			var q: Dictionary = c.list[0]; var h = find(q.p, c)
			
			if h == null:
				say(c, "No hay " + Datos.BY[q.p].name.to_lower()); stat("missing"); c.list.pop_front()
				if not q.p in ["marca", "fecha"] and S.today.missing <= 90: happy(-.1); c.mood -= 1 # un mal día no hunde la fama de semanas
				return
			c.f = h[0]; c.k = h[1]; c.st = "goto"
		"goto":
			var s = c.f.slots[c.k] if c.f and ix(S.furn, c.f) >= 0 else null; var p = stand(c.f, c.k) if s and s.p == c.list[0].p and s.n else null
			if p == null: c.f = null; c.st = "next"; return
			if go(c, p.x, p.y, c.sp, dt, .22): c.st = "pick"; c.w = .7 + rnd() * .8; var a := rot(c.f, Datos.FURN[c.f.k].slots[c.k].x, 0); c.ang = atan2(a.x - c.x, a.y - c.z)
		"pick":
			c.w -= dt
			if c.w > 0: return
			if not c.f or ix(S.furn, c.f) < 0: c.f = null; c.st = "next"; return
			var q: Dictionary = c.list[0]; var p: Dictionary = Datos.BY[q.p]; var s: Dictionary = c.f.slots[c.k]
			if not c.took and not c.thief and rnd() > want(p): say(c, p.name + ": ¡qué caro!"); stat("pricey"); happy(-.06); c.mood -= 1; c.list.pop_front(); c.f = null; c.st = "next"; return
			if s.p == q.p and s.n > 0:
				s.n -= 1; emit("items"); var e = null
				for w in c.cart:
					if w.p == q.p: e = w
				if e: e.n += 1
				else: c.cart.append({"p": q.p, "n": 1, "price": S.price[q.p]})
				c.took = true; q.n -= 1
				if S.price[q.p] < market(p) * .96: happy(.03)
			else: q.n = 0
			if q.n > 0: c.w = .35
			else: c.took = false; c.list.pop_front(); c.f = null; c.st = "next"
		"queue": _cola(c, dt)
		"pay":
			c.w += dt
			if c.w > 120 and not c.warn: c.warn = true; say(c, "¿Me cobrás?"); happy(-.2)
		"out", "flee":
			if c.get("_choca", 0.0) > 0: # espera con la mano en alto
				c._choca -= dt; c.mov = false
				if pa.yo != null: c.ang = atan2(pa.yo.x - c.x, pa.yo.y - c.z)
				return
			if pa.cerrado and c.z < 0: c.mov = false; return
			if c.st == "out" and not c.get("_com", false) and c.z < -1:
				c._com = true
				if rnd() < .3: pa.come()
			if c.st == "flee" and not c.alarm and c.z > -1.2: c.alarm = true; emit("thief", c)
			if go(c, -7.4 if c.seed % 2 else 22.0, 2 + c.seed % 3 * .4, (1.5 if c.alarm else 1.7) if c.st == "flee" else c.sp, dt, .5): c.gone = true
			if c.gone and c.st == "flee":
				var v := 0
				for e in c.cart: v += e.n * Datos.BY[e.p].cost
				stat("stolen", v); emit("stolen")
	if c.mov and c.z < 0 and c.x > .3 and rnd() < dt * .0022 and S.dirt.size() < 12: S.dirt.append({"id": nid(), "x": c.x, "z": c.z, "s": 1.0})
func _cola(c: Dictionary, dt: float) -> void:
	if not c.reg:
		var b := 1e9
		for r in regs():
			var L: float = r.get("_q", []).size() + (0 if auto(r) or r.get("_man") or r.get("_me") else 6)
			if L < b: b = L; c.reg = r
		if not c.reg: return
		if not c.reg.has("_q"): c.reg._q = []
		c.reg._q.append(c)
	var r: Dictionary = c.reg
	if ix(S.furn, r) < 0: c.reg = null; return
	var i := ix(r._q, c); var x0 := 0.0 if auto(r) else .35; var p := rot(r, x0 - i * .62, .8)
	if not walk(p.x, p.y): var j := mini(i, 2); p = rot(r, x0 - j * .5, .8 + (i - j) * .12)
	if not walk(p.x, p.y): p = Vector2(c.x, c.z)
	var at := go(c, p.x, p.y, c.sp, dt)
	if at: var a := rot(r, .35 - (i - 1) * .62, .8) if i else Vector2(r.x, r.z); c.ang = atan2(a.x - c.x, a.y - c.z)
	c.w += dt; var lim := 100 * (1 + .12 * upg("comodidad") + ambience() / 200.0)
	if c.w > lim * .6 and not c.warn: c.warn = true; say(c, "¡Cuánta demora!"); happy(-.15)
	if c.w > lim and i > 0: say(c, "¡Me voy!"); stat("lost"); happy(-.7); r._q.remove_at(i); restock(c.cart); c.cart = []; c.reg = null; c.st = "out"; return
	if at and i == 0 and not r.get("_c"):
		r._c = c; c.w = 0.0; r._items = []; r._phase = "scan"; r._t = 0.0; c.st = "pay"
		for e in c.cart:
			for n in e.n: r._items.append({"p": e.p, "price": e.price, "ok": false, "held": false, "fly": false})
		emit("belt")
func restock(cart: Array) -> void:
	for e in cart:
		for f in S.furn:
			for k in f.get("slots", []).size():
				var s: Dictionary = f.slots[k]
				while e.n > 0 and s.p == e.p and s.n < cap(f, k, Datos.BY[e.p]): s.n += 1; e.n -= 1
	emit("items")
func uno_() -> String: return ["torso", "torso", "torso", "brazoL", "piernaL", "piernaR", "cabeza", "brazoR"][_rng.randi() % 8]
func catchThief(c: Dictionary) -> bool:
	if c.st != "flee": return false
	restock(c.cart); c.cart = []; c.st = "out"; say(c, "¡Perdón!"); stat("caught"); gain(25); happy(.6); emit("caught"); return true
func cleanDirt(d: Dictionary, a: float) -> bool:
	d.s -= a
	if d.s > 0: return false
	sacar(S.dirt, d); stat("clean"); gain(4); emit("clean"); return true

# ---------- asaltos y bichos ----------
func startRaid(cuantos_ := 0) -> void:
	var n := cuantos_ if cuantos_ else mini(12, 2 + S.lvl / 5); S.raidAt = 0; raid = {"wait": 9.0 if not cuantos_ else .5, "left": n, "n": n, "boss": S.raidBoss and not cuantos_, "lost": 0, "j": ""}
	if raid.boss: raid.j = "patrona" if pa.flag("final") and not pa.flag("cayo") else ["caldera", "mecha", "martillo", "enjambre"][int(pa.X.jefe) % 4]
	S.raidBoss = false; pa.charla = null; emit("raid", raid)
func addFoe(kind: String) -> Dictionary:
	var bug := kind == "bug"; var q := dim(); var p := near(1 + rnd() * (q.x - 2), -2 - rnd() * (q.y - 3)) if bug else Vector2(-7.0 if rnd() < .5 else 21.0, 1.6 + rnd() * 1.4); var hp: float = 1 if bug else ((14 + S.lvl / 2) * (1.8 if raid and raid.j == "patrona" else 1.0) if kind == "boss" else 3 + S.lvl / 12) * (1.0 if bug else pa.vi.k_hp())
	var f := {"id": nid(), "seed": _rng.randi() % 1000000, "kind": kind, "x": p.x, "z": p.y, "ang": 0.0, "hp": hp, "max": hp, "st": "come", "loot": [], "t": 0.0, "f": null, "k": 0, "hurt": 0.0, "gone": false, "work": false, "mov": false, "to": null, "cut": 0, "pz": {}, "caida": 0.0, "hunde": 0.0, "golpe": 0.0}; foes.append(f)
	if kind == "boss": f.j = raid.j if raid else "caldera"; f._e = 4.0; f.aim = f.j == "patrona"
	return f
const PARTE := {"cabeza": [2.4, .8, 0], "torso": [1.0, 9.0, -1], "brazoL": [.8, .42, 1], "brazoR": [.8, .42, 2], "piernaL": [.85, .5, 3], "piernaR": [.85, .5, 4], "anteL": [.7, .34, 5], "anteR": [.7, .34, 6], "canillaL": [.7, .4, 7], "canillaR": [.7, .4, 8]} # daño que pasa al cuerpo, aguante de la parte, bit en "cut"
func hit(f: Dictionary, dmg := 1.0, parte := "torso", de := Vector3.ZERO, filo := false) -> bool: # filo: escopeta, machete y explosiones arrancan partes
	if f.st == "down" or f.gone or f.has("_inm"): return false
	var bug: bool = f.kind == "bug"; var boss: bool = f.kind == "boss"; var j: String = f.get("j", ""); var P: Array = PARTE[parte]; var cut: int = f.get("cut", 0); f._de = de
	if j == "patrona" and not cut & 34 and parte in ["torso", "cabeza"] and rnd() < .88: f.hurt = .1; emit("escudo", f); return true
	if j == "caldera": dmg *= .4 if parte == "torso" else (1.7 if "ierna" in parte or "canilla" in parte else 1.0)
	f.hp -= dmg * P[0]; f.hurt = .35; f._ult = parte
	if P[2] >= 0 and not bug and not cut & (1 << P[2]):
		if not f.has("pz"): f.pz = {}
		f.pz[parte] = f.pz.get(parte, 0.0) + dmg * (1.9 if filo else .75)
		if f.pz[parte] >= f.max * P[1] * (.55 if boss else 1.0) or (f.hp <= 0 and filo and rnd() < .8): _corta(f, P[2])
	if f.hp <= 0 and filo and not bug and rnd() < .4: _corta(f, _rng.randi() % 9 if rnd() < .7 else 0)
	emit("hit", f)
	if j == "patrona" and f.hp <= 0 and not f.has("exp"): # en la vereda no cae: se escapa herida a su súper
		f.hp = 1.0; f._inm = 1; f.st = "run"; f.work = false; f.aim = false; f.erase("cojo"); raid.huyo = true; emit("huye", f); return true
	if f.hp > 0:
		if pa.vi.puede_rendirse(f): pa.vi.rinde(f)
		return true
	f.st = "down"; f.t = 3.0 if bug else 11.0; f.work = false; f.aim = false; restock(f.get("loot", [])); f.loot = []; stat("bugs" if bug else "caught"); gain(3 if bug else (120 + S.lvl * 4 if boss else 14))
	if not bug: earn(12000 + S.lvl * 900 if boss else 400 + S.lvl * 40, false); pa.X.chat += 25 + S.lvl if boss else 1 + int(rnd() * 3)
	if not bug and gore and not f.has("exp") and f.z < 0 and S.dirt.size() < 14: S.dirt.append({"id": nid(), "x": f.x + rnd() * .5 - .25, "z": f.z + rnd() * .5 - .25, "s": 1.0, "k": "sangre"})
	if boss:
		stat("jefes"); pa.X.jefe += 1
		if not pa.X.trof.has(j): pa.X.trof.append(j)
		if j == "patrona" and raid: raid.fin = true
	emit("down", f); return true
func _corta(f: Dictionary, i: int) -> void:
	f.cut = f.get("cut", 0) | (1 << i); stat("cortes"); emit("corte", f)
	if i == 0: f.hp = 0.0
	if i in [3, 4, 7, 8]: f.cojo = true
	if (i == 2 or i == 6) and f.kind == "raider" and f.st in ["come", "loot"] and not f.has("exp"): f.st = "run"; f.work = false # perdió el brazo del arma
func _jefe(f: Dictionary, dt: float) -> bool: # lo propio de cada jefe; true si se queda quieto
	f._e -= dt; f.golpe = maxf(0, f.golpe - dt * 3)
	if f._e > 0: return f.j == "mecha" and f._e > 3.4 and f.z > .5
	match f.j:
		"mecha":
			f._e = 5.0; f.golpe = 1.0
			if f.st != "run" and pa.fuegos.size() < 6 and not f.cut & 68: var q := dim(); var p := near(1 + rnd() * (q.x - 2), -1.5 - rnd() * minf(6, q.y - 3)); emit("molotov", {"a": Vector3(f.x, 1.7, f.z), "b": Vector3(p.x, .1, p.y)})
		"enjambre":
			f._e = 2.6; f.golpe = 1.0
			if f.st != "run" and foes.filter(func(g): return g.kind == "bug" and g.st != "down").size() < 8: var g := addFoe("bug"); g.x = f.x + rnd() - .5; g.z = f.z - .3; g.hp = 1; emit("cria", g)
		"patrona":
			f._e = 2.4
			var yo = pa.cerca(f.x, f.z)
			if yo != null and Vector2(yo.x - f.x, yo.y - f.z).length() < 9 and not f.cut & 68: emit("balazo", {"a": Vector3(f.x, 1.5, f.z), "d": 7, "q": pa.blanco})
		_: f._e = 2.0
	return false
func cae(f: Dictionary, dt: float) -> bool: # el cuerpo queda un rato y se hunde
	if f.st != "down": return false
	f.caida = f.get("caida", 0.0) + dt; f.gone = f.t <= 0
	if f.t < 1.4: f.hunde = f.get("hunde", 0.0) + dt * .28
	return true
func _pega(f: Dictionary, dt: float) -> bool: # si el jugador está a mano, le pega
	if f.st == "run" or f.kind == "bug": return false
	var yo = pa.cerca(f.x, f.z); var q: int = pa.blanco
	if yo == null: return false
	f.golpe = maxf(0, f.get("golpe", 0.0) - dt * 2.5); f._cp = f.get("_cp", 0.0) - dt
	if Vector2(yo.x - f.x, yo.y - f.z).length() > (1.5 if f.kind == "boss" else 1.15): return false
	f.mov = false; f.ang = atan2(yo.x - f.x, yo.y - f.z)
	if f._cp <= 0: f._cp = 1.5; f.golpe = 1.0; pa.golpea(16.0 if f.kind == "boss" else 8.0, q)
	return true
func stepFoe(f: Dictionary, dt: float) -> void:
	f.t -= dt; f.hurt = maxf(0, f.hurt - dt); var q := dim()
	if cae(f, dt) or f.has("_ag"): return
	if f.kind == "bug":
		if f.to == null or go(f, f.to.x, f.to.y, 1.5, dt, .1): f.to = near(1 + rnd() * (q.x - 2), -1 - rnd() * (q.y - 2))
		happy(-dt * .003); return
	var boss: bool = f.kind == "boss"; var v: float = ({"caldera": .6, "martillo": 1.05, "mecha": .8, "enjambre": .75, "patrona": .7}.get(f.get("j", ""), .75) if boss else 1.5) * (.3 if f.hurt > 0 else 1.0) * (.38 if f.get("cojo", false) else 1.0)
	if boss and _jefe(f, dt): f.mov = false; return
	if _pega(f, dt): return
	if pa.trampas(f, dt): return
	if f.st == "come":
		if go(f, 4 + (f.seed % 10 - 4.5) * .08, -.8, v, dt, .45): f.st = "loot"; f.t = 2.5
	elif f.st == "loot":
		if boss:
			var r := rot(regs()[0], .35, .9); var p := near(r.x, r.y)
			if not go(f, p.x, p.y, v, dt, .3): f.t = 3.0; return
			if f.t <= 0:
				var c := roundi(maxi(0, S.money) * (.06 if not raid or not raid.has("agu") else 0.0)); pay(c, "asaltos"); f.st = "run"; emit("robbed", c)
				if raid: raid.lost += c
			return
		if not f.f or ix(S.furn, f.f) < 0:
			var o := []
			for g in S.furn:
				for k in g.get("slots", []).size():
					if g.slots[k].n and stand(g, k) != null: o.append([g, k])
			if o.is_empty(): f.st = "run"; return
			var e: Array = o[_rng.randi() % o.size()]; f.f = e[0]; f.k = e[1]
		var p = stand(f.f, f.k); var s: Dictionary = f.f.slots[f.k]
		if p == null: f.f = null; return
		if not go(f, p.x, p.y, v, dt, .25): f.t = 2.0; return
		f.ang = atan2(f.f.x - f.x, f.f.z - f.z); f.work = true
		if f.t <= 0:
			var n := mini(6, s.n)
			if n: s.n -= n; f.loot.append({"p": s.p, "n": n}); emit("items")
			f.st = "run"; f.work = false
	elif go(f, -7.4 if f.seed % 2 else 22.0, 2, v * 1.15, dt, .5):
		f.gone = true
		if raid and raid.has("agu"): # en el modo aguante no se pierde mercadería
			if f.loot.size(): raid.lost = 1
			restock(f.loot); return
		for l in f.loot:
			var c: int = l.n * Datos.BY[l.p].cost; stat("stolen", c)
			if raid: raid.lost += c
func stepFoes(dt: float) -> void:
	if raid == null and S.phase == "open":
		if S.raidAt and S.t >= S.raidAt: startRaid()
		elif S.lvl >= 3 and foes.size() < 5 and rnd() < dt * .004 * (1 + S.dirt.size()): addFoe("bug")
	if raid:
		raid.wait -= dt
		if raid.wait <= 0 and raid.left > 0: raid.wait = 1.6; raid.left -= 1; addFoe("boss" if raid.boss and raid.left == 0 else "raider")
	for f in foes: stepFoe(f, dt)
	foes = foes.filter(func(f): return not f.gone)
	if raid == null: return
	for g in S.furn:
		var d: Dictionary = Datos.FURN[g.k]
		if not d.has("turret"): continue
		var o = null
		for f in foes:
			if f.kind != "bug" and f.st != "down" and Vector2(f.x - g.x, f.z - g.z).length() < d.turret: o = f; break
		g._aim = atan2(o.x - g.x, o.z - g.z) if o else null; g._cd = g.get("_cd", 0.0) - dt
		if o and g._cd <= 0: g._cd = 1.5; emit("shot", {"a": Vector3(g.x, 1.15, g.z), "b": Vector3(o.x, 1.1, o.z)}); hit(o, 1.0, uno_(), Vector3(o.x - g.x, 0, o.z - g.z).normalized())
	if not raid.left and not foes.any(func(f): return f.kind != "bug" and f.st != "down"):
		var lost: int = raid.lost; var fin: bool = raid.has("fin"); var pat: bool = raid.j == "patrona"; var huyo: bool = raid.has("huyo"); var ag: bool = raid.has("agu"); raid = null; pa.fuegos = []
		if ag: pa.vi.ola_fin(lost > 0); return
		if huyo: pa.X.flags.huyo = S.day; emit("persigue")
		elif fin: pa.gano()
		elif pat: pa.perdio()
		if not lost: stat("raids"); happy(3); gain(30 + S.lvl * 4)
		else: happy(-1.5)
		emit("raidend", {"won": not lost, "lost": lost}); checkGoals()

# ---------- caja registradora ----------
func scan(r: Dictionary, i: int, yo := false) -> bool:
	if r.get("_phase") != "scan" or i < 0 or i >= r._items.size() or r._items[i].ok: return false
	r._items[i].ok = true; emit("beep", r)
	if yo: stat("scanned")
	if r._items.all(func(q): return q.ok): askPay(r)
	return true
func total(r: Dictionary) -> int:
	var a := 0
	for q in r.get("_items", []):
		if q.ok: a += q.price
	return a
func askPay(r: Dictionary) -> void:
	var t := total(r); var card := rnd() < .5; var given := t
	if not card:
		var o := [t]
		for b in [500, 1000, 2000, 5000, 10000]:
			var v: int = ceili(t / float(b)) * b
			if v <= maxi(1000, t * 3): o.append(v)
		given = o[_rng.randi() % o.size()]
	r._phase = "pay"; r._pay = {"card": card, "total": t, "given": given, "due": given - t, "typed": 0, "back": 0}; emit("pay", r)
func charge(r: Dictionary) -> String:
	if r.get("_phase") != "pay": return "nada"
	var p: Dictionary = r._pay
	if p.card:
		if p.typed != p.total: emit("error"); return "El importe no coincide"
	else:
		if p.back < p.due: emit("error"); return "Falta vuelto"
		if p.back > p.due: pay(p.back - p.due, "vueltos")
		elif p.due: stat("exact"); gain(1)
	finish(r); return ""
func finish(r: Dictionary) -> void:
	var c: Dictionary = r._c; var t := total(r); var n: int = r._items.size()
	for q in r._items: S.today.cogs = S.today.get("cogs", 0) + cost(Datos.BY[q.p])
	earn(t); stat("units", n); stat("cust"); gain(2 + n + t / 400); happy(0.0 if c.mood < -1 else (.05 if c.w > 90 else .28))
	if c.mood >= 0 and rnd() < .16: say(c, ["¡Gracias!", "¡Qué buen súper!", "Vuelvo mañana", "¡Todo fresquito!"][c.seed % 4])
	c.st = "out"; c.bag = true; sacar(r._q, c); r.erase("_c"); r.erase("_items"); r.erase("_pay"); r._phase = "idle"; emit("sold", {"r": r, "t": t, "c": c}); pa.vi.opina(c); checkGoals()
func autoCash(r: Dictionary, dt: float, speed: float) -> void:
	if not r.get("_c"): return
	r._t = r.get("_t", 0.0) + dt
	if r._phase == "scan" and r._t > speed:
		r._t = 0.0
		for i in r._items.size():
			if not r._items[i].ok: scan(r, i); break
	elif r._phase == "pay" and r._t > speed * 3: r._t = 0.0; finish(r)

# ---------- empleados ----------
func release(s: Dictionary) -> void:
	if s.get("_b"):
		if not putFloor(s._b, s.x, s.z): floorBox(s._b)
		s._b = null
	s._job = null
	if s.get("f") != null:
		var f = furn(s.f)
		if f: f.erase("_man")
		s.f = null
func jobStock() -> Variant:
	var hay := {}; var puestos := {}; var taken := {}; var best = null; var bs := .72 # primero qué hay en cajas: evita recorrer góndolas de más
	for b in S.boxes:
		if (b.at == "r" or b.at == "f") and not hay.has(b.p): hay[b.p] = b
	if hay.is_empty(): return null
	for s in S.staff:
		if s.get("_job"): taken["%d:%d" % [s._job.f.id, s._job.k]] = 1
	for f in S.furn:
		var q: Array = f.get("slots", [])
		for k in q.size():
			var s: Dictionary = q[k]
			if s.p == "": continue
			puestos[s.p] = 1
			if not hay.has(s.p) or s.n / float(cap(f, k, Datos.BY[s.p])) >= bs or taken.has("%d:%d" % [f.id, k]) or stand(f, k) == null: continue
			bs = s.n / float(cap(f, k, Datos.BY[s.p])); best = {"f": f, "k": k, "b": hay[s.p], "st": "box", "store": false}
	if best: return best
	for id in hay: # si no falta nada: asignar productos sin lugar a espacios vacíos
		if puestos.has(id): continue
		for f in S.furn:
			if Datos.FURN[f.k].get("keep", "") != Datos.BY[id].keep: continue
			for k in f.slots.size():
				var s: Dictionary = f.slots[k]
				if (s.p == "" or (not s.n and not boxedOf(s.p))) and not taken.has("%d:%d" % [f.id, k]) and stand(f, k) != null: return {"f": f, "k": k, "b": hay[id], "st": "box", "store": false}
	return null
func near(x: float, z: float) -> Vector2:
	for o in [[0, 0], [0, .5], [0, -.5], [.5, 0], [-.5, 0], [0, 1]]:
		if walk(x + o[0], z + o[1]) and reach(x + o[0], z + o[1]): return Vector2(x + o[0], z + o[1])
	return Vector2(4, 1.5)
func boxPos(b: Dictionary) -> Variant:
	if b.at == "r": var f = furn(b.f); return stand(f, 0) if f else null
	return near(b.x, b.z)
func rackLibre() -> Variant:
	for f in S.furn:
		if Datos.FURN[f.k].has("rack") and rackFree(f) >= 0 and stand(f, 0) != null: return f
	return null
func stepStaff(s: Dictionary, dt: float) -> void:
	var v: float = 1.15 + s.lvl * .1 + (.08 * upg("logistica") if s.role == "repositor" else 0.0); s.mov = false
	if s.get("suc", false): return # atiende la sucursal
	v *= pa.vi.vel(s)
	if raid and s.role != "guardia" and s.get("ras") == "valiente" and s.her <= 0:
		for f in foes:
			if not fuera_de(f) and f.z < 1 and f.st != "run":
				s._cd = s.get("_cd", 0.0) - dt; s.work = true
				if go(s, f.x, f.z, v * 1.6, dt, .8) and s._cd <= 0: s._cd = 1.1; hit(f, .7, uno_(), Vector3(f.x - s.x, 0, f.z - s.z).normalized())
				return
	match s.role:
		"cajero":
			var f = furn(s.get("f")) if s.get("f") != null else null
			if not f or (f.get("_man") and not is_same(f._man, s)):
				f = null
				for r in regs():
					if not auto(r) and not r.get("_man"): f = r
			if f and f.get("_q", []).is_empty():
				for r in regs():
					if not auto(r) and not r.get("_man") and not r.get("_me") and r.get("_q", []).size(): f.erase("_man"); f = r; break
			s.f = f.id if f else null
			if not f: go(s, 4, -2.3, v, dt); return
			f._man = s; var p := rot(f, .35, -.8); p = near(p.x, p.y); s.work = false
			if go(s, p.x, p.y, v, dt): s.ang = atan2(f.x - s.x, f.z - s.z); autoCash(f, dt, (1.5 - s.lvl * .16) * (1 - .07 * upg("lector"))); s.work = f.get("_c") != null
		"limpieza":
			s.work = false
			if S.dirt.size():
				var d: Dictionary = S.dirt[0]
				if go(s, d.x, d.z + .01, v, dt): s.work = true; cleanDirt(d, dt * (.25 + s.lvl * .12))
				return
			for q in pa.fuegos:
				if go(s, q.x, q.z + .01, v * 1.6, dt, .7): s.work = true; pa.apaga(q, dt * .3); return
				return
			for g in foes:
				if g.kind == "bug" and g.st != "down":
					if go(s, g.x, g.z, v * 1.5, dt, .5): hit(g)
					return
			idle(s, v, dt)
		"guardia":
			s._cd = s.get("_cd", 0.0) - dt; var e = null; var bd := 1e9
			for f in foes:
				var d := Vector2(f.x - s.x, f.z - s.z).length()
				if f.kind != "bug" and f.st != "down" and d < bd: bd = d; e = f
			s.aim = e != null
			if e:
				if bd > 4.5: go(s, 4, -1.4, v * 1.5, dt, .2)
				s.ang = atan2(e.x - s.x, e.z - s.z)
				if bd < 6 and s._cd <= 0: s._cd = 1.9 - s.lvl * .2; emit("shot", {"a": Vector3(s.x, 1.3, s.z), "b": Vector3(e.x, 1.1, e.z)}); hit(e, 1.0, uno_(), Vector3(e.x - s.x, 0, e.z - s.z).normalized())
				return
			for c in cust:
				if c.st == "flee":
					go(s, c.x, c.z, v * 1.75, dt)
					if Vector2(c.x - s.x, c.z - s.z).length() < .9: catchThief(c)
					return
			go(s, 2.4 + (s.id % 2) * 3.1, -.7, v, dt)
		"compras":
			s._t = s.get("_t", 0.0) - dt
			if s._t <= 0: s._t = 25.0; autoOrder()
			idle(s, v, dt)
		"repositor": _repone(s, v, dt)
func _repone(s: Dictionary, v: float, dt: float) -> void:
	var j = s.get("_job"); s.work = false
	if not j:
		s._t = s.get("_t", 0.0) - dt
		if s._t > 0: idle(s, v, dt); return
		s._t = 1.2; j = jobStock()
		if not j:
			var r = rackLibre()
			if r:
				for b in S.boxes:
					if b.at == "f" and b.z > 0 and not S.staff.any(func(o): return o.get("_job") and is_same(o._job.b, b)): j = {"f": r, "k": 0, "b": b, "store": true, "st": "box"}; break
		s._job = j
		if not j: return
	if ix(S.furn, j.f) < 0 or ix(S.boxes, j.b) < 0 or j.b.at == "h":
		var b = s.get("_b"); s._b = null; s._job = null
		if b and ix(S.boxes, b) >= 0 and b.at == "s" and not putFloor(b, s.x, s.z): floorBox(b)
		return
	if j.st == "box":
		if j.b.at == "s" and not is_same(s.get("_b"), j.b): s._job = null; return
		var p = boxPos(j.b)
		if p == null: s._job = null; return
		if go(s, p.x, p.y, v, dt): take(j.b, "s"); s._b = j.b; j.st = "shelf"
	elif j.st == "shelf":
		var p = stand(j.f, j.k)
		if p == null: release(s); return
		if not go(s, p.x, p.y, v, dt): return
		s.ang = atan2(j.f.x - s.x, j.f.z - s.z)
		if j.store:
			if not putRack(j.b, j.f) and not putFloor(j.b, s.x, s.z): floorBox(j.b)
			s._b = null; s._job = null; return
		s._w = s.get("_w", 0.0) + dt; s.work = true
		if s._w < .42 - s.lvl * .05: return
		s._w = 0.0
		if j.b.n and put(j.f, j.k, j.b.p): j.b.n -= 1; return
		if empty(j.b): s._b = null; s._job = null; return
		for f in S.furn:
			for k in f.get("slots", []).size():
				if f.slots[k].p == j.b.p and f.slots[k].n < cap(f, k, Datos.BY[j.b.p]) * .7 and stand(f, k) != null: j.f = f; j.k = k; return
		j.st = "back"
	else:
		var r = rackLibre(); var p: Vector2 = stand(r, 0) if r else Vector2(7, 1.6)
		if go(s, p.x, p.y, v, dt):
			if not r or not putRack(j.b, r): floorBox(j.b)
			emit("boxes"); s._b = null; s._job = null
func idle(s: Dictionary, v: float, dt: float) -> void:
	s._i = s.get("_i", 0.0) - dt
	if s._i <= 0 or s.get("_p") == null: s._i = 6 + rnd() * 8; var q := dim(); s._p = near(1 + rnd() * (q.x - 2), -1 - rnd() * (q.y - 2))
	go(s, s._p.x, s._p.y, v * .6, dt)
func autoOrder(days := 1.4) -> bool:
	var cart := {}; var left: float = S.money * .7
	for v in bills().values(): left -= v
	var free: int = 14 - S.boxes.size(); var ps := []
	for f in S.furn: free += Datos.FURN[f.k].get("rack", 0)
	free = maxi(free, 6) # con la vereda llena de hallazgos igual se repone lo que falta
	for p in products():
		var q: float = (stockOf(p.id) + boxedOf(p.id)) / float(p.box)
		if q < days: ps.append([q, p])
	ps.sort_custom(func(a, b): return a[0] < b[0])
	for e in ps:
		var c: int = cost(e[1]) * e[1].box
		if c <= left and cart.size() < free: cart[e[1].id] = 1; left -= c
	return order(cart) if cart.size() else false

# ---------- paso ----------
func tick(dt: float) -> void:
	nuevos = 0
	for t in S.truck.duplicate():
		t.t -= dt
		if t.t <= 0:
			sacar(S.truck, t)
			for id in t.cart:
				for i in t.cart[id]: dropBox(id, Datos.BY[id].box)
			emit("delivered"); emit("boxes")
	if S.phase == "open":
		S.t += dt * (CLOSE - OPEN) / DAY; spawnT -= dt
		if S.t >= CLOSE: S.t = float(CLOSE); S.phase = "closing"; emit("closing")
		elif spawnT <= 0:
			spawnT = minf(30, -log(1 - rnd() * .9999) / rate())
			if cust.size() < MAXC and raid == null: spawn()
	for c in cust: stepCust(c, dt)
	cust = cust.filter(func(c): return not c.gone); pa.tick(dt); stepFoes(dt)
	if S.phase == "closing" and cust.is_empty() and raid == null: S.phase = "closed"; pa.cerrado = false; emit("closed")
	for s in S.staff.duplicate(): stepStaff(s, dt)
	for r in regs():
		if auto(r): autoCash(r, dt, 1.9 * (1 - .07 * upg("lector")))
	if S.phase == "open": happy((52 - S.rep) * dt * .0004 - S.dirt.size() * dt * .0012)
	var n := cust.size(); var X := PackedFloat32Array(); var Z := PackedFloat32Array(); X.resize(n); Z.resize(n)
	for i in n: X[i] = cust[i].x; Z[i] = cust[i].z
	for i in n: # que no se encimen
		for j in range(i + 1, n):
			var x := X[i] - X[j]
			if x > .4 or x < -.4: continue
			var z := Z[i] - Z[j]; var d := x * x + z * z
			if d > .16 or d < 1e-6 or cust[i].st in ["pay", "pick"] or cust[j].st in ["pay", "pick"]: continue
			var l := sqrt(d); var k := (.4 - l) * .5 * minf(1, dt * 6) / l; _corre(cust[i], x * k, z * k); _corre(cust[j], -x * k, -z * k)
func _corre(o: Dictionary, dx: float, dz: float) -> void:
	var a := cel(o.x, o.z); var b := cel(o.x + dx, o.z + dz)
	if a == b or link(a, b): o.x += dx; o.z += dz
