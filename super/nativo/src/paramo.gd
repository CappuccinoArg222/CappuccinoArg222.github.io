extends RefCounted
## La vida del páramo: visitas y diálogos, bandos, rival, noches, apagones, goteras, huerta, cocina, taller, mascota y barrio.
## Todo lo que se guarda vive en s.S.px; lo que empieza con "_" es de la sesión.
const Datos := preload("res://src/datos.gd")
const E := preload("res://src/extra.gd")
const H := preload("res://src/historia.gd"); const Vida := preload("res://src/vida.gd")
const BASE := {"chat": 10, "fac": {"faro": 0, "cara": 0, "oxi": 0}, "pedF": null, "np": {}, "flags": {}, "fin": "", "mios": [], "semi": {"tomate": 0, "papa": 0, "zanahoria": 0, "lechuga": 0, "morron": 0, "cebolla": 0}, "masc": null, "armas": ["rayos"], "arma": "rayos", "tal": {}, "nafta": 1, "vendas": 1, "vida": 100.0, "barr": [0.0, 0.0], "minas": [], "barrio": 0, "riv": {"f": 40.0, "prox": 9, "guerra": 0, "tienta": null}, "refu": [], "trof": [], "obj": {}, "exp": {}, "salio": 0, "jefe": 0, "gote": [], "vis": 0,
	"dif": 1, "plus": 0, "rad": 0.0, "mut": [], "yodo": 0, "marca": null, "gus": null, "aviso": null, "airD": 0, "tema": "radio", "pres": [], "insp": 0, "suc": null, "sot": 0, "tapia": 3, "agu": 0, "tick": 0, "prem": [], "cuad": [], "pint": null, "sue": 0, "sueD": 0, "salF": false, "acom": null, "rec": {}}
const TABLERO := Vector3(1.75, 1.35, -.14); const ESPERA := [Vector2(2.1, -1.3), Vector2(5.9, -1.4), Vector2(2.4, -2.3)]
var s; var X: Dictionary; var amigos := []; var mascota = null; var fuegos := []; var apagon := 0.0; var golpes = null; var cerrado := false; var pico := 0.0; var _bien := 0.0; var charla = null; var yo = null; var presente := true; var blanco := 0; var bl_ag := false; var escudo := 1.0; var agenda := []; var nocheT := -1.0; var _t := 0.0; var _g := 0.0; var vi: Vida

func _init(sim) -> void:
	s = sim
	if not s.S.has("px"): s.S.px = {}
	X = s.S.px
	for k in BASE:
		if not X.has(k): X[k] = BASE[k].duplicate(true) if BASE[k] is Array or BASE[k] is Dictionary else BASE[k]
	_mascota(); vi = Vida.new(self)
func azar() -> float: return s.rnd()
func uno(a: Array) -> Variant: return a[mini(a.size() - 1, int(azar() * a.size()))]
func fac(k: String) -> int: return X.fac[k]
func nivel(k: String) -> int: return X.tal.get(k, 0)
func flag(k: String) -> bool: return X.flags.has(k)
func tiene(k: String) -> bool: return s.S.furn.any(func(f): return Datos.FURN[f.k].has(k))

# ---------- cómo pesa el mundo en las cuentas ----------
func k_cost() -> float: return (.94 if fac("cara") >= 30 else (1.06 if fac("cara") <= -30 else 1.0)) * (.95 if X.fin == "cara" else 1.0)
func k_luz() -> float: return (.8 if fac("faro") >= 30 else (1.2 if fac("faro") <= -30 else 1.0)) * (.7 if X.fin == "faro" else 1.0) * (.5 if flag("reactor") else 1.0)
func k_asalto() -> float: return (.5 if fac("oxi") >= 30 else (1.35 if fac("oxi") <= -30 else 1.0)) * (.5 if X.fin == "oxi" else 1.0) * vi.dif()[3]
func k_gente() -> float: return (1 + .04 * X.barrio + (.1 if X.fin == "barrio" else 0.0)) * (.82 if X.riv.guerra > 0 and not barato() else 1.0) * (0.0 if pico > 0 or cerrado else 1.0) * (.75 if apagon > 0 else 1.0) * vi.k_gente()
func barato() -> bool: # promedio de lo que tenés en venta contra el mercado
	var n := 0; var a := 0.0
	for p in s.products(): a += s.S.price[p.id] / float(s.market(p)); n += 1
	return n > 0 and a / n <= 1.02
func quiere(k: String, d: int) -> void:
	X.fac[k] = clampi(X.fac[k] + d, -100, 100)
	if d > 6: var r: String = E.FAC[k].rival; X.fac[r] = clampi(X.fac[r] - d / 4, -100, 100)

# ---------- premios ----------
func da(d: Dictionary) -> String: # devuelve un resumen corto de lo que se ganó
	var o := []
	for k in d:
		var v: Variant = d[k]
		match k:
			"plata": s.earn(v, false); o.append("+ " + Datos.pesoK(v))
			"chat": X.chat += v; o.append("+%d chatarra" % v)
			"xp": s.gain(v)
			"rep": s.happy(v); o.append(("+%d" if v > 0 else "%d") % v + " de fama")
			"fac":
				for f in v: quiere(f, v[f]); o.append("%s %+d" % [E.FAC[f].name, v[f]])
			"semi":
				for f in v: X.semi[f] += v[f]; o.append("%d semillas de %s" % [v[f], E.SEMI[f].to_lower()])
			"vendas", "nafta", "yodo": X[k] += v; o.append("+%d %s" % [v, k])
			"flag": X.flags[v] = s.S.day
			"obj": X.mios.append(v); o.append(E.OBJ[v][0])
			"masc": X.masc = {"tipo": v, "nombre": "Tuco" if v == "perro" else "Chispa", "am": 30}; _mascota(); o.append(X.masc.nombre + " se queda con vos")
			"taller", "taller2": _fabrica(v); o.append(E.TALLER.filter(func(e): return e[0] == v)[0][1])
			"riv": X.riv.f = maxf(0, X.riv.f + v); o.append("El Mercado Cenit pierde fuerza")
			"barrio": s.stat("vecinos")
			"trof":
				if not X.trof.has(v): X.trof.append(v)
	return " · ".join(o)

