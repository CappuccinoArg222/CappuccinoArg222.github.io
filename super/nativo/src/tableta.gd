extends "res://src/pantalla.gd"
## Tableta de gestión: seis grupos, y cada uno abre sus páginas.
const Sim := preload("res://src/sim.gd")
const Robot := preload("res://src/robot.gd"); const E := preload("res://src/extra.gd"); const H := preload("res://src/historia.gd")
const Ciudad := preload("res://src/ciudad.gd")
const GRUPOS := [["Negocio", [["inicio", "Resumen"], ["compras", "Comprar"], ["precios", "Precios"], ["licencias", "Licencias"], ["online", "Pedidos"], ["banco", "Banco"]]], ["Local", [["muebles", "Muebles"], ["local", "Ampliar"], ["mejoras", "Mejoras"], ["decorar", "Decorar"], ["marca", "Marca propia"]]], ["Gente", [["personal", "Empleados"], ["paramo", "Historia"], ["objetivos", "Objetivos"], ["extras", "Desafíos"]]], ["Ciudad", [["mapa", "Mapa"], ["taller", "Taller"], ["barrio", "Barrio"]]], ["Mi robot", [["robot", "Aspecto y pilas"], ["amigos", "Jugar con otros"]]], ["Ajustes", [["ajustes", "Ajustes"]]]]
var tab := "inicio"; var page := 0; var cart := {}; var cat := ""; var sum = null; var sure: Variant = null; var sim: Sim; var S: Dictionary
func pk(c: float) -> String: return Datos.pesoK(roundi(c))
func ps(c: int) -> String: return Datos.peso(c)
func ir(t: String) -> void: tab = t; page = 0; sucia = true
func pinta() -> void:
	sim = app.sim; S = sim.S; fondo(C.bg); draw_rect(Rect2(0, 0, 220, 800), col(C.side)); title("SÚPER APOCALIPSIS", 110, 38, 24, C.gold, "center", 200)
	var y := 64
	for g in GRUPOS: # el grupo abierto muestra sus páginas; los demás, un solo botón
		var on: bool = g[1].any(func(q): return q[0] == tab); var d := 0
		for q in g[1]: d += _cuantos(q[0])
		btn("g" + g[0], "", 10, y, 200, 62, ir.bind(g[1][0][0]), {"bg": C.gold if on else C.side2, "r": 12}); title(g[0], 28, y + 33, 30, C.dark if on else C.ink, "left", 150)
		if d and not on: rect(166, y + 17, 34, 28, C.red, 13); text(d, 183, y + 32, 18, "#ffffff", "center", 30, 700)
		y += 68
		if on and g[1].size() > 1:
			for q in g[1]:
				var s2: bool = q[0] == tab; btn("t" + q[0], "", 24, y, 186, 46, ir.bind(q[0]), {"bg": C.bg if s2 else C.side, "r": 10}); text(q[1], 42, y + 24, 21, C.gold if s2 else C.ink, "left", 130, 700); d = _cuantos(q[0]); y += 49
				if d: rect(172, y - 40, 32, 26, C.red, 12); text(d, 188, y - 26, 17, "#ffffff", "center", 28, 700)
			y += 8
	rect(236, 14, 1028, 62, C.card); title(pk(S.money), 256, 46, 36, C.red if S.money < 0 else C.green); text("Día %d" % S.day, 520, 46, 24, C.ink, "left", 120, 700); text(reloj(S.t), 640, 46, 24, C.soft); text("Nivel %d" % S.lvl, 750, 46, 24, C.ink, "left", 120, 700); rect(868, 36, 200, 20, C.line, 10); rect(868, 36, maxf(20, 200 * S.xp / Datos.need(S.lvl)), 20, C.gold, 10)
	text("Fama %d %%" % roundi(S.rep), 1090, 46, 22, C.green if S.rep > 60 else (C.ink if S.rep > 35 else C.red), "left", 110); btn("x", "X", 1206, 20, 50, 50, func(): app.cerrar_tableta(), {"bg": C.red, "px": 26})
	if sum: resumen()
	else: call(tab)
func _cuantos(k: String) -> int: return S.orders.size() if k == "online" else (Datos.LIC.filter(func(l): return not S.lic.has(l.id) and l.lvl <= S.lvl and l.cost <= S.money).size() if k == "licencias" else _aviso(k))
func head(t: String, s := "") -> void:
	title(t, 240, 110, 40, C.gold)
	if s: text(s, 1256, 110, 20, C.soft, "right", 700)
func lista(a: Array, per: int, fn: Callable) -> void:
	var P := maxi(1, ceili(a.size() / float(per))); page = mini(page, P - 1)
	if P > 1: btn("pa", "<", 1000, 744, 76, 46, func(): page -= 1, {"bg": C.side2, "on": page > 0}); text("%d / %d" % [page + 1, P], 1128, 768, 22, C.ink, "center"); btn("pn", ">", 1180, 744, 76, 46, func(): page += 1, {"bg": C.side2, "on": page < P - 1})
	for i in mini(per, a.size() - page * per): fn.call(a[page * per + i], i)
func icono(p: Dictionary, x: float, y: float, s: float) -> void: draw_texture_rect_region(app.mundo.textura("atlas"), Rect2(x, y, s, s), Rect2((int(p.i) % 10) * 204.8, (int(p.i) / 10) * 204.8, 204.8, 204.8))
func cats() -> Array: # catálogo filtrado por licencia
	var own: Array = Datos.LIC.filter(func(l): return S.lic.has(l.id)); var many := own.size() > 8
	if cat and not S.lic.has(cat): cat = ""
	var W := minf(118, 1016.0 / (own.size() + 1) - 6); var L := [{"id": "", "name": "Todo", "color": C.side2}] + own
	for i in L.size():
		var l: Dictionary = L[i]; var x := 240 + i * (W + 6); var on: bool = cat == l.id; btn("c" + l.id, "" if many and l.id else l.name.split(" ")[0], x, 132, W, 48, func(): cat = l.id; page = 0, {"bg": C.gold if on else l.color, "fg": C.dark if on else "#ffffff", "px": 17, "r": 10})
		if many and l.id:
			for p in Datos.PROD:
				if p.lic == l.id: icono(p, x + W / 2 - 20, 136, 40); break
	if cat: title(Datos.lic(cat).name, 390, 112, 28, C.soft)
	return sim.products().filter(func(p): return not cat or p.lic == cat)

func inicio() -> void:
	var t: Dictionary = S.today; var fase: String = S.phase; head("Tu supermercado", {"pre": "Cerrado: prepará todo con calma, el reloj no corre", "open": "%d clientes ahora" % sim.cust.size(), "closing": "Cerrando: terminá de atender", "closed": "Jornada terminada"}[fase])
	if fase == "pre": btn("open", "Abrir el súper", 240, 140, 330, 76, func(): app.abrir(), {"px": 30})
	elif fase == "closed": btn("end", "Cerrar el día", 240, 140, 330, 76, func(): app.cerrar_dia(), {"px": 30, "bg": C.blue})
	else: rect(240, 140, 330, 76, C.card); text(reloj(S.t) + " de 21:00", 405, 178, 28, C.ink, "center", 300, 700)
	rect(586, 140, 670, 76, "#5a4318" if S.event else C.card); text(S.event.t if S.event else "Día normal", 606, 164, 25, C.ink, "left", 630, 700); text(S.event.d if S.event else "Sin novedades en el barrio", 606, 195, 20, C.soft, "left", 630)
	var L := [["Ventas de hoy", pk(t.get("rev", 0))], ["Clientes", t.get("cust", 0)], ["Se fueron sin pagar", t.get("lost", 0)], ["Lo vieron caro", t.get("pricey", 0)], ["No encontraron", t.get("missing", 0)]]
	for i in 5: var x := 240 + i * 205; rect(x, 232, 196, 100, C.card); text(L[i][0], x + 16, 258, 17, C.soft, "left", 170); title(L[i][1], x + 16, 300, 34, C.red if i > 1 and L[i][1] else C.ink, "left", 170)
	if S.tut < Datos.TUT.size(): rect(240, 348, 1016, 110, C.side); text("Primeros pasos %d de %d" % [S.tut + 1, Datos.TUT.size()], 262, 372, 18, C.gold, "left", 500, 700); title(Datos.TUT[S.tut][0], 262, 405, 30, "#ffffff", "left", 780); text(Datos.TUT[S.tut][1], 262, 438, 20, "#e0d2a8", "left", 780); btn("sk", "Saltar guía", 1080, 376, 156, 54, func(): S.tut = 99, {"bg": C.side2, "px": 19})
	else:
		var l = null
		for q in Datos.LIC:
			if not S.lic.has(q.id): l = q; break
		rect(240, 348, 1016, 110, C.card); text("Próxima meta", 262, 374, 18, C.soft); title("Licencia de %s: nivel %d, %s" % [l.name, l.lvl, pk(l.cost)] if l else ("Tu súper es leyenda en todo el páramo" if S.won else "Llegá al nivel %d con el local completo" % Datos.LAST), 262, 415, 30, C.ink, "left", 970)
	text("Últimos días", 240, 490, 22, C.ink, "left", 300, 700); var H: Array = S.hist.slice(-14); var mx := 1.0; rect(240, 510, 640, 220, C.card)
	for q in H: mx = maxf(mx, q.rev)
	for i in H.size():
		var q: Dictionary = H[i]; var x := 262 + i * 43; var a: float = 150 * q.rev / mx; var n: float = 150 * maxf(0, q.net) / mx
		if a > 1: rect(x, 690 - a, 30, a, "#7d7a45", 5)
		if n > 1: rect(x, 690 - n, 30, n, C.green, 5)
		text(q.day, x + 15, 708, 14, C.soft, "center")
	if H.is_empty(): text("Acá vas a ver ventas (claro) y ganancia (verde)", 560, 620, 20, C.soft, "center", 600)
	rect(896, 510, 360, 220, C.card); text("Por acabarse en góndola", 914, 536, 19, C.soft, "left", 330, 700); var low := sim.products().map(func(p): return [sim.stockOf(p.id), p]); low.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(5, low.size()): var p: Dictionary = low[i][1]; text(p.name, 914, 570 + i * 32, 19, C.ink, "left", 190); text("%d + %d en cajas" % [low[i][0], sim.boxedOf(p.id)], 1240, 570 + i * 32, 17, C.soft if low[i][0] else C.red, "right", 150)