# ---------- visitas ----------
func paso(id: String) -> Variant: # la próxima charla de un personaje, si ya puede venir
	var e: Dictionary = X.np.get(id, {"paso": 0, "dia": -99}); var ps: Array = H.P[id].pasos
	if e.paso >= ps.size(): return null
	var p: Dictionary = ps[e.paso]
	return p if s.S.lvl >= p.lvl and s.S.day >= e.dia + p.gap and p.get("req", []).all(func(f): return flag(f)) else null
func dia(primero := false) -> void: # empieza un día
	amigos = []; charla = null; fuegos = []; X.gote = []; apagon = 0; golpes = null; cerrado = false; nocheT = -1; agenda = []; X.vida = minf(100, X.vida + 60); vi.dia(primero)
	if primero: return
	agendar(); _dia()
func agendar() -> void:
	agenda = []; var L: int = s.S.lvl; var ps: Array = H.P.keys().filter(func(k): return paso(k) != null); ps.sort_custom(func(a, b): return X.np.get(a, {}).get("vino", -99) < X.np.get(b, {}).get("vino", -99)); var t := 510.0
	for k in ps.slice(0, 2): agenda.append([t + azar() * 60, k]); t += 170
	if flag("trueque") and azar() < .75: agenda.append([560 + azar() * 380, "trueque"])
	if L >= 5 and X.pedF == null and azar() < .4: agenda.append([540 + azar() * 300, "bando"])
	if L >= 6 and azar() < (.05 if fac("faro") >= 30 else .16): agenda.append([700 + azar() * 420, "apagon"])
	if s.S.event and s.S.event.has("storm"): agenda.append([600 + azar() * 300, "pico"])
	vi.agendar(agenda); agenda = agenda.filter(func(e): return e[0] > s.S.t)
func _dia() -> void:
	if flag("cayo"): gano() # quedó sin elegir quién se queda con el Cenit
	elif flag("final") and X.fin == "" and not flag("huyo"): s.S.raidAt = 720; s.S.raidBoss = true
	if X.pedF:
		X.pedF.d -= 1
		if X.pedF.d <= 0: quiere(X.pedF.f, -6); s.emit("msg", E.FAC[X.pedF.f].name + " se cansaron de esperar su pedido"); X.pedF = null
	_rival(); _plantas_noche()
	if X.masc and azar() < .5 + X.masc.am / 250.0: var n := 2 + int(azar() * 5); X.chat += n; s.emit("msg", "%s trajo %d de chatarra" % [X.masc.nombre, n])
func llega(que: String) -> void:
	if que == "apagon": corta(); return
	if que == "bestia": vi.llega_bestia(); return
	if que == "pico": pico = 85; _bien = 0; s.emit("pico", true); return
	if amigos.any(func(a): return a.get("np") == que): return
	var sd := int(azar() * 900000); var a := {"id": s.nid(), "np": que, "seed": sd, "kind": "amigo", "x": -7.0 if azar() < .5 else 20.0, "z": 2.0, "ang": 0.0, "st": "in", "say": "", "habla": false, "t": 0.0, "lug": 0, "mov": false}
	var usados := amigos.map(func(b): return b.lug); a.lug = [0, 1, 2].filter(func(i): return not usados.has(i)).front() if usados.size() < 3 else 0
	if H.P.has(que): a.look = H.P[que].look; a.alto = H.P[que].alto; a.name = H.P[que].name
	elif vi.nace(a, que): pass
	elif que == "trueque": a.o = uno(E.OBJ.keys()); a.f = azar() < .42; a.name = uno(Datos.NAMES); a.ofrece = true; var p: Dictionary = uno(s.products().filter(func(q): return s.stockOf(q.id) + s.boxedOf(q.id) > 0) if s.products().any(func(q): return s.stockOf(q.id) + s.boxedOf(q.id) > 0) else s.products()); a.p = p.id; a.n = clampi(roundi(E.OBJ[a.o][1] * (.35 + azar() * .3) / s.market(p)), 2, 24); a.vio = 0.0; a.rega = false
	elif que == "bando": a.fac = uno(E.FAC.keys()); a.name = E.FAC[a.fac].name; a.look = {"cuerpo": uno(["hombre", "mujer", "grande"]), "piel": "#bd8660", "ropa": E.FAC[a.fac].c, "pan": "#454e5c", "bota": "#2e2a26", "pelo": "#2a1c14", "barba": .4, "ojos": 0.0, "l": [[{"faro": "casco", "cara": "sombrero", "oxi": "craneo"}[a.fac], 7, E.FAC[a.fac].c if a.fac != "oxi" else "#ffffff"], ["mochila", 6]]}
	elif que == "buho": a.name = "El Búho"; a.look = {"cuerpo": "hombre", "piel": "#d9a57e", "ropa": "#2e2a2e", "pan": "#26242a", "bota": "#1a1815", "pelo": "#1a1a1e", "barba": 1.0, "ojos": 1.0, "l": [["capucha", 7, "#2a262a"], ["bufanda", 8, "#4a2f4a"], ["mochila", 6]]}; a.of = _ofertas()
	amigos.append(a); s.emit("visita", a)