func compras() -> void:
	var L := cats(); var tot := sim.cartCost(cart); head("Compras", "Una caja por toque. Llegan a la vereda en unos segundos")
	lista(L, 10, func(p, i):
		var x: int = 240 + (i % 2) * 512; var y: int = 188 + (i / 2) * 100; var n: int = cart.get(p.id, 0); var k: float = S.mk[p.id]; rect(x, y, 504, 92, C.card); icono(p, x + 8, y + 8, 76); text(p.name, x + 96, y + 24, 22, C.ink, "left", 240, 700); text("%s · caja de %d" % [ps(sim.cost(p) * p.box), p.box], x + 96, y + 50, 18, C.green if k < .92 else (C.red if k > 1.1 else C.soft), "left", 240); text("Góndola %d · cajas %d" % [sim.stockOf(p.id), sim.boxedOf(p.id)], x + 96, y + 74, 16, C.soft, "left", 240)
		btn("m" + p.id, "−", x + 346, y + 20, 48, 52, func(): _menos(p.id, n), {"bg": C.off, "fg": C.ink, "on": n > 0, "px": 30}); title(n, x + 416, y + 47, 30, C.green if n else C.soft, "center"); btn("p" + p.id, "+", x + 440, y + 20, 54, 52, func(): cart[p.id] = n + 1, {"px": 30}))
	rect(240, 692, 1016, 46, "#35321f", 12); text("Total " + ps(tot), 258, 716, 24, C.red if tot > S.money else C.ink, "left", 330, 700); btn("auto", "Llenar con lo que falta", 610, 693, 270, 44, func(): _llenar(L, tot), {"bg": C.blue, "px": 19, "r": 10}); btn("clr", "Vaciar", 890, 693, 110, 44, func(): cart = {}, {"bg": C.mute, "px": 19, "r": 10, "on": tot > 0}); btn("buy", "Pedir ahora", 1010, 693, 246, 44, func(): _pedir(), {"on": tot > 0 and tot <= S.money, "px": 21, "r": 10})
func _menos(id: String, n: int) -> void:
	if n > 1: cart[id] = n - 1
	else: cart.erase(id)
func _llenar(L: Array, tot: int) -> void:
	var left: float = S.money * .8 - tot
	for p in L:
		if not cart.has(p.id) and sim.stockOf(p.id) + sim.boxedOf(p.id) < p.box * 1.2:
			var c: int = sim.cost(p) * p.box
			if c < left: cart[p.id] = 1; left -= c
func _pedir() -> void:
	if sim.order(cart): cart = {}; app.tut(5); app.snd.suena("cash")

func precios() -> void:
	var L := cats(); head("Precios", "El precio de mercado cambia un poco cada día"); btn("all", "Todo al mercado", 240, 744, 210, 46, func(): _todos(L, 1.0), {"bg": C.blue, "px": 19}); btn("all8", "Todo +8 %", 460, 744, 160, 46, func(): _todos(L, 1.08), {"bg": C.blue, "px": 19}); app.tut(2)
	lista(L, 9, func(p, i):
		var y: int = 186 + i * 61; var v: int = S.price[p.id]; var m := sim.market(p); var c := sim.cost(p); var w_ := sim.want(p); var st := maxi(5, roundi(m * .04 / 5) * 5); rect(240, y, 1016, 56, C.card, 10); icono(p, 246, y + 5, 46); text(p.name, 302, y + 29, 21, C.ink, "left", 215, 700); text("Costo " + ps(c), 530, y + 29, 18, C.soft, "left", 140); text("Mercado " + ps(m), 676, y + 29, 18, C.soft, "left", 160)
		btn("l" + p.id, "−", 846, y + 6, 48, 44, func(): sim.setPrice(p.id, v - st), {"bg": C.off, "fg": C.ink, "px": 28}); title(ps(v), 962, y + 30, 25, C.red if v < c else C.ink, "center", 128); btn("h" + p.id, "+", 1030, y + 6, 48, 44, func(): sim.setPrice(p.id, v + st), {"bg": C.off, "fg": C.ink, "px": 28})
		var q: Array = ["Perdés plata", C.red] if v < c else (["Se vende solo", C.green] if w_ > .93 else (["Aceptable", C.blue] if w_ > .7 else (["Caro", "#b8791a"] if w_ > .35 else ["Muy caro", C.red]))); text(q[0], 1244, y + 29, 18, q[1], "right", 155, 700))
func _todos(L: Array, k: float) -> void:
	for p in L: sim.setPrice(p.id, sim.market(p) * k)
func licencias() -> void:
	head("Licencias", "%d de %d" % [S.lic.size(), Datos.LIC.size()])
	lista(Datos.LIC, 6, func(l, i):
		var x: int = 240 + (i % 2) * 512; var y: int = 140 + (i / 2) * 200; var own: bool = S.lic.has(l.id); var ok: bool = S.lvl >= l.lvl; var L: Array = Datos.PROD.filter(func(p): return p.lic == l.id); rect(x, y, 504, 190, C.card); rect(x, y, 12, 190, l.color, 6); title(l.name, x + 30, y + 30, 28, C.ink, "left", 300); text("Tuya" if own else (pk(l.cost) if ok else "Nivel %d" % l.lvl), x + 488, y + 30, 22, C.green if own else (C.ink if ok else C.red), "right", 160, 700); var donde := []
		for k in L.size():
			icono(L[k], x + 30 + k * 76, y + 56, 68)
			if not donde.has(Datos.STORE[L[k].keep]): donde.append(Datos.STORE[L[k].keep])
		text("%d productos · %s" % [L.size(), " y ".join(donde)], x + 30, y + 152, 18, C.soft, "left", 260)
		if not own: btn("b" + l.id, "Comprar" if ok else "Bloqueada", x + 330, y + 132, 158, 46, func(): _licencia(l.id), {"on": ok and S.money >= l.cost, "px": 21}))
func _licencia(id: String) -> void:
	if sim.buyLic(id) and id == "bebidas": app.tut(6)
func muebles() -> void:
	head("Muebles", "Después de comprar, elegí dónde va"); btn("mv", "Terminar de mover" if app.editar else "Mover o vender", 240, 744, 260, 46, func(): app.modo_editar(not app.editar), {"bg": C.red if app.editar else C.blue, "px": 20})
	lista(Datos.FURN.keys(), 8, func(k, i):
		var f: Dictionary = Datos.FURN[k]; var x: int = 240 + (i % 2) * 512; var y: int = 140 + (i / 2) * 148; var ok: bool = S.lvl >= f.lvl; rect(x, y, 504, 138, C.card); title(f.name, x + 20, y + 32, 27, C.ink, "left", 320); text(f.info, x + 20, y + 66, 19, C.soft, "left", 460); text("%s × %s m%s" % [String.num(f.w / 2.0).replace(".", ","), String.num(f.d / 2.0).replace(".", ","), " · luz %s por día" % pk(f.power) if f.has("power") else ""], x + 20, y + 92, 17, C.soft, "left", 300)
		text("Tenés %d" % S.furn.filter(func(q): return q.k == k).size(), x + 20, y + 118, 17, C.soft); text(pk(f.cost) if ok else "Nivel %d" % f.lvl, x + 488, y + 32, 23, C.ink if ok else C.red, "right", 150, 700); btn("f" + k, "Comprar", x + 336, y + 82, 152, 46, func(): app.ubicar(k), {"on": ok and S.money >= f.cost, "px": 21}))
func local() -> void:
	var e = Datos.EXP[S.exp] if S.exp < Datos.EXP.size() else null; var d = Datos.DEPO[S.dep] if S.dep < Datos.DEPO.size() else null; var q := sim.dim(); var nx := Datos.size(S.exp + 1); head("Local", "Salón de %d × %d m" % [q.x, q.y])
	rect(240, 140, 504, 200, C.card); title("Ampliar el salón", 262, 172, 28); text("Pasa a %d × %d m" % [nx.x, nx.y] if e else "Tamaño máximo", 262, 208, 21, C.soft); text("Ampliación %d de %d" % [S.exp, Datos.EXP.size()], 262, 238, 19, C.soft)
	if e: btn("ex", "Nivel %d" % e.lvl if S.lvl < e.lvl else pk(e.cost), 262, 268, 220, 54, func(): sim.expand(), {"on": S.lvl >= e.lvl and S.money >= e.cost})
	rect(752, 140, 504, 200, C.card); title("Ampliar el depósito" if S.dep else "Abrir el depósito", 774, 172, 28); text(("Más" if S.dep else "Un") + " lugar para estanterías" if d else "Tamaño máximo", 774, 208, 21, C.soft)
	if d: btn("de", "Nivel %d" % d.lvl if S.lvl < d.lvl else pk(d.cost), 774, 268, 220, 54, func(): sim.expandDepo(), {"on": S.lvl >= d.lvl and S.money >= d.cost})
	text("Color de las paredes", 240, 378, 23, C.ink, "left", 400, 700)
	for i in Datos.WALLS.size():
		var x := 240 + i * 170; btn("w%d" % i, "", x, 400, 160, 96, func(): S.wall = i; app.pintar(), {"bg": Datos.WALLS[i][1]}); text(Datos.WALLS[i][0], x + 80, 474, 18, "#33291f", "center", 150)
		if S.wall == i: rect(x + 60, 416, 40, 26, C.green, 13)
	text("Piso", 240, 536, 23, C.ink, "left", 400, 700)
	for i in Datos.FLOORS.size(): btn("fl%d" % i, Datos.FLOORS[i][0], 240 + i * 254, 560, 244, 70, func(): S.floor = i; app.pintar(), {"bg": C.green if S.floor == i else C.card, "fg": "#ffffff" if S.floor == i else C.ink})
	var b_ := sim.bills(); text("Ambiente %d de 60 · alquiler %s · luz %s por día" % [sim.ambience(), pk(b_.alquiler), pk(b_.luz)], 240, 680, 21, C.soft)
func personal() -> void:
	head("Personal", "Sueldos %s por día" % pk(sim.bills().sueldos)); var i := 0
	for k in Datos.ROLES:
		var r: Dictionary = Datos.ROLES[k]; var x := 240 + i * 205; var n := sim.cuantos(k); var ok: bool = S.lvl >= r.lvl; i += 1; rect(x, 140, 196, 210, C.card); title(r.name, x + 98, 166, 23, C.ink, "center", 180); _parrafo(r.info, x + 98, 198, 172, 17, C.soft); text("%d de %d · %s/día" % [n, r.max, pk(r.wage)], x + 98, 270, 17, C.ink, "center", 180); btn("h" + k, pk(r.hire) if ok else "Nivel %d" % r.lvl, x + 14, 294, 168, 44, func(): sim.hire(k), {"on": ok and S.money >= r.hire and n < r.max, "px": 20})
	lista(S.staff, 6, func(s, j):
		var y: int = 364 + j * 61; var R: Array = E.RASGOS[s.get("ras", "charla")]; var malo: bool = S.staff.any(func(o): return s.get("am", {}).get(str(o.id), 0) <= -50); rect(240, y, 1016, 56, C.card, 10); text(s.name, 256, y + 19, 20, C.ink, "left", 150, 700); text(Datos.ROLES[s.role].name, 256, y + 41, 15, C.soft, "left", 150); text(R[0] + (" · HERIDO %d días" % s.her if s.get("her", 0) > 0 else (" · en la sucursal" if s.get("suc", false) else "")), 412, y + 19, 18, C.red if s.get("her", 0) > 0 else C.gold, "left", 250, 700); text(R[1], 412, y + 41, 14, C.soft, "left", 250)
		for k in 5: rect(670 + k * 26, y + 18, 20, 20, C.gold if k < s.lvl else C.line, 10)
		if malo: btn("pz%d" % s.id, "Asado de paz " + pk(8000), 806, y + 8, 158, 40, func(): sim.pa.vi.paces(s), {"on": S.money >= 8000, "px": 14, "bg": C.blue})
		else: text(pk(sim.wage(s)) + " por día", 820, y + 29, 18, C.soft, "left", 150)
		btn("tr%d" % s.id, "Capacitar " + pk(sim.trainCost(s)) if s.lvl < 5 else "Al máximo", 970, y + 6, 180, 44, func(): sim.train(s), {"on": s.lvl < 5 and S.money >= sim.trainCost(s), "px": 17}); var q: bool = str(sure) == str(s.id); btn("fi%d" % s.id, "¿Seguro?" if q else "Despedir", 1158, y + 6, 92, 44, func(): _despedir(s, q), {"bg": C.red if q else C.mute, "px": 15}))
	if S.staff.is_empty(): text("Todavía trabajás solo. El primer cajero se puede contratar en el nivel 7.", 748, 460, 22, C.soft, "center", 900)
func _despedir(s: Dictionary, q: bool) -> void:
	if q: sim.fire(s); sure = null
	else: sure = s.id
func mejoras() -> void:
	head("Mejoras", "Cada una tiene 5 niveles")
	lista(Datos.UPG.keys(), 8, func(k, i):
		var u: Dictionary = Datos.UPG[k]; var x: int = 240 + (i % 2) * 512; var y: int = 140 + (i / 2) * 148; var n := sim.upg(k); var c := sim.upgCost(k); var lv: int = u.lvl + n * 3; rect(x, y, 504, 138, C.card); title(u.name, x + 20, y + 32, 27, C.ink, "left", 330); text(u.info, x + 20, y + 66, 19, C.soft, "left", 460)
		for j in 5: rect(x + 20 + j * 44, y + 98, 38, 16, C.gold if j < n else C.line, 8)
		if n < 5: btn("u" + k, "Nivel %d" % lv if S.lvl < lv else pk(c), x + 330, y + 82, 158, 46, func(): sim.buyUpg(k), {"on": S.lvl >= lv and S.money >= c, "px": 21})
		else: text("Completa", x + 488, y + 106, 21, C.green, "right", 150, 700))
func banco() -> void:
	var b_ := sim.bills(); head("Banco", "Las cuentas se pagan al cerrar el día"); rect(240, 140, 504, 260, C.card); title("Gastos fijos de hoy", 262, 172, 26); var L := [["Alquiler", b_.alquiler], ["Luz", b_.luz], ["Sueldos", b_.sueldos], ["Cuotas", b_.cuotas], ["Total", b_.alquiler + b_.luz + b_.sueldos + b_.cuotas]]
	for i in 5: text(L[i][0], 262, 212 + i * 37, 21, C.ink if i > 3 else C.soft, "left", 200, 700 if i > 3 else 500); text(ps(L[i][1]), 724, 212 + i * 37, 21, C.ink, "right", 200, 700 if i > 3 else 500)
	rect(752, 140, 504, 260, C.card); title("Último cierre", 774, 172, 26)
	if S.hist.size():
		var q: Dictionary = S.hist[-1]; L = [["Ventas", q.rev], ["Costo de lo vendido", -q.cogs], ["Gastos fijos", -q.exp], ["Ganancia", q.net]]
		for i in 4: text(L[i][0], 774, 212 + i * 37, 21, C.soft); text(ps(L[i][1]), 1236, 212 + i * 37, 21, C.red if L[i][1] < 0 else C.green, "right", 200, 700)
	else: text("Todavía no cerraste ningún día", 774, 220, 20, C.soft)
	text("Préstamos: 10 cuotas diarias, 15 % de interés", 240, 440, 23, C.ink, "left", 900, 700)
	for i in Datos.LOANS.size():
		var l: Dictionary = Datos.LOANS[i]; var x := 240 + i * 342; var a = sim.debe(i); rect(x, 464, 332, 190, C.card); title(pk(l.amt), x + 166, 502, 34, C.ink, "center"); text("Quedan %d cuotas de %s" % [a.left, pk(a.q)] if a else "Cuota %s por día" % pk(l.amt * .115), x + 166, 544, 19, C.soft, "center", 310)
		if not a: btn("lo%d" % i, "Nivel %d" % l.lvl if S.lvl < l.lvl else "Pedir", x + 66, 580, 200, 52, func(): sim.loan(i), {"on": S.lvl >= l.lvl})
func objetivos() -> void:
	head("Objetivos", "%d de %d cumplidos" % [S.goals.size(), Datos.GOALS.size()]); var o := []
	for i in Datos.GOALS.size(): var g: Array = Datos.GOALS[i]; o.append([g, S.goals.has(i), sim.goalVal(g[1]) / float(g[2])])
	o.sort_custom(func(a, b): return a[2] > b[2] if a[1] == b[1] else not a[1])
	lista(o, 10, func(e, i):
		var g: Array = e[0]; var ok: bool = e[1]; var x: int = 240 + (i % 2) * 512; var y: int = 140 + (i / 2) * 118; var v := mini(g[2], sim.goalVal(g[1])); rect(x, y, 504, 108, "#34421f" if ok else C.card); text(g[0], x + 20, y + 30, 21, C.ink, "left", 350, 700); text("Cobrado" if ok else "Premio " + pk(g[3] * 100), x + 488, y + 30, 18, C.green, "right", 130, 700)
		rect(x + 20, y + 66, 330, 18, C.line, 9); rect(x + 20, y + 66, maxf(18, 330.0 * v / g[2]), 18, C.green if ok else C.gold, 9); text("%s / %s" % [Datos.miles(v), Datos.miles(g[2])], x + 488, y + 76, 17, C.soft, "right", 126))