func _paso_amigo(a: Dictionary, dt: float) -> void:
	a.t += dt; a.habla = charla != null and charla.v == a and charla.s < charla.t.length() / 16.0
	if a.st == "in":
		var p: Vector2 = s.near(ESPERA[a.lug].x, ESPERA[a.lug].y)
		if s.go(a, p.x, p.y, 1.25, dt, .15): a.st = "espera"; a.t = 0; s.emit("espera", a)
	elif a.st == "ronda": vi.ronda(a, dt)
	elif a.st == "espera":
		var u = cerca(a.x, a.z)
		if u != null and Vector2(u.x - a.x, u.y - a.z).length() < 5: a.ang = atan2(u.x - a.x, u.y - a.z)
		a.saluda = a.t < 4 and charla == null
		if a.t > 160 and (charla == null or charla.v != a): a.st = "out"; a.say = ""
	elif s.go(a, -7.4 if a.seed % 2 else 21.5, 2.2, 1.25, dt, .5): a.gone = true

# ---------- diálogos: charla = {v, quien, t, ops: [[texto, Callable, activo]]} ----------
func hablar(v: Dictionary) -> void:
	if v.st != "espera": return
	v.saluda = false; s.stat("charlas")
	if H.P.has(v.np): _historia(v)
	elif v.np == "trueque": _trueque(v)
	elif v.np == "bando": _bando(v)
	elif v.np == "buho": _buho(v)
	else: vi.habla(v)
func _dice(v: Dictionary, t: String, ops := []) -> void: charla = {"v": v, "s": 0.0, "quien": v.name, "of": H.P[v.np].of if H.P.has(v.np) else v.ofi if v.has("ofi") else {"trueque": "Viajero", "bando": "Mensajero", "buho": "Mercado negro", "fin": "Todo el barrio en la puerta"}[v.np], "t": t, "ops": ops if ops.size() else [["Hasta luego", chau.bind(v), true]]}; s.emit("charla")
func chau(v: Dictionary) -> void: charla = null; v.st = "out"; v.ofrece = false; s.emit("charla")
func despues() -> void: charla = null; s.emit("charla")
func tengo(k: String) -> int:
	if k == "$": return s.S.money
	if k == "#": return X.chat
	if k == "%": return s.S.furn.reduce(func(a, f): return a + (int(f.pl[1]) if f.has("pl") else 0), 0)
	if k.begins_with("@"): return X.obj.get(k.substr(1), 0)
	return s.stockOf(k) + s.boxedOf(k)
func sacar(k: String, n: int) -> void: # de la góndola primero, después de las cajas
	if k == "$": s.S.money -= n; return
	if k == "#": X.chat -= n; return
	if k.begins_with("@"): X.obj[k.substr(1)] = X.obj.get(k.substr(1), 0) - n; return
	if k == "%":
		for f in s.S.furn:
			if f.has("pl"): var q: int = mini(n, f.pl[1]); f.pl[1] -= q; n -= q
		return
	for f in s.S.furn:
		for q in f.get("slots", []):
			if q.p == k and n > 0: var m: int = mini(n, q.n); q.n -= m; n -= m
	for b in s.S.boxes.duplicate():
		if b.p == k and n > 0 and b.at != "h": var m: int = mini(n, b.n); b.n -= m; n -= m; s.empty(b)
	s.emit("items"); s.emit("boxes")
func nombre(k: String) -> String: return {"$": "pesos", "#": "chatarra", "%": "platos calientes"}.get(k, E.LUGAR[k.substr(1)].obj.to_lower() if k.begins_with("@") else (Datos.BY[k].name.to_lower() if Datos.BY.has(k) else k))
func lista(d: Dictionary) -> String: return ", ".join(d.keys().map(func(k): return "%d de %s" % [d[k], nombre(k)] if not k.begins_with("@") else nombre(k)))
func _alcanza(d: Dictionary) -> bool: return d.keys().all(func(k): return tengo(k) >= d[k])
func _historia(v: Dictionary) -> void:
	var p: Variant = paso(v.np)
	if p == null: _dice(v, "Todo tranquilo por ahora. Nos vemos."); return
	var ops := []
	if p.has("pide"):
		for q in [p.pide, p.get("alt")]:
			if q: ops.append(["Dar " + lista(q), _cumple.bind(v, p, q), _alcanza(q)])
		ops.append(["Ahora no tengo", _espera_charla.bind(v), true])
	else:
		for o in p.ops: ops.append([o[0], _elige.bind(v, p, o), true])
	_dice(v, p.t, ops)
func _avanza(v: Dictionary) -> void: var e: Dictionary = X.np.get(v.np, {"paso": 0, "dia": 0}); X.np[v.np] = {"paso": e.paso + 1, "dia": s.S.day, "vino": s.S.day}
func _cumple(v: Dictionary, p: Dictionary, q: Dictionary) -> void:
	if not _alcanza(q): return
	for k in q: sacar(k, q[k])
	_avanza(v); s.stat("favores"); var r := da(p.da); _dice(v, p.si + ("\n\n" + r if r else "")); s.emit("favor")
func _elige(v: Dictionary, p: Dictionary, o: Array) -> void:
	if o[2].has("repite"): X.np[v.np] = {"paso": X.np.get(v.np, {"paso": 0}).paso, "dia": s.S.day}; _dice(v, o[1]); return
	_avanza(v); var r := da(o[2]); _dice(v, o[1] + ("\n\n" + r if r else "")); s.emit("favor")