func online() -> void:
	head("Pedidos online", "Sacá los productos de la góndola y llevalos a la mesa de pedidos")
	if not S.furn.any(func(f): return Datos.FURN[f.k].has("online")): text("Necesitás una Mesa de pedidos (Muebles, nivel 9).", 748, 380, 25, C.soft, "center", 900); text("Los pedidos pagan 40 % más y llegan cada mañana.", 748, 420, 21, C.soft, "center", 900); return
	if S.orders.is_empty(): text("No quedan pedidos por hoy. Mañana llegan más.", 748, 380, 25, C.soft, "center", 900)
	lista(S.orders, 4, func(o, i):
		var x: int = 240 + (i % 2) * 512; var y: int = 140 + (i / 2) * 296; rect(x, y, 504, 286, C.card); title(o.name, x + 20, y + 30, 27); text(ps(o.pay), x + 484, y + 30, 24, C.green, "right", 200, 700)
		for k in o.items.size(): var q: Dictionary = o.items[k]; var p: Dictionary = Datos.BY[q.p]; var ya: bool = q.d >= q.n; icono(p, x + 20, y + 58 + k * 38, 34); text(p.name, x + 66, y + 76 + k * 38, 20, C.soft if ya else C.ink, "left", 300); text("%d / %d" % [q.d, q.n], x + 484, y + 76 + k * 38, 21, C.green if ya else C.red, "right", 90, 700))
func _fila(i: int, t: String, d: String, k: String, vals: Array) -> void:
	var y := 136 + i * 74; rect(240, y, 1016, 66, C.card, 12); text(t, 260, y + 24, 22, C.ink, "left", 460, 700); text(d, 260, y + 49, 17, C.soft, "left", 480); var W := 500.0 / vals.size()
	for j in vals.size(): var v: Variant = vals[j][1]; var on: bool = str(app.opt[k]) == str(v); btn(k + str(j), vals[j][0], 748 + j * W, y + 9, W - 8, 48, func(): app.opt[k] = v; app.guardar_opciones(), {"bg": C.green if on else C.off, "fg": "#ffffff" if on else C.ink, "px": 19})
func ajustes() -> void:
	head("Ajustes")
	if page > 2: page = 0
	if page == 2:
		_fila(0, "Imagen", "Como una PlayStation 1: píxeles gruesos y formas que tiemblan", "ps1", [["PlayStation 1", 1], ["Limpia", 0]]); _fila(1, "Cámara lenta", "Un golpe perfecto frena el tiempo", "lento", [["Sí", 1], ["No", 0]])
		var y := 288; rect(240, y, 1016, 96, C.card, 12); text("Dificultad de esta partida", 260, y + 26, 22, C.ink, "left", 460, 700); text(E.DIF[int(sim.pa.X.dif)][4], 260, y + 56, 17, C.soft, "left", 480)
		for j in 3: btn("dif%d" % j, E.DIF[j][0], 748 + j * 166, y + 18, 158, 58, func(): sim.pa.X.dif = j, {"bg": C.green if sim.pa.X.dif == j else C.off, "fg": "#ffffff" if sim.pa.X.dif == j else C.ink, "px": 18})
	elif page == 0:
		_fila(0, "Postura", "Automática detecta si estás sentado y ajusta la altura", "post", [["Automática", "auto"], ["Parado", "no"], ["Sentado", "si"]]); _fila(1, "Mover con las manos", "Pellizcá en el aire y arrastrá, como una palanca", "nav", [["Sí", 1], ["No", 0]]); _fila(2, "Mano que camina", "La otra gira. También cambia de lado la cintura", "zurdo", [["Izquierda", 0], ["Derecha", 1]]); _fila(3, "Dirección de la palanca", "Hacia dónde es adelante, con mandos", "dir", [["Mando", "mano"], ["Mirada", "cabeza"]])
		_fila(4, "Giro", "Por pasos marea menos", "turn", [["30°", 30], ["45°", 45], ["Suave", 0]]); _fila(5, "Viñeta", "Oscurece los bordes al moverte", "vig", [["Sí", 1], ["No", 0]])
	else:
		_fila(0, "Velocidad", "Al caminar", "vel", [["Lenta", .7], ["Normal", 1.0], ["Rápida", 1.35]]); _fila(1, "Cobro", "Rápido: el importe y el vuelto se completan solos", "fast", [["Real", 0], ["Rápido", 1]]); _fila(2, "Asaltos", "Sin asaltos ni bichos, el juego es tranquilo", "foes", [["Sí", 1], ["No", 0]]); _fila(3, "Radio", "Volumen de la música", "music", [["No", 0.0], ["Baja", .2], ["Media", .4], ["Alta", .8]]); _fila(4, "Efectos", "Volumen", "sfx", [["No", 0.0], ["Bajo", .35], ["Alto", .8]]); _fila(5, "Sangre", "Heridas y miembros cortados en las peleas", "gore", [["Sí", 1], ["No", 0]]); btn("cal", "Calibrar altura y centrar", 240, 594, 380, 56, func(): app.recentrar(), {"bg": C.blue})
	btn("pg", ["Juego >", "Aventura >", "Comodidad >"][page], 500, 672, 240, 56, func(): page = (page + 1) % 3, {"bg": C.side2}); btn("gu", "Guardar ahora", 240, 672, 240, 56, func(): app.guardar(true), {"bg": C.blue}); var q: bool = str(sure) == "new"; btn("nw", "¿Borrar todo y empezar de cero?" if q else "Partida nueva", 1256 - (460 if q else 240), 672, 460 if q else 240, 56, func(): _nueva(q), {"bg": C.red if q else C.mute})
func _nueva(q: bool) -> void:
	if q: sure = null; app.reiniciar()
	else: sure = "new"
func resumen() -> void:
	var r: Dictionary = sum; rect(300, 110, 900, 650, C.card, 24); title("Cierre del día %d" % r.day, 750, 160, 50, C.gold, "center"); var L := [["Ventas", r.rev], ["Costo de lo vendido", -r.cogs], ["Alquiler", -r.bills.alquiler], ["Luz", -r.bills.luz], ["Sueldos", -r.bills.sueldos], ["Cuotas", -r.bills.cuotas]]; var R := [["Clientes", r.cust], ["Productos", r.units], ["Se fueron por la cola", r.lost], ["Lo vieron caro", r.pricey], ["No encontraron", r.missing], ["Fama", "%d %%" % r.rep]]
	for i in 6: text(L[i][0], 350, 226 + i * 42, 23, C.soft); text(ps(L[i][1]), 740, 226 + i * 42, 23, C.red if L[i][1] < 0 else C.ink, "right", 190, 700); text(R[i][0], 800, 226 + i * 42, 23, C.soft, "left", 250); text(R[i][1], 1150, 226 + i * 42, 23, C.red if i > 1 and i < 5 and R[i][1] > 0 else C.ink, "right", 120, 700)
	rect(350, 480, 390, 70, "#34421f" if r.net >= 0 else "#55261a"); text("Ganancia", 370, 516, 24); title(ps(r.net), 724, 516, 32, C.green if r.net >= 0 else C.red, "right", 220)
	text("El banco te rescató con $ 300, pero perdiste personal y fama." if r.help else ("Consejo: faltó mercadería. Tené al menos una caja de reserva de cada producto." if r.missing > r.cust * .3 else ("Consejo: la cola fue larga. Sumá una caja o un cajero." if r.lost > 3 else ("Consejo: bajá los precios que marcan Caro." if r.pricey > r.cust * .5 else ("Consejo: revisá sueldos y luz, y no compres de más." if r.net < 0 else "¡Buen trabajo! El barrio habla bien de vos.")))), 750, 596, 22, C.ink, "center", 820); btn("ok", "Empezar el día %d" % S.day, 540, 650, 420, 76, func(): _amanece(r), {"px": 30})
func _parrafo(t: String, x: float, y: float, W: float, px: int, c: Variant) -> void:
	var l := ""; var k := 0
	for p in t.split(" "):
		if F[500].get_string_size(l + p, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > W: text(l.strip_edges(), x, y + k * (px + 6), px, c, "center"); k += 1; l = ""
		l += p + " "
	text(l.strip_edges(), x, y + k * (px + 6), px, c, "center")

# ---------- páramo, taller, barrio y viajes ----------
func _aviso(k: String) -> int:
	var pa = sim.pa; var X: Dictionary = pa.X
	match k:
		"paramo": return int(X.pedF != null and pa.tengo(X.pedF.p) >= X.pedF.n) + int(X.riv.tienta != null)
		"barrio": return int(X.barrio < E.BARRIO.size() and S.lvl >= E.BARRIO[X.barrio][4] and S.money >= E.BARRIO[X.barrio][2] and X.chat >= E.BARRIO[X.barrio][3])
	return 0
func paramo() -> void:
	var pa = sim.pa; var X: Dictionary = pa.X; head("El páramo", "Lo que piensan de vos y lo que se cuenta"); var i := 0
	for k in E.FAC:
		var f: Dictionary = E.FAC[k]; var v: int = X.fac[k]; var x := 240 + i * 342; i += 1; rect(x, 140, 332, 196, C.card); rect(x, 140, 332, 10, f.c, 5); title(f.name, x + 18, 174, 28, C.ink, "left", 296); parrafo(f.d, x + 18, 204, 296, 17, C.soft); rect(x + 18, 252, 296, 14, C.line, 7); rect(x + 166 + minf(0, v * 1.48), 252, maxf(4, absf(v) * 1.48), 14, C.green if v >= 0 else C.red, 7); parrafo(f.b if v >= 30 else (f.m if v <= -30 else "Aliados con 30 · ahora %d" % v), x + 18, 288, 296, 17, C.green if v >= 30 else (C.red if v <= -30 else C.soft))
	rect(240, 346, 504, 150, C.card); title("Encargo", 260, 374, 26)
	if X.pedF:
		var p: Dictionary = X.pedF; var n: int = mini(p.n, pa.tengo(p.p)); text("%s: %d de %s" % [E.FAC[p.f].name, p.n, Datos.BY[p.p].name], 260, 408, 20, C.ink, "left", 464); text("Tenés %d · quedan %d días · pagan %s" % [n, p.d, pk(p.pago)], 260, 436, 18, C.soft, "left", 464); btn("ent", "Entregar", 260, 452, 200, 38, func(): pa.entrega(), {"on": n >= p.n, "px": 19})
	else: text("Nadie te encargó nada todavía", 260, 412, 19, C.soft, "left", 464)
	rect(752, 346, 504, 150, C.card); title("Mercado Cenit", 772, 374, 26); var R: Dictionary = X.riv
	if X.fin: text("Cerró para siempre", 772, 412, 19, C.green)
	elif S.lvl < 8: text("Un súper grande, del otro lado de la avenida", 772, 412, 19, C.soft, "left", 464)
	else:
		rect(980, 368, 256, 14, C.line, 7); rect(980, 368, maxf(14, 2.56 * R.f), 14, C.red, 7); text("Guerra de precios: %d días más. %s" % [R.guerra, "Tus precios aguantan" if pa.barato() else "Bajá al precio de mercado"] if R.guerra else "Tranquilo, por ahora", 772, 412, 19, (C.green if pa.barato() else C.red) if R.guerra else C.soft, "left", 464)
		if R.tienta != null and pa.iguala(): var e = S.staff.filter(func(q): return q.id == R.tienta)[0]; text("Le ofrecen trabajo a " + e.name, 772, 440, 19, C.ink, "left", 464); btn("igu", "Igualar " + pk(pa.iguala()), 772, 452, 240, 38, func(): pa.paga_iguala(), {"on": S.money >= pa.iguala(), "px": 19})
	text("Gente que conocés", 240, 522, 21, C.ink, "left", 400, 700); i = 0
	for k in H.P:
		var p: Dictionary = H.P[k]; var e: Dictionary = X.np.get(k, {"paso": 0, "dia": 0}); var x := 240 + (i % 3) * 342; var y := 542 + (i / 3) * 122; i += 1; rect(x, y, 332, 112, C.card); var ya: bool = e.paso > 0; title(p.name if ya else "???", x + 18, y + 28, 24, C.ink if ya else C.soft, "left", 296); text(p.of if ya else "Aparece en el nivel %d" % p.pasos[0].lvl, x + 18, y + 56, 17, C.soft, "left", 296)
		for j in p.pasos.size(): rect(x + 18 + j * 34, y + 78, 28, 14, C.gold if j < e.paso else C.line, 7)
func taller() -> void:
	var pa = sim.pa; var X: Dictionary = pa.X; var hay: bool = pa.tiene("taller"); head("Taller", "%d de chatarra%s" % [X.chat, "" if hay else " · comprá un Banco de taller (Muebles)"])
	if page < 2:
		var l: Array = E.TALLER.slice(page * 8, page * 8 + 8)
		for i in l.size():
			var e: Array = l[i]; var x: int = 240 + (i % 2) * 512; var y: int = 140 + (i / 2) * 144; var tope: bool = pa.tope(e); rect(x, y, 504, 134, C.card); title(e[1], x + 20, y + 30, 26, C.ink, "left", 330); text(e[2], x + 20, y + 62, 18, C.soft, "left", 464); var n: int = X[e[0]] if e[0] in ["vendas", "nafta", "yodo"] else (X.minas.size() if e[0] == "minas" else pa.nivel(e[0])); text("Tenés %d de %d" % [n, e[5]] if e[5] < 90 and not e[0] in ["machete", "recortada"] else "Queda sobre el banco", x + 20, y + 104, 18, C.soft, "left", 150); text("%d chatarra · %s" % [pa.chatarra(e), pk(e[4] * 100)], x + 488, y + 30, 18, C.ink, "right", 200); btn("f" + e[0], "Al máximo" if tope else "Fabricar", x + 326, y + 80, 162, 44, func(): pa.fabrica(e), {"on": hay and not tope and pa.puede(e), "px": 20})
	else:
		text("Semillas: tocá la que querés sembrar", 240, 152, 21, C.ink, "left", 600, 700); var i := 0
		for k in E.SEMI: var x := 240 + i * 170; i += 1; btn("s" + k, "%s %d" % [E.SEMI[k], X.semi[k]], x, 172, 160, 60, func(): X._sem = k, {"on": X.semi[k] > 0, "bg": C.green if X.get("_sem", "") == k else C.side2, "px": 20})
		text("Antigüedades: exponelas en el refugio, vendelas o desarmalas", 240, 268, 21, C.ink, "left", 900, 700)
		if X.mios.is_empty(): text("Todavía no tenés ninguna", 240, 306, 19, C.soft)
		for j in mini(12, X.mios.size()): var o: String = X.mios[j]; var x: int = 240 + (j % 2) * 512; var y: int = 288 + (j / 2) * 70; rect(x, y, 504, 62, C.card, 10); text(E.OBJ[o][0], x + 16, y + 32, 20, C.ink, "left", 180, 700); btn("vo%d" % j, "Vender " + pk(E.OBJ[o][1] * .7), x + 206, y + 10, 150, 42, func(): pa.vende(o), {"px": 17}); btn("do%d" % j, "Desarmar +%d" % (E.OBJ[o][1] / 600), x + 362, y + 10, 134, 42, func(): pa.desarma(o), {"px": 16, "bg": C.blue, "on": hay})
	for j in 3: btn("pg%d" % j, ["Armas y mochila", "Defensas", "Semillas y antigüedades"][j], 240 + j * 342, 736, 332, 52, func(): page = j, {"bg": C.gold if page == j else C.side2, "fg": C.dark if page == j else "#ffffff", "px": 20})
func _amanece(r: Dictionary) -> void:
	sum = null
	if r.get("sueno", false): app.acc.viajar("pesadilla")
func barrio() -> void:
	if S.lvl >= 18: btn("bp", "Tu sucursal >" if page == 0 else "< El barrio", 1016, 744, 240, 46, func(): page = 1 - mini(page, 1), {"bg": C.blue, "px": 20})
	if page: sucursal(); return
	var pa = sim.pa; var X: Dictionary = pa.X; head("El barrio", "Cada obra trae 4 % más de clientes para siempre")
	for i in E.BARRIO.size():
		var b: Array = E.BARRIO[i]; var y := 140 + i * 98; var ya: bool = i < X.barrio; var toca: bool = i == X.barrio; rect(240, y, 1016, 90, "#34421f" if ya else C.card); title(b[0], 264, y + 30, 27, C.ink if ya or toca else C.soft, "left", 500); text(b[1], 264, y + 62, 19, C.soft, "left", 560)
		if ya: text("Hecho", 1236, y + 46, 22, C.green, "right", 200, 700)
		else:
			text("%s · %d chatarra" % [pk(b[2]), b[3]], 1040 if toca else 1236, y + 46, 19, C.soft, "right", 260)
			if toca: btn("ob", "Nivel %d" % b[4] if S.lvl < b[4] else "Hacer la obra", 1056, y + 22, 184, 48, func(): pa.obra(), {"on": _aviso("barrio") > 0, "px": 20})

func mapa() -> void: # las manzanas de alrededor: las que pisaste se ven; las de la historia, marcadas
	var pa = sim.pa; var X: Dictionary = pa.X; var c = app.ciu; var yo: Vector2i = c.bloque(app.cabeza.x, app.cabeza.z); head("La ciudad", "Vida %d · vendas %d · se llega caminando" % [X.vida, X.vendas]); var W := 88; var H_ := 78; var N := {"casa": "Tu súper", "plaza": "Plaza", "avenida": "Avenida", "casas": "Casas", "hospital": "Hospital", "mercado": "Mercado", "subte": "Subte", "shopping": "Shopping", "cuartel": "Cuartel", "cenit": "Cenit", "fabrica": "Fábrica", "puerto": "Puerto", "bosque": "Cabañas", "torres": "Torres"}; var K := {"casa": "#d9a02c", "plaza": "#5f7f4a", "hospital": "#8fb0a6", "shopping": "#a8706a", "mercado": "#a5724a", "subte": "#6a7fa0", "cuartel": "#6f7a4a", "cenit": "#a8402c", "fabrica": "#8a6a4a", "puerto": "#4f7f94", "bosque": "#4f6a4a", "casas": "#8a7a5a", "avenida": "#8a7a6a", "torres": "#7a6a6a"}
	rect(240, 136, 640, 608, "#1b211f")
	for i in 7:
		for j in 7:
			var v := yo + Vector2i(i - 3, j - 3); var x := 252 + i * W; var y := 146 + j * 84; var t: String = c.tipo(v); var vi: bool = X.ciu.get("man", {}).has("%d,%d" % [v.x, v.y]); var hist: bool = v.length_squared() <= 6 and t in ["hospital", "subte", "cuartel", "cenit", "fabrica", "puerto", "avenida", "plaza"]
			rect(x, y, W - 6, H_, K.get(t, "#6a6a5a") if vi else ("#3c4644" if hist or v == Vector2i.ZERO else "#262d2b"), 8, C.gold if v == yo else null)
			if vi or hist or v == Vector2i.ZERO: text(N[t], x + 41, y + 28, 17, "#ffffff" if vi else C.soft, "center", 78, 700)
			else: text("?", x + 41, y + 39, 24, "#56625f", "center")
	var o: Vector3 = c.origen(yo); var a := atan2(app.mira.x, -app.mira.z); var p := Vector2(252 + 3 * W + (app.cabeza.x - o.x) / 66 * (W - 6), 146 + 3 * 84 + (app.cabeza.z - o.z) / 50 * H_); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -15).rotated(a), p + Vector2(10, 11).rotated(a), p + Vector2(-10, 11).rotated(a)]), Color("#ff5a3a")); text("N", 860, 156, 20, C.gold, "center", 30, 700)
	title("Buscan que traigas", 900, 160, 28); var i := 0
	for k in E.LUGAR:
		var L: Dictionary = E.LUGAR[k]; var t: String = {"farmacia": "avenida", "deposito": "cuartel"}.get(k, k); var v = c.donde(t); var y := 182 + i * 80; i += 1; var ya: bool = X.obj.get(k, 0) > 0; rect(900, y, 356, 74, "#34421f" if ya else C.card, 10); text(L.obj, 916, y + 24, 19, C.ink, "left", 250, 700); var d := Vector2(c.origen(v).x + 26 - app.cabeza.x, c.origen(v).z + 18 - app.cabeza.z) if v != null else Vector2.ZERO; text("%s · %s" % [L.name, "ya lo tenés" if ya else "%d m al %s" % [roundi(d.length() / 10) * 10, ["norte", "noreste", "este", "sudeste", "sur", "sudoeste", "oeste", "noroeste"][posmod(roundi(atan2(d.x, -d.y) / (PI / 4)), 8)]]], 916, y + 52, 16, C.soft, "left", 330)
	text("Encontraste %d cosas y %d cuartos escondidos" % [S.st.get("hallazgos", 0), S.st.get("secretos", 0)], 1078, 684, 17, C.gold, "center", 350); text("Todo lo que hay es lo que ves: lo que agarrás, no vuelve", 1078, 712, 15, C.soft, "center", 350)