func _espera_charla(v: Dictionary) -> void: var e: Dictionary = X.np.get(v.np, {"paso": 0, "dia": -99}); e.vino = s.S.day; X.np[v.np] = e; _dice(v, "No hay apuro. Paso otro día.")
# trueque: el objeto se examina de cerca y se ven las pistas
func _trueque(v: Dictionary) -> void:
	var o: Array = E.OBJ[v.o]; var ya: bool = tengo(v.p) >= v.n; var t: String = "Te cambio esto: %s. Pido %d de %s." % [o[0].to_lower(), v.n, nombre(v.p)]; t += "\n\n" + ("Agarralo y acercalo a tus ojos para revisarlo." if v.vio < 1 else "Lo que viste:\n· " + "\n· ".join((o[3] if v.f else o[2]).slice(0, int(v.vio))))
	_dice(v, t, [["Trato hecho", _acepta.bind(v), ya], ["Bajame un poco", _regatea.bind(v), not v.rega], ["Es trucho", _acusa.bind(v), v.vio >= 1], ["No, gracias", chau.bind(v), true]])
func mira(v: Dictionary, dt: float) -> void: # mirar de cerca lo que ofrece
	var a := int(v.vio); v.vio = minf(3, v.vio + dt * .75)
	if int(v.vio) != a:
		s.emit("pista")
		if charla and charla.v == v: _trueque(v)
func _acepta(v: Dictionary) -> void:
	if tengo(v.p) < v.n: return
	sacar(v.p, v.n); s.stat("tratos")
	if v.f: s.gain(5); _dice(v, "¡Un placer! …Mejor me voy rápido.\n\nEra una imitación. Sirve para chatarra: +4."); X.chat += 4
	else: X.mios.append(v.o); s.gain(30); _dice(v, "Cuidalo, que tiene historia.\n\nEs auténtico y vale %s. Está en tu refugio." % Datos.pesoK(E.OBJ[v.o][1]))
	v.ofrece = false; s.emit("cash")
func _regatea(v: Dictionary) -> void:
	v.rega = true
	if azar() < .62: v.n = maxi(1, roundi(v.n * .72)); _trueque(v); charla.t = "Está bien, está bien.\n\n" + charla.t
	else: _trueque(v); charla.t = "Ese es el precio, jefe.\n\n" + charla.t
func _acusa(v: Dictionary) -> void:
	if v.f: s.stat("tratos"); X.chat += 8; s.gain(25); s.happy(1); _dice(v, "Bueno, bueno, no grites. Quedate con esto y no digas nada.\n\n+8 chatarra · +1 de fama")
	else: s.happy(-1.5); _dice(v, "¿Trucho? ¡Era de mi abuelo! Me voy a otro lado.\n\nEra auténtico. −1 de fama")
	v.ofrece = false
# bandos: pedidos con plazo
func _bando(v: Dictionary) -> void:
	var f: Dictionary = E.FAC[v.fac]; var p: Dictionary = uno(s.products()); var n := clampi(roundi((9000 + s.S.lvl * 900) / float(s.market(p))), 4, 40); var pago := roundi(n * s.market(p) * 1.35 / 100.0) * 100
	_dice(v, "Vengo de parte de %s. Necesitamos %d de %s en tres días. Pagamos %s." % [f.name, n, p.name.to_lower(), Datos.pesoK(pago)], [["Contá conmigo", func(): X.pedF = {"f": v.fac, "p": p.id, "n": n, "d": 3, "pago": pago}; _dice(v, "Bien. Cuando lo tengas, entregalo desde la tableta, en Páramo."), X.pedF == null], ["No puedo", func(): quiere(v.fac, -2); _dice(v, "Lástima. Lo voy a comentar."), true]])
func entrega() -> bool:
	var p = X.pedF
	if p == null or tengo(p.p) < p.n: return false
	sacar(p.p, p.n); s.earn(p.pago, false); quiere(p.f, 12); s.gain(60 + s.S.lvl * 4); s.stat("favores"); X.pedF = null; s.emit("cash"); return true
# mercado negro
func _ofertas() -> Array:
	var L: int = s.S.lvl; var o := [["Bolsa de semillas surtidas", 1800, {"semi": {uno(E.SEMI.keys()): 4}}], ["Chatarra fina, 30 kilos", 6000, {"chat": 30}], ["Tres vendas y un bidón", 2500, {"vendas": 3, "nafta": 1}]]; var k: String = uno(E.OBJ.keys()); o.append([E.OBJ[k][0] + ", auténtico", roundi(E.OBJ[k][1] * .8), {"obj": k}])
	if X.riv.f > 0: o.append(["Rumores contra el Cenit", 12000 + L * 500, {"riv": -10, "fac": {"faro": -4}}])
	var r := []
	while r.size() < 3: var q: Array = uno(o); o.erase(q); r.append(q)
	return r
func _buho(v: Dictionary) -> void:
	var ops := []
	for q in v.of: ops.append(["%s · %s" % [q[0], Datos.pesoK(q[1])], _compra_buho.bind(v, q), s.S.money >= q[1]])
	var ve: Array = X.mios.duplicate()
	if ve.size(): var o: String = ve[0]; ops.append(["Vender %s · %s" % [E.OBJ[o][0].to_lower(), Datos.pesoK(E.OBJ[o][1])], func(): X.mios.erase(o); X.refu = X.refu.map(func(z): return "" if z == o and not X.mios.has(o) else z); s.earn(E.OBJ[o][1], false); s.emit("cash"); _buho(v), true])
	ops.append(["Buenas noches", chau.bind(v), true]); _dice(v, "Shhh. Mirá rápido y elegí. Yo no estuve acá.", ops)
func _compra_buho(v: Dictionary, q: Array) -> void:
	if s.S.money >= q[1]: s.pay(q[1], "varios"); v.of.erase(q); var r := da(q[2]); s.emit("cash"); _buho(v); charla.t = "Buena elección. " + r

# ---------- Mercado Cenit, el súper rival ----------
func _rival() -> void:
	var r: Dictionary = X.riv
	if r.tienta != null: # no se igualó la oferta
		for e in s.S.staff:
			if e.id == r.tienta: s.fire(e); s.emit("msg", e.name + " se fue a trabajar al Mercado Cenit"); break
		r.tienta = null
	r.guerra = maxi(0, r.guerra - 1); r.f = clampf(r.f + .5 - (.8 if s.S.rep > 75 else 0.0) - X.barrio * .1, 0, 100)
	if s.S.lvl < 8 or r.f <= 0 or s.S.day < r.prox or X.fin != "": return
	r.prox = s.S.day + 5 + int(azar() * 5); var q := azar()
	if q < .4: r.guerra = 3; s.emit("msg", "GUERRA DE PRECIOS\nEl Cenit bajó todo por 3 días. Bajá tus precios al mercado o perdés gente")
	elif q < .7 and s.S.staff.filter(func(e): return not e.has("bot")).size(): r.tienta = uno(s.S.staff.filter(func(e): return not e.has("bot"))).id; s.emit("msg", "El Cenit le ofrece trabajo a tu gente\nIgualá la oferta hoy, en Páramo")
	else:
		for i in 3: s.addFoe("bug")
		for i in 3: s.S.dirt.append({"id": s.nid(), "x": 1 + azar() * (s.dim().x - 2), "z": -1 - azar() * (s.dim().y - 2), "s": 1.0})
		s.emit("msg", "SABOTAJE\nAlguien entró de noche: bichos y mugre por todos lados")
func iguala() -> int:
	for e in s.S.staff:
		if e.id == X.riv.tienta: return s.wage(e) * 6
	return 0
func paga_iguala() -> void:
	var c := iguala()
	if c and s.S.money >= c: s.pay(c, "personal"); X.riv.tienta = null; s.emit("cash")

# ---------- luz, noche y tormenta ----------
func corta() -> void:
	if apagon <= 0 and s.raid == null and vi.bes == null: apagon = 100; _g = 0; s.emit("apagon")
func arranca(dt: float) -> void: # tirar de la soga del generador, cerca de la puerta
	if apagon <= 0: return
	if X.nafta < 1: s.emit("sin_nafta"); return
	_g += dt
	if _g > 2.6: X.nafta -= 1; apagon = 0; s.gain(20); s.emit("luz")
func _noche(dt: float) -> void:
	if s.S.phase != "closed" or s.S.lvl < 3 or nocheT == -2: return
	if nocheT == -1: nocheT = 14 + azar() * 10 if azar() < .55 else -2.0; return
	nocheT -= dt
	if nocheT > 0: return
	nocheT = -2
	if flag("buho") and azar() < .5: llega("buho")
	elif s.S.lvl >= 5: golpes = {"t": 0.0, "ag": 0.0, "pul": 0.0}; s.emit("golpes")
func traba(dt: float) -> void:
	if golpes: golpes.pul = .25; golpes.ag += dt
func _golpes(dt: float) -> void:
	golpes.t += dt; golpes.pul -= dt; var ag: float = golpes.ag
	if ag >= 7: golpes = null; s.stat("persiana"); X.chat += 5; s.gain(25 + s.S.lvl); s.happy(1); s.emit("persiana", true); s.checkGoals()
	elif golpes.t > 17: # entraron
		golpes = null; s.emit("persiana", false); s.startRaid(2 + s.S.lvl / 12)
func _goteras(dt: float) -> void:
	var st: float = s.S.event.get("storm", 0) if s.S.event else 0.0
	if st <= 0 or s.S.phase != "open": return
	if X.gote.size() < 2 + s.S.exp / 4 and azar() < dt * .05: var p: Vector2 = s.near(1 + azar() * (s.dim().x - 2), -1.5 - azar() * (s.dim().y - 3)); X.gote.append({"id": s.nid(), "x": p.x, "z": p.y, "b": 0, "n": 0.0}); s.emit("gotera")
	for g in X.gote:
		g.n += dt
		if g.b and g.n > 45: g.n = 45.0
		if (not g.b and g.n > 14) or (g.b and g.n >= 45 and azar() < dt * .1):
			if not g.b: g.n = 0
			if s.S.dirt.size() < 12: s.S.dirt.append({"id": s.nid(), "x": g.x + azar() * .4 - .2, "z": g.z + azar() * .4 - .2, "s": 1.0})
	if pico <= 0: return
	pico -= dt
	if cerrado: _bien += dt; s.happy(dt * .012 * minf(8, s.cust.size())) # los que quedaron adentro están a salvo y compran
	else:
		s.happy(-dt * .05)
		if azar() < dt * .12 and s.S.dirt.size() < 14: s.S.dirt.append({"id": s.nid(), "x": 3 + azar() * 2, "z": -.6 - azar() * 1.6, "s": 1.0})
	if pico <= 0:
		pico = 0; cerrado = false; s.emit("cierra", false); var bien := _bien > 60; s.emit("pico", false)
		if bien: s.happy(3); s.gain(30 + s.S.lvl * 3); s.stat("refugio"); s.emit("msg", "Pasó lo peor de la tormenta\nLos refugiados no se lo van a olvidar")