func sucursal() -> void:
	var vi = sim.pa.vi; var X: Dictionary = sim.pa.X; head("Tu sucursal", "Un segundo local que vende solo, si lo surtís y ponés a alguien a cargo")
	if X.suc == null:
		var i := 0
		for k in ["farmacia", "subte"]:
			var no: String = vi.puede_sucursal(k); var x := 240 + i * 512; i += 1; rect(x, 150, 504, 250, C.card); title(E.LUGAR[k].name, x + 22, 190, 30, C.ink, "left", 460); parrafo("Entrá, limpiala de bichos y abrí tu segundo local ahí mismo.", x + 22, 230, 460, 19, C.soft); btn("su" + k, no if no else "Abrir por " + pk(350000), x + 22, 326, 300, 54, func(): vi.abre_sucursal(k), {"on": no == "", "px": 21})
		return
	var u: Dictionary = X.suc; rect(240, 150, 1016, 150, C.card); title("Sucursal en: " + E.LUGAR[u.k].name, 262, 186, 28); text("Mercadería por valor de " + pk(u.st), 262, 228, 22, C.ink if u.st > 0 else C.red, "left", 500); text("Ayer vendió %s · en total %s" % [pk(u.ay), pk(u.tot)], 262, 264, 20, C.green, "left", 700)
	text("Mandar mercadería", 240, 340, 22, C.ink, "left", 400, 700)
	for j in 4: var c: int = [20000, 60000, 150000, 400000][j]; btn("st%d" % j, pk(c), 240 + j * 256, 362, 246, 56, func(): vi.surte(c), {"on": S.money >= c, "px": 22})
	text("Quién está a cargo: cuanto mejor capacitado, más vende", 240, 462, 22, C.ink, "left", 900, 700); var l: Array = S.staff.filter(func(e): return not e.has("bot"))
	for j in mini(12, l.size()): var e: Dictionary = l[j]; var on: bool = u.enc == e.id; btn("en%d" % e.id, "%s · nivel %d" % [e.name, e.lvl], 240 + (j % 4) * 256, 484 + (j / 4) * 62, 246, 54, func(): vi.encarga(null if on else e.id), {"bg": C.green if on else C.off, "px": 18})
	if l.is_empty(): text("Primero contratá empleados", 240, 510, 20, C.soft)
var rec := {}
func marca() -> void:
	var vi = sim.pa.vi; var X: Dictionary = sim.pa.X; var M_: Dictionary = E.MARCA; head("Marca propia", "Inventá un producto y ajustalo según lo que dice la gente")
	if rec.is_empty(): rec = X.marca.duplicate() if X.marca else {"tipo": 0, "a": 0, "b": 0, "col": 0, "sab": 2, "pic": 0, "bri": 0, "cal": 1}
	var fila := func(i: int, t: String, k: String, vals: Array) -> void:
		var y := 136 + i * 70; rect(240, y, 676, 62, C.card, 12); text(t, 256, y + 31, 19, C.ink, "left", 110, 700); var W := 548.0 / vals.size()
		for j in vals.size(): var on: bool = rec[k] == j; btn("%s%d" % [k, j], vals[j], 366 + j * W, y + 8, W - 6, 46, func(): rec[k] = j, {"bg": C.green if on else C.off, "fg": "#ffffff" if on else C.ink, "px": 16})
	fila.call(0, "Producto", "tipo", M_.tipos.map(func(q): return q[0])); fila.call(1, "Nombre", "a", M_.a); fila.call(2, "", "b", M_.b); fila.call(3, "Sabor", "sab", M_.sabor); fila.call(4, "Picante", "pic", M_.pica); fila.call(5, "Brillo", "bri", M_.brillo); fila.call(6, "Calidad", "cal", M_.cal.map(func(q): return "%s %s" % [q[0], pk(q[1])]))
	text("Etiqueta", 256, 652, 19, C.ink, "left", 110, 700)
	for j in M_.col.size():
		btn("col%d" % j, "", 366 + j * 91, 630, 85, 46, func(): rec.col = j, {"bg": M_.col[j]})
		if rec.col == j: rect(366 + j * 91 + 30, 643, 24, 20, "#ffffff", 10)
	var bg: String = M_.col[rec.col]; var fg := "#ffe9a0" if rec.col != 3 else "#2a1f14"; rect(936, 136, 320, 300, bg, 20); rect(936, 330, 320, 70, fg, 0); draw_circle(Vector2(1096, 236), 74, col(fg)); draw_circle(Vector2(1096, 236), 65, col(bg)); title(M_.a[rec.a], 1096, 212, 44, fg, "center", 124); title(M_.b[rec.b], 1096, 258, 44, fg, "center", 124); title(M_.tipos[rec.tipo][0], 1096, 366, 40, bg, "center", 300)
	if X.marca: var g: float = vi.gusto(); text("La que vendés gusta un %d %%" % roundi(g * 100), 1096, 466, 21, C.green if g > .7 else (C.ink if g > .4 else C.red), "center", 320, 700); parrafo("Vendiste %d. Escuchá a los clientes: dicen qué le falta o qué le sobra." % S.st.get("propios", 0), 936, 500, 320, 18, C.soft)
	else: parrafo("Cada barrio tiene su gusto. Lanzalo, escuchá lo que dicen los clientes al pagar y mejorá la receta. Después se compra y se repone como cualquier otro producto.", 936, 470, 320, 18, C.soft)
	var c := 60000 if X.marca == null else 15000; var igual: bool = X.marca != null and X.marca == rec; btn("lanza", "Nivel 10" if S.lvl < 10 else ("Es la que ya vendés" if igual else ("Lanzar por " if X.marca == null else "Cambiar por ") + pk(c)), 936, 630, 320, 60, func(): vi.crear(rec), {"on": S.lvl >= 10 and S.money >= c and not igual, "px": 21})
func decorar() -> void:
	var D = app.deco; head("Decorar", "Elegí algo, cerrá la tableta y usalo con la mano"); text("Rodillo: pintá paredes y piso", 240, 150, 22, C.ink, "left", 600, 700)
	for j in D.COLORES.size() + 1: var ult: bool = j == D.COLORES.size(); btn("ro%d" % j, "Sacar" if ult else "", 240 + j * 92.5, 168, 86, 62, func(): _da({"rod": j}), {"bg": C.off if ult else D.COLORES[j], "px": 16})
	btn("cam", "Agarrar la cámara", 240, 256, 330, 60, func(): _da({"cam": 1}), {"bg": C.blue, "px": 21}); btn("car", "Cartel para escribir · " + pk(2000), 586, 256, 330, 60, _cartel, {"on": S.money >= 2000, "px": 20}); text("Aparece en la mano que tocó la pantalla", 936, 286, 16, C.soft, "left", 320)
	text("Tus fotos y carteles", 240, 350, 22, C.ink, "left", 600, 700); var l: Array = sim.pa.X.cuad
	lista(l, 6, func(q, i):
		var x: int = 240 + (i % 3) * 342; var y: int = 372 + (i / 3) * 184; rect(x, y, 332, 176, C.card); var t = _mini(q); draw_texture_rect(t, Rect2(x + 12, y + 12, 176, 132 if q.t == "foto" else 88), false); text("%s, día %d" % ["Foto" if q.t == "foto" else "Cartel", q.get("d", 1)], x + 12, y + 160, 15, C.soft, "left", 176); btn("cu%d" % i, "Descolgar" if q.has("p") else "Colgar", x + 200, y + 16, 120, 56, func(): _cuelga(q), {"px": 17}); btn("ti%d" % i, "Tirar", x + 200, y + 84, 120, 48, func(): D.tira(q), {"bg": C.mute, "px": 17}))
	if l.is_empty(): text("Todavía no sacaste ninguna", 748, 460, 20, C.soft, "center")
var _minis := {}
func _mini(q: Dictionary) -> Texture2D:
	var k := hash(q.img)
	if not _minis.has(k): _minis[k] = ImageTexture.create_from_image(app.deco._imagen(q))
	return _minis[k]
func _da(h: Dictionary) -> void: # se lo pone en la mano que tocó la pantalla
	var p = app.ultimo
	if p.hold != null: app.toast("Primero soltá lo que tenés en la mano"); return
	if app.acc.sitio == null and sim.raid != null: return
	p.hold = h; app.cerrar_tableta(); app.toast({"rod": "Apoyá el rodillo en la pared y movelo", "cam": "Gatillo para sacar la foto", "cua": "Apoyalo en la pared y soltalo"}[h.keys()[0]])
func _cartel() -> void:
	if app.ultimo.hold == null: sim.pay(2000, "varios"); _da({"cua": app.deco.cartel_nuevo()})
func _cuelga(q: Dictionary) -> void:
	if q.has("p"): app.deco.saca(q)
	else: _da({"cua": q})
func extras() -> void:
	var pa = sim.pa; var vi = pa.vi; var X: Dictionary = pa.X; head("Desafíos", "Radiación, oleadas, fechas y partida nueva plus"); rect(240, 140, 504, 200, C.card); title("Modo aguante", 262, 172, 27); parrafo("Oleadas cada vez más duras contra tu persiana. No perdés mercadería: a los tres robos se termina.", 262, 204, 460, 18, C.soft); text("Récord: %d" % X.agu, 262, 306, 22, C.gold, "left", 200, 700); var no: String = vi.puede_aguante(); btn("agu", "Rendirse" if vi.agu else (no if no else "Empezar"), 520, 280, 206, 48, func(): (vi.rinde_aguante() if vi.agu else app.aguantar()); app.cerrar_tableta(), {"on": no == "" or vi.agu != null, "px": 20, "bg": C.red})
	rect(752, 140, 504, 200, C.card); title("Partida nueva plus", 774, 172, 27); parrafo("Empezás otra vez con tus armas, trofeos y antigüedades. Los enemigos pegan más y aguantan más.", 774, 204, 460, 18, C.soft); var q: bool = str(sure) == "plus"; btn("plus", "Terminá la historia" if X.fin == "" else ("¿Seguro? Se reinicia el súper" if q else "Empezar vuelta %d" % (X.plus + 2)), 774, 280, 330, 48, func(): _plus(q), {"on": X.fin != "", "px": 18, "bg": C.red if q else C.green})
	rect(240, 350, 1016, 190, C.card); title("Radiación y mutaciones", 262, 380, 27); rect(262, 402, 480, 20, C.line, 10); rect(262, 402, maxf(20, 4.8 * X.rad), 20, "#8fd32e", 10); text("Sube en las tormentas, los edificios viejos y lo que comés. Al llenarse, mutás.", 262, 446, 17, C.soft, "left", 480); btn("yo", "Tomar yodo (%d)" % X.yodo, 262, 474, 230, 48, func(): vi.yodo(), {"on": X.yodo > 0 and X.rad > 0, "px": 19})
	var i := 0
	for k in X.mut: var y := 366 + i * 34; i += 1; text(E.MUT[k][0], 772, y + 16, 18, C.green, "left", 180, 700); text(E.MUT[k][1], 956, y + 16, 14, C.soft, "left", 170); btn("mu" + k, "Curar " + pk(50000), 1134, y, 112, 30, func(): vi.desmuta(k), {"on": S.money >= 50000 and X.yodo >= 2, "px": 13, "r": 8})
	if X.mut.is_empty(): parrafo("Todavía sos normal. Cada mutación da una ventaja y espanta un 6 % de la clientela. El doctor Vidal las revierte con dos pastillas de yodo.", 772, 396, 460, 18, C.soft)
	rect(240, 550, 504, 130, C.card); var fe: Array = vi.falta_fecha(); title("Próxima fecha", 262, 580, 25); text(fe[0], 262, 616, 22, C.gold, "left", 460, 700); text("¡Es hoy!" if fe[1] == 0 else "Faltan %d días" % fe[1], 262, 648, 19, C.soft)
	rect(752, 550, 504, 130, C.card); title("Marcas personales", 774, 580, 25); text("Tiro al blanco %d · Platillos %d · Boletos %d" % [X.rec.get("tiro", 0), X.rec.get("maq", 0), X.tick], 774, 616, 18, C.ink, "left", 460); text("Por la espalda o a la cabeza %d · Bestias %d · Cuartos secretos %d" % [S.st.get("perfectos", 0), S.st.get("bestias", 0), S.st.get("secretos", 0)], 774, 648, 16, C.soft, "left", 460)
func _plus(q: bool) -> void:
	if q: sure = null; app.reiniciar(true)
	else: sure = "plus"

# ---------- mi robot ----------
func robot() -> void:
	var r = app.robot; head("Mi robot"); text("A la izquierda tenés un espejo: movete y mirate", 400, 112, 19, C.soft); btn("rp", "Pilas y mejoras >" if page == 0 else "< Aspecto", 1000, 88, 256, 44, func(): page = 1 - mini(page, 1), {"bg": C.blue, "px": 20})
	if page == 0: _aspecto(r)
	else: _pilas(r)
func _elige(r, k: String, d: int, n: int) -> void: r.look[k] = posmod(r.look[k] + d, n); r.guardar(); app.red.mi_look()
func _aspecto(r) -> void:
	var L := [["cuerpo", "Cuerpo", Robot.CUERPOS], ["gorro", "Arriba", Robot.GORROS], ["insignia", "Insignia del pecho", Robot.INSIGNIAS]]
	for i in 3:
		var e: Array = L[i]; var y := 146 + i * 92; rect(240, y, 1016, 82, C.card); text(e[1], 262, y + 42, 23, C.ink, "left", 320, 700); btn("a" + e[0], "<", 640, y + 12, 80, 58, func(): _elige(r, e[0], -1, e[2].size()), {"bg": C.side2, "px": 32}); title(e[2][r.look[e[0]]], 880, y + 42, 32, C.gold, "center", 300); btn("s" + e[0], ">", 1156, y + 12, 80, 58, func(): _elige(r, e[0], 1, e[2].size()), {"bg": C.side2, "px": 32})
	var P := [["c1", "Pintura", Robot.COLORES], ["c2", "Detalles", Robot.COLORES], ["luz", "Luces", Robot.LUCES]]
	for i in 3:
		var e: Array = P[i]; var y := 422 + i * 86; rect(240, y, 1016, 76, C.card); text(e[1], 262, y + 38, 23, C.ink, "left", 190, 700)
		for j in e[2].size(): btn("%s%d" % [e[0], j], "", 470 + j * 64, y + 11, 56, 54, func(): r.look[e[0]] = j; r.guardar(); app.red.mi_look(), {"bg": e[2][j], "r": 27 if r.look[e[0]] != j else 8}); rect(484 + j * 64, y + 56, 28, 6, C.gold, 3) if r.look[e[0]] == j else null
	btn("az", "Al azar", 240, 690, 240, 56, func():
		for k in {"cuerpo": 5, "gorro": 8, "insignia": 6, "c1": 12, "c2": 12, "luz": 6}: r.look[k] = randi() % {"cuerpo": 5, "gorro": 8, "insignia": 6, "c1": 12, "c2": 12, "luz": 6}[k]
		r.guardar(); app.red.mi_look(), {"bg": C.side2})
	text("Nombre", 520, 718, 21, C.soft); btn("nm", r.nombre, 620, 690, 300, 56, func(): r.nombre = ["Tuerca", "Chispa", "Lata", "Bulón", "Resorte", "Perno", "Válvula", "Óxido", "Cable", "Fusible"][randi() % 10] + "-%02d" % (randi() % 90 + 10); r.guardar(); app.red.mi_look(), {"bg": C.off, "fg": C.ink}); text("Tocalo para cambiarlo", 940, 718, 18, C.soft)