func balde(g: Dictionary) -> void:
	if not g.b: g.b = 1; g.n = 0.0; s.emit("balde")
	elif g.n > 8: g.n = 0.0; s.stat("baldes"); s.gain(5); s.happy(.3); s.emit("balde")
func persiana() -> void: # cerrar y abrir durante una tormenta
	if pico <= 0: return
	cerrado = not cerrado
	if cerrado:
		for c in s.cust:
			if c.z < 0:
				s.say(c, uno(["Gracias por el techo", "Acá me quedo", "¡Qué tormenta!"]))
				if c.list.size() < 6 and c.st == "next": c.list.append({"p": uno(s.products()).id, "n": 1})
	s.emit("cierra", cerrado)

# ---------- huerta ----------
func cantero(f: Dictionary, i: int) -> Dictionary:
	if not f.has("can"): f.can = [0, 1, 2, 3].map(func(_i): return {"s": "", "g": 0.0, "w": 0.0})
	return f.can[i]
func siembra(f: Dictionary, i: int) -> String: # devuelve error o ""
	var c := cantero(f, i); var ks: Array = X.semi.keys().filter(func(k): return X.semi[k] > 0)
	if ks.is_empty(): return "No tenés semillas: se consiguen con Nené, el Búho y explorando"
	var k: String = X._sem if X.has("_sem") and X.semi.get(X._sem, 0) > 0 else ks[0]; X.semi[k] -= 1; c.s = k; c.g = 0.0; c.w = 1.0; s.emit("planta"); return ""
func cosecha(f: Dictionary, i: int) -> Variant:
	var c := cantero(f, i)
	if c.g < 1: return null
	var h := {"p": c.s, "n": 4}
	if azar() < .55: X.semi[c.s] += 1 + int(azar() * 2)
	c.s = ""; c.g = 0.0; s.stat("cosechas"); s.gain(8); s.emit("planta"); s.checkGoals(); return h
func _plantas(dt: float) -> void:
	for f in s.S.furn:
		if f.has("can"):
			for c in f.can:
				if c.s: c.w = maxf(0, c.w - dt / 200); c.g = minf(1, c.g + (dt / 420 if c.w > 0 else 0.0))
func _plantas_noche() -> void:
	for f in s.S.furn:
		if f.has("can"):
			for c in f.can:
				if c.s and c.w > 0: c.g = minf(1, c.g + .25)

# ---------- cocina ----------
func olla(f: Dictionary) -> Dictionary:
	if not f.has("oll"): f.oll = {"r": 0, "i": {}, "t": 0.0}; f.pl = [0, 0]
	return f.oll
func falta(f: Dictionary) -> Dictionary:
	var o := olla(f)
	var d := {}
	for k in E.REC[o.r][1]:
		var n: int = E.REC[o.r][1][k] - o.i.get(k, 0)
		if n > 0: d[k] = n
	return d
func echa(f: Dictionary, id: String) -> bool:
	var o := olla(f)
	if o.t > 0 or not falta(f).has(id): return false
	o.i[id] = o.i.get(id, 0) + 1
	if falta(f).is_empty(): o.t = 24.0; s.emit("hierve", f)
	return true
func receta(f: Dictionary) -> String: # cambia de receta si la olla está vacía
	var o := olla(f)
	if o.t > 0: return "Revolvé para que salga antes"
	if o.i.size(): return "Falta " + lista(falta(f))
	for i in E.REC.size():
		o.r = (o.r + 1) % E.REC.size()
		if E.REC[o.r][3] <= s.S.lvl: break
	return ""
func _cocina(dt: float) -> void:
	for f in s.S.furn:
		if f.has("oll") and f.oll.t > 0:
			f.oll.t -= dt * (.25 if apagon > 0 else 1.0)
			if f.oll.t <= 0: f.oll.t = 0.0; f.oll.i = {}; f.pl = [f.oll.r, (f.pl[1] if f.pl[0] == f.oll.r else 0) + 6]; s.gain(12); s.emit("plato", f)
func come() -> void: # un cliente que pasa se tienta
	for f in s.S.furn:
		if f.has("pl") and f.pl[1] > 0: f.pl[1] -= 1; s.earn(E.REC[f.pl[0]][2]); s.stat("platos"); s.happy(.12); s.emit("come", f); return

# ---------- taller y barrio ----------
func puede(e: Array) -> bool: return X.chat >= e[3] * (1 + .5 * (nivel(e[0]) if e[5] < 6 else 0)) and s.S.money >= e[4] * 100
func chatarra(e: Array) -> int: return roundi(e[3] * (1 + .5 * (nivel(e[0]) if e[5] < 6 else 0)))
func tope(e: Array) -> bool: return (X[e[0]] >= e[5] if e[0] in ["vendas", "nafta", "yodo"] else (X.minas.size() >= e[5] if e[0] == "minas" else (false if e[0] in ["machete", "recortada", "b_pistola", "b_recortada"] else nivel(e[0]) >= e[5])))
func fabrica(e: Array) -> bool:
	if tope(e) or not puede(e): return false
	X.chat -= chatarra(e); s.pay(e[4] * 100, "varios"); _fabrica(e[0]); s.gain(10); s.emit("taller", e[1]); return true
func _fabrica(k: String) -> void:
	if k in ["vendas", "nafta", "yodo"]: X[k] += 1; return
	if k == "minas": X.minas.append([-4.5, 18.5, -2.5, 16.0][X.minas.size() % 4]); return
	if k in ["machete", "recortada", "b_pistola", "b_recortada"]: s.emit("fabricado", k); return
	X.tal[k] = nivel(k) + 1
	if k == "barr": X.barr = [hp_barr(), hp_barr()]
func hp_barr() -> float: return 6.0 + nivel("barr") * 6 if nivel("barr") else 0.0
func desarma(o: String) -> void:
	if X.mios.has(o): X.mios.erase(o); X.refu = X.refu.map(func(z): return "" if z == o and not X.mios.has(o) else z); X.chat += E.OBJ[o][1] / 600; s.emit("taller", "")
func vende(o: String) -> void:
	if X.mios.has(o): X.mios.erase(o); X.refu = X.refu.map(func(z): return "" if z == o and not X.mios.has(o) else z); s.earn(roundi(E.OBJ[o][1] * .7), false); s.emit("cash")
func obra() -> bool: # siguiente etapa del barrio
	if X.barrio >= E.BARRIO.size(): return false
	var b: Array = E.BARRIO[X.barrio]
	if s.S.lvl < b[4] or s.S.money < b[2] or X.chat < b[3]: return false
	s.pay(b[2], "local"); X.chat -= b[3]; X.barrio += 1; s.S.st.barrio = X.barrio; s.happy(6); s.gain(60 + b[4] * 6); s.emit("barrio", b[0]); s.checkGoals(); return true

# ---------- pelea: trampas, fuego y golpes al jugador ----------
func trampas(f: Dictionary, dt: float) -> bool: # true si algo lo frena en la vereda
	if f.kind == "bug" or f.st == "down" or f.z < 0 or f.st != "come": return false
	var i := 0 if f.x < 4 else 1; var bx: float = [-1.6, 13.4][i]; var ant: float = f.get("_ox", f.x); f._ox = f.x
	if nivel("puas") and absf(f.x - [-3.2, 15.2][i]) < .5 and not f.has("_pua"):
		f._pua = true
		s.hit(f, 1 + nivel("puas") * .8, "piernaL" if azar() < .5 else "piernaR")
		if f.st == "down": return true
	for x in X.minas:
		if absf(f.x - x) < .7:
			X.minas.erase(x); s.emit("mina", Vector3(x, 0, f.z))
			for g in s.foes.duplicate():
				if Vector2(g.x - x, g.z - f.z).length() < 2.6: s.hit(g, 5 + s.S.lvl * .12, uno(["piernaL", "piernaR", "brazoL", "brazoR"]), Vector3(g.x - x, 1, g.z - f.z).normalized(), true)
			break
	if X.barr[i] > 0 and (ant - bx) * (f.x - bx) <= .02 or (X.barr[i] > 0 and absf(f.x - bx) < .55):
		f.x = bx + (-.5 if i == 0 else .5); f.work = true; f.mov = false; f._gb = f.get("_gb", 0.0) + dt; f.ang = PI / 2 if i == 0 else -PI / 2
		if f._gb > .8: f._gb = 0.0; f.golpe = 1.0; X.barr[i] -= 3.0 if f.get("j") == "martillo" else 1.0; s.emit("barr", i)
		if X.barr[i] <= 0: X.barr[i] = 0.0; f.work = false; s.emit("rota", i)
		return true
	return false
func _cerco(dt: float) -> void:
	if not nivel("cerco") or s.raid == null: return
	_t += dt
	if _t < 5.5 - nivel("cerco"): return
	for f in s.foes:
		if f.kind != "bug" and f.st == "come" and f.z > .6 and absf(f.x - 4) < 4: _t = 0; s.emit("chispa", f); s.hit(f, 1 + nivel("cerco") * .7); return
func prende(x: float, z: float) -> void:
	if s.remoto: return # el fuego lo prende el anfitrión
	fuegos.append({"id": s.nid(), "x": x, "z": z, "s": 1.0, "k": "fuego"}); s.emit("fuego")
func _fuegos(dt: float) -> void:
	for q in fuegos: q.s = minf(1.4, q.s + dt * .03)
	if fuegos.size(): s.happy(-dt * .05 * fuegos.size())
	if fuegos.size() and azar() < dt * .25:
		for f in s.S.furn:
			for q in f.get("slots", []):
				if q.n > 0 and fuegos.any(func(u): return Vector2(u.x - f.x, u.z - f.z).length() < 1.4): q.n -= 1; s.emit("items"); return
func apaga(q: Dictionary, a: float) -> void:
	q.s -= a
	if q.s <= 0: s.sacar(fuegos, q); s.gain(6); s.stat("fuegos")
func cerca(x: float, z: float, agach := false) -> Variant: # el jugador más próximo; blanco dice cuál: 0 soy yo
	var b = yo if presente and X.vida > 0 else null; blanco = 0; bl_ag = agach
	for o in s.otros:
		if b == null or Vector2(o.p.x - x, o.p.y - z).length() < Vector2(b.x - x, b.y - z).length(): b = o.p; blanco = o.id; bl_ag = o.ag
	return b
func golpea(n: float, quien := 0) -> void: # le pegan a un jugador
	if quien: s.emit("pega", {"q": quien, "d": n}); return
	if yo == null or X.vida <= 0: return
	n *= vi.k_dano() * escudo; X.vida = maxf(0, X.vida - n); s.emit("dolor", n)
	if X.vida <= 0: s.emit("cae")
func venda() -> bool:
	if X.vendas < 1 or X.vida >= 100: return false
	X.vendas -= 1; X.vida = minf(100, X.vida + 40); s.emit("venda"); return true

# ---------- mascota ----------
func _mascota() -> void:
	mascota = null
	if X.masc: mascota = {"id": -7, "seed": 5, "kind": "mascota", "tipo": X.masc.tipo, "x": 4.6, "z": -1.6, "ang": 0.0, "st": "", "ladra": 0.0, "feliz": 0.0, "sienta": false, "to": null, "e": 0.0}