func _pilas(r) -> void:
	text("Pila puesta: %s" % ("ninguna, te quedan %d segundos" % ceili(r.resto) if r.nivel() <= 0 else "%s al %d %%, para %d minutos" % [Robot.PILAS[r.puesta.t][0].to_lower(), roundi(r.nivel() * 100), ceili(r.puesta.c * r.dura(r.puesta) / 60)]), 240, 156, 23, C.red if r.nivel() < .15 else C.ink, "left", 740, 700); var i := 0
	for k in Robot.PILAS:
		var e: Array = Robot.PILAS[k]; var x := 240 + i * 342; i += 1; rect(x, 182, 332, 170, C.card); rect(x + 18, 200, 34, 58, e[2], 8); rect(x + 27, 194, 16, 8, "#c79a4a", 3); title(e[0], x + 68, 214, 27, C.ink, "left", 250); text("Dura %d minutos" % (e[1] / 60), x + 68, 246, 19, C.soft); var no: String = "Nivel %d" % e[4] if S.lvl < e[4] else ("Sin lugar" if r.puesta != null and not r.pilas.has(null) else "")
		btn("pi" + k, no if no else "Comprar · " + ps(e[3]), x + 16, 284, 300, 54, func(): sim.pay(e[3], "varios"); r.guarda(Robot.nueva(k)); r.guardar(); app.snd.suena("cash"), {"on": no == "" and S.money >= e[3], "px": 21})
	var j := 0
	for k in Robot.MODS:
		var e: Array = Robot.MODS[k]; var x := 240 + (j % 3) * 342; var y := 366 + (j / 3) * 170; j += 1; var ya: bool = r.mods.has(k); var caja: bool = r.caja.has(k); rect(x, y, 332, 160, C.card if not ya else "#34421f"); title(e[0], x + 16, y + 28, 26, C.ink, "left", 300); parrafo(e[1], x + 16, y + 58, 300, 17, C.soft); var no: String = "Nivel %d" % e[3] if S.lvl < e[3] and not (ya or caja) else ""
		btn("mo" + k, "Sacar" if ya else ("Poner" if caja else (no if no else "Armar · %d chatarra" % e[2])), x + 16, y + 102, 300, 48, func(): _mod(r, k, e, ya, caja), {"on": ya or (caja and r.mods.has(null)) or (not caja and no == "" and sim.pa.X.chat >= e[2]), "bg": C.side2 if ya else C.green, "px": 19})
	text("Tres mejoras a la vez. También hay pilas y mejoras escondidas en la ciudad, y las celdas de energía de la góndola sirven.", 748, 724, 18, C.soft, "center", 1000)
func _mod(r, k: String, e: Array, ya: bool, caja: bool) -> void:
	if ya: r.mods[r.mods.find(k)] = null; r.caja.append(k)
	elif caja: r.caja.erase(k); r.suma_mod(k)
	else: sim.pa.X.chat -= e[2]; r.suma_mod(k); app.snd.suena("build")
	r.guardar()

# ---------- jugar con otros ----------
var _ip := ""
func amigos() -> void:
	var n = app.red; head("Jugar con otros", "Hasta 4 robots en el mismo wifi, con Quest o con PC")
	if n.error: text(n.error, 748, 150, 22, C.red, "center", 980, 700)
	if n.modo == "anfitrion":
		rect(240, 170, 1016, 150, C.card); title("Tu partida está abierta", 262, 206, 32, C.green); text("Los demás entran por Jugar con otros > Buscar. Si no aparece, que escriban este número:", 262, 246, 20, C.soft, "left", 960); title("   ".join(n.ips()) if n.ips().size() else "Conectate a un wifi", 262, 290, 36, C.gold, "left", 960); _lista_robots(n, 340); btn("cr", "Cerrar la partida", 240, 680, 300, 60, n.salir, {"bg": C.red})
	elif n.modo == "invitado": rect(240, 170, 1016, 90, C.card); title("Estás en la partida de " + n.otros[0].nombre if n.otros.has(0) else "Conectado", 262, 216, 32, C.green, "left", 960); _lista_robots(n, 290); btn("cr", "Volver a mi partida", 240, 680, 320, 60, n.salir, {"bg": C.red})
	elif n.modo == "entrando": title("Conectando…", 748, 400, 44, C.gold, "center")
	elif n.modo == "buscando":
		text("Buscando partidas en este wifi…", 262, 176, 22, C.soft); var i := 0
		for ip in n.hallados: var h: Dictionary = n.hallados[ip]; var y := 200 + i * 86; i += 1; rect(240, y, 580, 78, C.card); title(h.nombre, 260, y + 28, 27); text("Día %d · %d de 4 · %s" % [h.dia, h.n, ip], 260, y + 58, 17, C.soft); btn("en" + ip, "Entrar" if h.ver == n.VERSION else "Otra versión", 640, y + 12, 166, 54, func(): n.unirse(ip), {"on": h.ver == n.VERSION and h.n < 4, "px": 20})
		rect(840, 200, 416, 460, C.card); text("O escribí el número del anfitrión", 1048, 226, 19, C.soft, "center", 390); title(_ip if _ip else "192.168.…", 1048, 268, 32, C.gold if _ip else C.soft, "center", 390)
		for k in 12: var t: String = "123456789.0<"[k]; btn("k%d" % k, t, 862 + (k % 3) * 126, 300 + (k / 3) * 70, 118, 62, func(): _ip = _ip.left(-1) if t == "<" else (_ip + t).left(15), {"bg": C.side2, "px": 28})
		btn("ir", "Entrar", 862, 590, 370, 58, func(): n.unirse(_ip), {"on": _ip.is_valid_ip_address()}); btn("nb", "Dejar de buscar", 240, 680, 280, 60, n.cortar, {"bg": C.mute})
	else:
		rect(240, 170, 500, 330, C.card); title("Abrir mi partida", 490, 216, 34, C.gold, "center"); parrafo("Tus amigos entran a tu súper. La plata, el local y las expediciones son de todos.\n\nSe guarda en tu visor.", 270, 260, 440, 21, C.soft); btn("ab", "Abrir", 340, 416, 300, 64, func(): n.crear())
		rect(756, 170, 500, 330, C.card); title("Entrar a la de otro", 1006, 216, 34, C.gold, "center"); parrafo("Llevás tu robot, tus pilas y tus mejoras. Tu súper queda guardado y te espera.", 786, 260, 440, 21, C.soft); btn("bu", "Buscar", 856, 416, 300, 64, func(): n.buscar(), {"bg": C.blue})
		text("Todos tienen que estar en el mismo wifi y con la misma versión del juego.", 748, 550, 21, C.ink, "center", 980); text("Si un compañero se apaga, ponele una pila en el pecho y revive.", 748, 586, 20, C.soft, "center", 980); text("Entre todos van a las expediciones; al refugio y a la feria, cada uno cuando quiere.", 748, 620, 20, C.soft, "center", 980)
func _lista_robots(n, y0: float) -> void:
	var L := [[app.robot.nombre + " (vos)", app.robot.look, sim.pa.X.vida, app.robot.nivel()]]
	for o in n.otros.values(): L.append([o.nombre, o.look, o.vida, o.vivo])
	for i in L.size(): var y := y0 + i * 82; rect(240, y, 1016, 74, C.card); rect(260, y + 13, 48, 48, Robot.COLORES[L[i][1].c1], 24); rect(274, y + 27, 20, 20, Robot.LUCES[L[i][1].luz], 10); title(L[i][0], 330, y + 38, 28, C.ink, "left", 420); text("Vida %d" % L[i][2], 900, y + 38, 21, C.soft); text("Pila %d %%" % roundi(L[i][3] * 100), 1080, y + 38, 21, C.red if L[i][3] < .15 else C.green, "left", 160, 700)
	if L.size() < 2: text("Todavía estás solo. Esperá a que entre alguien.", 748, y0 + 120, 22, C.soft, "center", 900)