func mima(dt: float) -> void:
	if mascota: mascota.feliz = .5; X.masc.am = minf(100, X.masc.am + dt * 2.2); s.happy(dt * .02)
func _anda_mascota(dt: float) -> void:
	var m: Dictionary = mascota; m.ladra = maxf(0, m.ladra - dt); m.feliz = maxf(0, m.feliz - dt); m.e -= dt; var o = null
	if m.get("orden", "") != "": # lo que le pediste con la mano
		m.ot -= dt; var ord: String = m.orden if m.ot > 0 else ""; m.orden = ord
		if ord == "ven" and yo != null:
			var p: Vector2 = s.near(yo.x, yo.y); m.sienta = s.go(m, p.x, p.y, 2.4, dt, .9); m.ang = atan2(yo.x - m.x, yo.y - m.z) if m.sienta else m.ang; return
		if ord == "ataca":
			for f in s.foes:
				if f.kind != "bug" and f.st != "down" and (o == null or Vector2(f.x - m.x, f.z - m.z).length() < Vector2(o.x - m.x, o.z - m.z).length()): o = f
			if o:
				m.sienta = false
				if s.go(m, o.x, o.z, 2.9, dt, .8) and m.e < 0: m.e = .8; m.ladra = .5; s.hit(o, 1.0 + X.masc.am / 70.0, "canillaL" if azar() < .5 else "canillaR", Vector3(o.x - m.x, 0, o.z - m.z).normalized()); s.emit("ladra", m)
				return
	for c in s.cust:
		if c.st == "flee": o = c
	if o == null:
		for f in s.foes:
			if f.st != "down" and (o == null or f.kind != "bug"): o = f
	if o: # avisa y corre
		if m.ladra <= 0 and m.e < 0: m.ladra = .8; m.e = 2.2; s.emit("ladra", m)
		m.sienta = false
		if s.go(m, o.x, o.z, 2.3, dt, .9):
			if o.has("cart") and X.masc.am > 45 and m.e < 1.4: s.catchThief(o)
			elif o.get("kind") == "bug": s.hit(o, 1)
		return
	if m.feliz > 0:
		m.sienta = X.masc.am > 50
		if yo != null: m.ang = atan2(yo.x - m.x, yo.y - m.z)
	elif yo != null and Vector2(yo.x - m.x, yo.y - m.z).length() > 3.2: m.sienta = false; var a: Vector2 = Vector2(m.x - yo.x, m.z - yo.y).normalized() * 1.3 + yo; var p: Vector2 = s.near(a.x, a.y); s.go(m, p.x, p.y, 1.9, dt, .3)
	elif m.to and not s.go(m, m.to.x, m.to.y, .8, dt, .2): m.sienta = false
	elif m.e < 0: m.e = 5 + azar() * 9; m.sienta = azar() < .6; var q: Vector2 = (yo if yo != null else Vector2(m.x, m.z)) + Vector2(azar() - .5, azar() - .5) * 4; m.to = null if m.sienta else s.near(q.x, q.y)
	else: m.to = null

# ---------- paso ----------
func tick(dt: float) -> void:
	if charla: charla.s += dt
	vi.tick(dt)
	if s.S.phase == "open" and agenda.size() and s.raid == null:
		for e in agenda.duplicate():
			if s.S.t >= e[0]: agenda.erase(e); llega(e[1])
	for a in amigos: _paso_amigo(a, dt)
	amigos = amigos.filter(func(a): return not a.get("gone", false))
	if mascota: _anda_mascota(dt)
	if apagon > 0:
		apagon -= dt
		if azar() < dt * .06:
			for f in s.S.furn:
				if Datos.FURN[f.k].get("keep", "") in ["frio", "congelado"]:
					for q in f.slots:
						if q.n > 0: q.n -= 1; s.emit("items"); break
		if apagon <= 0: apagon = 0; s.emit("luz")
	if golpes: _golpes(dt)
	_noche(dt); _goteras(dt); _plantas(dt); _cocina(dt); _cerco(dt); _fuegos(dt)
	if s.raid == null and s.S.phase != "open" and nivel("barr"):
		for i in 2: X.barr[i] = minf(hp_barr(), X.barr[i] + dt * .5)
	if s.raid == null and X.vida > 0: X.vida = minf(100, X.vida + dt * 1.2)

# ---------- final de la historia ----------
func perdio() -> void: # si se escapa, Quiroga vuelve en unos días con otro plan: no asalta todos los días
	X.flags.erase("final"); X.np.quiroga = {"paso": H.P.quiroga.pasos.size() - 1, "dia": s.S.day, "vino": s.S.day}; s.emit("msg", "La Patrona se escapó\nQuiroga va a volver con otro plan")
func gano() -> void: # cayó La Patrona
	if X.fin != "": return
	X.flags.cayo = s.S.day; var v := {"np": "fin", "name": "El barrio", "st": "", "x": 4.0, "z": -2.5}; X.riv.f = 0.0; X.riv.guerra = 0
	_dice(v, H.FIN.t, H.FIN.ops.map(func(o): return [o[0], _final.bind(v, o), true]))
func _final(v: Dictionary, o: Array) -> void:
	X.fin = o[1]
	if o[1] in X.fac: quiere(o[1], 40)
	s.earn(800000, false); s.gain(2500); s.happy(15); X.trof.append("patrona") if not X.trof.has("patrona") else null; _dice(v, o[2] + "\n\nGracias por aguantar. El súper sigue abierto."); s.emit("final")
