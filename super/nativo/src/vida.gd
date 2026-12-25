extends RefCounted
## Segunda tanda de reglas: empleados con carácter, clientes especiales, prisioneros, marca propia, mutaciones, fechas, bestias, modo aguante, sucursal y radio.
## Lo que se guarda vive en pa.X, igual que en paramo.gd.
const Datos := preload("res://src/datos.gd"); const E := preload("res://src/extra.gd")
const PRESO := {"cuerpo": "hombre", "piel": "#bd8660", "ropa": "#4a2a20", "pan": "#36342f", "bota": "#2e2a26", "pelo": "#2a1c14", "barba": 1.0, "ojos": 0.0, "l": [["pelo2", 7], ["bufanda", 8, "#5a2a20"]]}
const VISITAS := {
	"regateo": ["Doña Rebaja", "Regatea todo", {"cuerpo": "mujer", "piel": "#dcb698", "ropa": "#8f6353", "pan": "#4a4038", "bota": "#3a2a20", "pelo": "#c9c4ba", "barba": 0.0, "ojos": 1.0, "l": [["pelo4", 7], ["sombrero", 7, "#7a3f26"], ["bufanda", 8, "#a48f62"]]}],
	"inspectora": ["Inspectora Roldán", "Higiene y asentamientos", {"cuerpo": "mujer", "piel": "#99663f", "ropa": "#3f4a5a", "pan": "#26242a", "bota": "#1a1815", "pelo": "#1a1a1e", "barba": 0.0, "ojos": 1.0, "l": [["pelo3", 7], ["gorra", 7, "#3f4a5a"], ["antiparras", 7]]}],
	"raro": ["Coleccionista", "Paga con lo que tiene", {"cuerpo": "hombre", "piel": "#e4c6ae", "ropa": "#5f7f7a", "pan": "#76603f", "bota": "#4a3423", "pelo": "#8a3d24", "barba": 1.0, "ojos": 0.0, "l": [["pelo5", 7], ["antiparras", 7], ["mochila", 6]]}],
	"mutante": ["Don Musgo", "Mutante educado", {"cuerpo": "grande", "piel": "#6f9a4a", "ropa": "#4a3a4a", "pan": "#36342f", "bota": "#2e2a26", "pelo": "#3f5a2a", "barba": .5, "ojos": 2.0, "l": [["sombrero", 7, "#2a262a"], ["bufanda", 8, "#c9a25a"]]}],
	"liberado": ["El que soltaste", "Ex saqueador", PRESO], "preso": ["Saqueador rendido", "Con las manos en alto", PRESO]}
const DICE := {
	"regateo": "Ay, querido, qué precios. Yo compraba acá cuando esto era un baldío. Hacele una atención a una clienta de toda la vida.", "regateo2": "Mmm. Una moneda menos y me lo llevo.", "regateo_si": "¡Así da gusto! Después no digas que no te ayudo.", "regateo_no": "¡Ladrón! Le voy a contar a toda la cuadra.",
	"inspectora": "Inspección sorpresa. Vengo a mirar pisos, rincones y todo lo que camine con más de dos patas.", "inspectora_si": "Impecable. En este páramo no veía un piso así desde antes de las bombas. Le dejo el diploma.", "inspectora_no": "Esto es una vergüenza. Hay mugre hasta en el techo. La multa se paga ahora.", "inspectora_coima": "No vi nada. Usted tampoco me vio a mí.", "inspectora_mal": "¿Me está ofreciendo una coima? Eso es el doble.",
	"raro": "Plata no tengo. La plata es papel. Yo traigo cosas de verdad. ¿Cambiamos?", "raro_si": "Un placer tratar con alguien que entiende el valor de las cosas.",
	"mutante": "Buenas tardes. Disculpe la molestia. Ya sé que la gente se corre cuando entro. Busco pocas cosas y me voy enseguida.", "mutante_si": "Muchas gracias. Hacía años que nadie me daba el vuelto en la mano.", "mutante_amigo": "¿Presentarme? Qué amable. Buenas tardes a todos. Soy Musgo. Muerdo solamente galletitas.", "mutante_no": "Entiendo. No es la primera puerta. Que tenga buen día.", "mutante_fin": "Hoy una nena me dio la mano. Tome, esto lo guardaba para alguien que lo mereciera.",
	"preso": "¡No tires, no tires! Me rindo. Me obligan a robar, si no me dejan sin comida. ¿Qué vas a hacer conmigo?", "preso_suelta": "¿En serio? No me voy a olvidar de esto. Nunca.", "preso_entrega": "Los Faroleros… bueno. Por lo menos ahí hay luz.", "preso_trabajo": "¿Trabajo? ¿Con sueldo y todo? No te voy a fallar, jefe.",
	"liberado": "¿Te acordás de mí? Me soltaste cuando podías no hacerlo. Me junté con gente buena. Esto es para vos."}
const NENE := [
	["Acá Nené, en la frecuencia de los que no duermen. Contame, m'hijo: ¿qué extrañás del mundo de antes?", [["Los domingos con ravioles", "Ay, los ravioles. Mañana le digo a todo el barrio que en tu súper hay fideos de sobra.", {"rep": 1}], ["Nada: esto es mejor", "Je. Mentiroso. Pero me gusta cómo pensás.", {"xp": 30}]]],
	["Che, me preguntan si es cierto que en tu súper aceptan a todo el mundo. ¿Qué les digo?", [["A todos, hasta a los mutantes", "Así se habla. Hay uno que me escucha siempre. Se va a poner contento.", {"rep": 2}], ["A los que pagan", "Bueno, comercio es comercio. Lo digo con otras palabras.", {"plata": 6000}]]],
	["Tengo una duda y hace noches que no me deja dormir. Si pudieras apretar un botón y que todo vuelva atrás, ¿lo apretás?", [["Sí, sin pensarlo", "Yo también, m'hijo. Yo también.", {"xp": 30}], ["No. Acá conocí gente que vale", "Me hiciste lagrimear, desgraciado.", {"rep": 1, "xp": 20}]]],
	["Se escucha un golpeteo en la frecuencia vieja. Tres cortos, tres largos. Alguien pide ayuda desde el subte.", [["Avisale a la Caravana", "Los encontraron. Eran cuatro y un gato. Te mandan saludos y chatarra.", {"chat": 15, "fac": {"cara": 3}}], ["Avisale a los Faroleros", "Bajaron con reflectores y los sacaron a todos. El gato, también.", {"fac": {"faro": 3}, "xp": 40}]]],
	["Hoy es mi cumpleaños. No digas la edad al aire. ¿Me dedicás un tema?", [["El tango que más te guste", "Ese lo bailé con mi marido la noche antes. Gracias, m'hijo.", {"rep": 2}], ["Una marcha, para despertar a todos", "¡Me saltaron los dientes de la risa!", {"xp": 40}]]]]
const RADIO_MENU := "Estás al aire. La cuadra entera te escucha. ¿Qué hacemos?"
const LOCUTOR := "Vecinas, vecinos: en Súper Apocalipsis hoy hay ofertas que no se van a repetir. Vengan antes de que se largue la tormenta."
const SENTIDO := ["No hay nada como lo casero", "¿Y esto quién lo hizo?"]
var pa; var s; var X: Dictionary; var agu = null; var bes = null; var aca := true; var _r := 0.0; var _lab := 0.0

func _init(p) -> void:
	pa = p; s = p.s; X = p.X
	if not Datos.BY.has("marca"):
		for e in [["marca", "marca", 98], ["fecha", "fecha", 99]]: var q := {"i": e[2], "id": e[0], "name": "Marca propia", "brand": "", "shape": "lata", "w": .1, "h": .15, "d": .1, "cost": 260, "box": 12, "keep": "seco", "lic": e[1], "bg": "#8f1f1f", "fg": "#ffffff"}; Datos.PROD.append(q); Datos.BY[e[0]] = q
	for q in Datos.PROD:
		if s.S.mk.size() and not s.S.mk.has(q.id): s.S.mk[q.id] = 1.0; s.S.price[q.id] = roundi(q.cost * 1.72 / 5.0) * 5
	for e in s.S.staff: nace_empleado(e)
	etiqueta()
func azar() -> float: return s.rnd()
func uno(a: Array) -> Variant: return a[mini(a.size() - 1, int(azar() * a.size()))]
func msg(t: String) -> void: s.emit("msg", t)

# ---------- cuánto pesa cada cosa ----------
func dif() -> Array: return E.DIF[clampi(X.dif, 0, 2)]
func k_dano() -> float: return dif()[1] * (1 + .2 * X.plus) * (.75 if X.mut.has("piel") else 1.0)
func k_hp() -> float: return dif()[2] * (1 + .35 * X.plus) * (1 + .08 * agu.ola if agu else 1.0)
func k_gente() -> float: return 1 - (.03 if pa.flag("musgo") else .06) * X.mut.size()
func vende(p: Dictionary) -> bool: return (p.id == "marca" and X.marca != null) or (p.id == "fecha" and fecha() != "")
func k_prod(p: Dictionary) -> float: # cuánto se pide un producto, por la receta y los avisos de la radio
	return ((.25 + 2.6 * gusto()) if p.id == "marca" else 1.0) * (1.9 if X.aviso and X.aviso.lic == p.lic and X.aviso.d >= s.S.day else 1.0)

# ---------- fechas ----------
func fecha(d := -1) -> String:
	var n: int = posmod((s.S.day if d < 0 else d) - 1, 48) + 1
	for k in E.FECHAS:
		if n >= E.FECHAS[k].desde and n <= E.FECHAS[k].hasta: return k
	return ""
func falta_fecha() -> Array: # [nombre, días que faltan]
	for i in 49:
		var k := fecha(s.S.day + i)
		if k: return [E.FECHAS[k].t, i]
	return ["", 0]
func etiqueta() -> void: # pone al día los dos productos que cambian: el de la fecha y la marca propia
	var k := fecha(); var q: Dictionary = Datos.BY.fecha
	if k: var p: Array = E.FECHAS[k].prod; q.merge({"name": p[0], "brand": p[1], "shape": p[2], "bg": p[3], "fg": p[4], "cost": p[5]}, true); q.merge({"lata": {"w": .09, "h": .2, "d": .09}, "taza": {"w": .11, "h": .11, "d": .1}, "caja": {"w": .17, "h": .15, "d": .17}}[p[2]], true)
	var m = X.marca
	if m: var t: Array = E.MARCA.tipos[m.tipo]; var bg: String = E.MARCA.col[m.col]; Datos.BY.marca.merge({"name": "%s %s" % [E.MARCA.a[m.a], E.MARCA.b[m.b]], "brand": t[0], "shape": t[1], "w": t[2], "h": t[3], "d": t[4], "bg": bg, "fg": "#ffe9a0" if m.col != 3 else "#2a1f14", "cost": E.MARCA.cal[m.cal][1]}, true)
	for c in Datos._lay.keys():
		if c.begins_with("marca|") or c.begins_with("fecha|"): Datos._lay.erase(c)
	s.emit("etiqueta")
func _liquida(id: String) -> void: # se terminó la fecha: el sobrante se vende a mitad de precio
	var n: int = s.stockOf(id) + s.boxedOf(id)
	for f in s.S.furn:
		for q in f.get("slots", []):
			if q.p == id: q.p = ""; q.n = 0
	for b in s.S.boxes.duplicate():
		if b.p == id: s.sacar(s.S.boxes, b)
	for t in s.S.truck: t.cart.erase(id)
	if n: s.earn(roundi(n * Datos.BY[id].cost * .5), false); msg("Se liquidaron %d que sobraron de la fecha" % n)

# ---------- marca propia ----------
func ideal() -> Array: # lo que le gusta a este barrio; cambia de a poco cada 30 días
	if X.gus == null: X.gus = [int(azar() * 5), int(azar() * 5), int(azar() * 3)]
	return X.gus
func gusto() -> float: # 0 a 1
	if X.marca == null: return 0.0
	var g := ideal(); var m: Dictionary = X.marca; var d := pow(m.sab - g[0], 2) + pow(m.pic - g[1], 2) + pow((m.bri - g[2]) * 1.4, 2); return exp(-d / 6.0) * [.6, .85, 1.0][m.cal]
func crear(m: Dictionary) -> bool:
	var c := 60000 if X.marca == null else 15000
	if s.S.lvl < 10 or s.S.money < c: return false
	var nueva: bool = X.marca == null
	s.pay(c, "varios"); X.marca = m.duplicate(); etiqueta(); s.S.price.marca = roundi(Datos.BY.marca.cost * 1.72 / 5.0) * 5; s.emit("tags"); s.emit("items")
	for f in s.S.furn:
		for k in f.get("slots", []).size():
			if f.slots[k].p == "marca": f.slots[k].n = mini(f.slots[k].n, s.cap(f, k, Datos.BY.marca)) # el envase nuevo puede ser más grande
	if nueva: s.gain(120); s.stat("marca"); s.dropBox("marca", 12)
	s.emit("goalito"); return true
func opina(c: Dictionary) -> void: # pistas de qué cambiar en la receta
	if X.marca == null or not c.cart.any(func(e): return e.p == "marca"): return
	s.stat("propios")
	if azar() > .45: return
	var g := ideal(); var m: Dictionary = X.marca; var o := []
	if m.sab > g[0]: o.append("Demasiado dulce para mí")
	if m.sab < g[0]: o.append("Le falta dulzura")
	if m.pic > g[1]: o.append("¡Pica como el demonio!")
	if m.pic < g[1]: o.append("Le falta picante")
	if m.bri > g[2]: o.append("¿Es normal que brille?")
	if m.bri < g[2]: o.append("Podría brillar un poco más")
	if m.cal == 0: o.append("Se nota que son sobras")
	s.say(c, uno(o) if o.size() else "¡Lo más rico del páramo!")

# ---------- empleados ----------
func nace_empleado(e: Dictionary) -> void:
	if not e.has("ras"): e.ras = ["charla", "rayo", "valiente", "miedoso", "dormilon", "prolijo", "mano", "cantor"][int(e.seed / 7) % 8]
	if not e.has("her"): e.her = 0
	if not e.has("am"): e.am = {}
func vel(e: Dictionary) -> float:
	if not e.has("ras"): nace_empleado(e)
	var v: float = E.RASGOS[e.ras][2]
	if e.ras == "dormilon": v = .8 if s.S.t < 780 else 1.18
	for o in s.S.staff:
		var a: int = e.am.get(str(o.id), 0); v *= 1.05 if a >= 50 else (.93 if a <= -50 else 1.0)
	return v * (.5 if e.her > 0 else 1.0)
func k_sueldo(e: Dictionary) -> float: return {"mano": .75, "deuda": .5}.get(e.get("ras", ""), 1.0)
func afinidad(a: Dictionary, b: Dictionary, d: int) -> void:
	var x := str(b.id); var y := str(a.id); var v0: int = a.am.get(x, 0); var v := clampi(v0 + d, -100, 100); a.am[x] = v; b.am[y] = v
	if v0 < 50 and v >= 50: msg("%s y %s se hicieron amigos\nTrabajan mejor juntos" % [a.name, b.name])
	if v0 > -50 and v <= -50: msg("%s y %s no se hablan más\nPodés hacer que se amiguen, en Personal" % [a.name, b.name])
func paces(a: Dictionary) -> bool: # asado para limar asperezas
	if s.S.money < 8000: return false
	var hubo := false
	for o in s.S.staff:
		if a.am.get(str(o.id), 0) < 0: a.am[str(o.id)] = 10; o.am[str(a.id)] = 10; hubo = true
	if hubo: s.pay(8000, "personal"); s.emit("cash")
	return hubo
func cura(e: Dictionary) -> bool:
	if e.her <= 0 or X.vendas < 1: return false
	X.vendas -= 1; e.her = 0; e.say = "Gracias, jefe"; e.sayT = 4.0; s.gain(15); s.emit("venda"); return true
func libres() -> Array: return s.S.staff.filter(func(e): return e.her <= 0 and not e.has("bot") and not e.get("suc", false))
func _dia_personal() -> void:
	var L: Array = s.S.staff
	for e in L.duplicate():
		nace_empleado(e); e.her = maxi(0, e.her - 1)
		if e.ras == "mano" and azar() < .3: var c := roundi(maxi(0, s.S.money) * .006); s.pay(c, "varios"); msg("Faltan %s en la caja. ¿Habrá sido %s?" % [Datos.pesoK(c), e.name])
		if e.ras == "rayo" and azar() < .2 and s.S.dirt.size() < 14: s.S.dirt.append({"id": s.nid(), "x": 2.0 + azar() * 3, "z": -2.0 - azar() * 3, "s": 1.0})
		if e.ras == "charla": s.happy(.4)
		if e.ras == "deuda" and s.S.day - int(e.get("pre", 0)) < 12 and azar() < .035:
			var c := roundi(maxi(0, s.S.money) * .03); s.pay(c, "asaltos"); s.fire(e); msg("%s se fue de noche con %s\nConfiaste y salió mal" % [e.name, Datos.pesoK(c)])
	if L.size() > 1 and azar() < .6:
		var a: Dictionary = uno(L)
		var b: Dictionary = uno(L)
		if not is_same(a, b): afinidad(a, b, (1 if (a.seed + b.seed) % 5 > 1 else -1) * (12 + int(azar() * 20)))
func _personal(dt: float) -> void: # charlas, peleas y heridos
	_r -= dt
	for e in s.S.staff:
		if e.get("sayT", 0.0) > 0:
			e.sayT -= dt
			if e.sayT <= 0: e.say = ""
	if _r > 0: return
	_r = .5; var L: Array = s.S.staff
	for f in s.foes:
		if f.kind == "bug" or not f.st in ["come", "loot"]: continue
		for e in L:
			if e.her <= 0 and e.ras != "miedoso" and Vector2(e.x - f.x, e.z - f.z).length() < 1.2 and azar() < .16: e.her = 2; e.say = "¡Ay! ¡Me dieron!"; e.sayT = 4.0; s.emit("herido", e)
	if s.raid or L.size() < 2 or azar() > .05: return
	var a: Dictionary = uno(L)
	for b in L:
		if is_same(a, b) or Vector2(a.x - b.x, a.z - b.z).length() > 2.2: continue
		var v: int = a.am.get(str(b.id), 0); a.say = uno(E.CHARLAS["mal" if v < -25 else "bien"]); a.sayT = 3.5; afinidad(a, b, -2 if v < -25 else 2); return

# ---------- prisioneros ----------
func puede_rendirse(f: Dictionary) -> bool: # el último que queda en pie, malherido
	if f.kind != "raider" or f.has("exp") or f.has("_nr") or agu or f.hp <= 0 or f.hp > f.max * .5 or s.raid == null or s.raid.left > 0 or s.raid.boss: return false
	if s.foes.filter(func(g): return g.kind != "bug" and g.st != "down").size() > 1: return false
	f._nr = true; return azar() < .55
func rinde(f: Dictionary) -> void:
	s.restock(f.loot); s.sacar(s.foes, f); var a := {"id": s.nid(), "np": "preso", "seed": f.seed, "kind": "amigo", "x": f.x, "z": f.z, "ang": f.ang, "st": "espera", "say": "¡Me rindo!", "sayT": 5.0, "habla": false, "t": 0.0, "lug": 9, "mov": false, "fear": true}
	nace(a, "preso"); pa.amigos.append(a); s.emit("rinde", a)
func _preso(v: Dictionary) -> void:
	var rol := ""
	for k in ["limpieza", "repositor", "guardia"]:
		if not rol and s.S.lvl >= Datos.ROLES[k].lvl and s.cuantos(k) < Datos.ROLES[k].max: rol = k
	pa._dice(v, DICE.preso, [["Andate y no vuelvas", func(): X.pres.append({"d": s.S.day + 3 + int(azar() * 5), "b": azar() < .62}); pa.quiere("oxi", 5); _fin(v, "preso_suelta"), true], ["Te van a venir a buscar los Faroleros", func(): pa.quiere("faro", 6); pa.quiere("oxi", -4); s.earn(3000 + s.S.lvl * 200, false); s.emit("cash"); _fin(v, "preso_entrega"), true],
		["Te doy trabajo" + (" de " + Datos.ROLES[rol].name.to_lower() if rol else ": no hay lugar"), func(): _contrata(v, rol), rol != ""]])
func _contrata(v: Dictionary, rol: String) -> void:
	var e := {"id": s.nid(), "role": rol, "name": uno(Datos.NAMES), "lvl": 1, "x": v.x, "z": v.z, "ang": 0.0, "seed": v.seed, "f": null, "ras": "deuda", "her": 1, "am": {}, "pre": s.S.day}; s.S.staff.append(e); s.happy(1); s.stat("segundas"); v.gone = true; pa.charla = null; s.emit("charla"); s.emit("hire", e); s.emit("voz", "preso_trabajo")
func _fin(v: Dictionary, k: String, extra := "") -> void: v.fear = false; s.stat("charlas"); pa._dice(v, DICE[k] + ("\n\n" + extra if extra else ""))

# ---------- visitas especiales ----------
func agendar(ag: Array) -> void:
	var L: int = s.S.lvl; var h := func(): return 540 + azar() * 600
	if L >= 3 and azar() < .3: ag.append([h.call(), "regateo"])
	if L >= 5 and azar() < .24: ag.append([h.call(), "raro"])
	if L >= 7 and azar() < .24: ag.append([h.call(), "mutante"])
	if L >= 4 and s.S.day - int(X.insp) >= 5 and azar() < .3: ag.append([h.call(), "inspectora"])
	if L >= 9 and s.S.event and s.S.event.has("storm") and azar() < .45: ag.append([680 + azar() * 380, "bestia"])
	for p in X.pres.duplicate():
		if s.S.day < p.d: continue
		s.sacar(X.pres, p)
		if p.b: ag.append([h.call(), "liberado"])
		elif not s.S.raidAt: s.S.raidAt = 600 + azar() * 300; msg("El saqueador que soltaste contó cómo entrar\nHoy vuelven")
func nace(a: Dictionary, que: String) -> bool: # completa a quien llega
	if not VISITAS.has(que): return false
	var v: Array = VISITAS[que]; a.name = v[0]; a.ofi = v[1]; a.look = v[2]; a.ron = 0
	if que in ["regateo", "raro", "mutante"]:
		var hay: Array = s.products().filter(func(q): return s.stockOf(q.id) >= 2); var p: Dictionary = uno(hay if hay.size() else s.products()); a.p = p.id; a.n = clampi(s.stockOf(p.id), 2, 4 + int(azar() * 5)); a.pre = roundi(a.n * s.market(p) * .55 / 10.0) * 10
	if que == "raro": a.paga = uno([{"semi": {uno(E.SEMI.keys()): 3}}, {"chat": 12 + s.S.lvl / 2}, {"obj": uno(E.OBJ.keys())}, {"nafta": 1, "vendas": 1}, {"yodo": 2}]); a.n = maxi(a.n, 4)
	return true
func habla(v: Dictionary) -> bool:
	match v.np:
		"regateo": _regateo(v)
		"inspectora": pa._dice(v, DICE.inspectora, [["Pase, mire tranquila", func(): v.st = "ronda"; v.ruta = [[1.5, -2.5], [s.dim().x - 1.5, -2.5], [s.dim().x / 2.0, -s.dim().y + 1.5]]; X.insp = s.S.day; pa.despues(), true], ["¿Y si le regalo esta chatarra? (20)", func(): _coima(v), X.chat >= 20]])
		"raro": pa._dice(v, DICE.raro + "\n\nQuiere %d de %s. Te da: %s." % [v.n, pa.nombre(v.p), _pago(v.paga)], [["Trato hecho", func(): _paga_raro(v), pa.tengo(v.p) >= v.n], ["Acá se paga con plata", pa.chau.bind(v), true]])
		"mutante": _mutante(v)
		"preso": _preso(v)
		"liberado": pa._dice(v, DICE.liberado, [["Gracias. Cuidate", func(): var r: String = pa.da({"chat": 30 + s.S.lvl, "obj": uno(E.OBJ.keys()), "fac": {"oxi": 6}, "xp": 60}); pa.chau(v); msg(r), true]])
		_: return false
	return true
func _pago(d: Dictionary) -> String:
	for k in d:
		if k == "semi": return "3 semillas de " + E.SEMI[d.semi.keys()[0]].to_lower()
		if k == "obj": return E.OBJ[d.obj][0].to_lower()
		if k == "nafta": return "un bidón de nafta y una venda"
		return "%d %s" % [d[k], "de chatarra" if k == "chat" else "pastillas de yodo"]
	return ""
func _paga_raro(v: Dictionary) -> void:
	if pa.tengo(v.p) < v.n: return
	pa.sacar(v.p, v.n); s.gain(25); s.stat("tratos"); _fin(v, "raro_si", pa.da(v.paga)); s.emit("cash")
func _regateo(v: Dictionary) -> void:
	var lista := roundi(v.n * s.S.price[v.p]); var medio := roundi((v.pre + lista) / 20.0) * 10; var hay: bool = pa.tengo(v.p) >= v.n
	pa._dice(v, (DICE.regateo if v.ron == 0 else DICE.regateo2) + "\n\nOfrece %s por %d de %s. En góndola valen %s." % [Datos.pesoK(v.pre), v.n, pa.nombre(v.p), Datos.pesoK(lista)], [["Está bien, llévelo", func(): _vende(v, v.pre), hay], ["Partamos: " + Datos.pesoK(medio), func(): _sube(v, medio, .62), hay and v.ron < 3], ["El precio es el precio", func(): _sube(v, lista, .3), hay], ["Hoy no, señora", func(): _fin(v, "regateo_no"); s.happy(-.3), true]])
func _sube(v: Dictionary, a: int, k: float) -> void:
	v.ron += 1
	if azar() < k: _vende(v, a)
	elif v.ron >= 3 or azar() < .25: _fin(v, "regateo_no"); s.happy(-.3)
	else: v.pre = roundi(v.pre * 1.08 / 10.0) * 10; _regateo(v)
func _vende(v: Dictionary, a: int) -> void:
	if pa.tengo(v.p) < v.n: return
	pa.sacar(v.p, v.n); s.earn(a); s.stat("units", v.n); s.stat("cust"); s.gain(8 + v.n); s.happy(.5); s.emit("cash"); _fin(v, "regateo_si" if v.np == "regateo" else "mutante_si", "+ " + Datos.pesoK(a))
func _mutante(v: Dictionary) -> void:
	var hay: bool = pa.tengo(v.p) >= v.n; var n: int = X.flags.get("musgo_n", 0); v.pre = roundi(v.n * s.S.price[v.p] * 1.15)
	if n >= 3 and not pa.flag("musgo"): X.flags.musgo = s.S.day; _fin(v, "mutante_fin", pa.da({"obj": "globo", "rep": 8, "xp": 150})); return
	pa._dice(v, DICE.mutante + "\n\nBusca %d de %s." % [v.n, pa.nombre(v.p)], [["Acá tiene · " + Datos.pesoK(v.pre), func(): _vende(v, v.pre), hay], ["Le presento a los vecinos", func(): X.flags.musgo_n = n + 1; s.happy(1); s.gain(20); v.amigo = true; _fin(v, "mutante_amigo"), not pa.flag("musgo")], ["Mejor en otro momento", func(): s.happy(-.5); _fin(v, "mutante_no"), true]])
func _coima(v: Dictionary) -> void:
	X.chat -= 20; X.insp = s.S.day
	if azar() < .6: _fin(v, "inspectora_coima")
	else: var c: int = mini(14000 + s.S.lvl * 1200, maxi(4000, s.S.money / 6)); s.pay(c, "varios"); s.happy(-2); _fin(v, "inspectora_mal", "− " + Datos.pesoK(c))
func ronda(v: Dictionary, dt: float) -> void: # la inspectora recorre el local y vuelve
	if v.ruta.size():
		var q: Array = v.ruta[0]; var p: Vector2 = s.near(q[0], q[1])
		if s.go(v, p.x, p.y, 1.1, dt, .3): v.ruta.pop_front(); v.say = uno(["Mmm…", "Ajá", "A ver acá abajo", "Interesante"]); v.sayT = 2.5
		return
	v.st = "espera"; v.t = 0.0; var mal: int = s.S.dirt.size() + 2 * s.foes.filter(func(f): return f.kind == "bug" and f.st != "down").size() + s.S.dirt.filter(func(d): return d.get("k") == "sangre").size()
	if mal <= 2: var c: int = 15000 + s.S.lvl * 900; s.stat("diplomas"); s.earn(c, false); s.happy(5); s.gain(60 + s.S.lvl * 3); _fin(v, "inspectora_si", "+ %s · +5 de fama" % Datos.pesoK(c))
	else: var c: int = mini(7000 + s.S.lvl * 700, maxi(2000, s.S.money / 8)); s.pay(c, "varios"); s.happy(-3); _fin(v, "inspectora_no", "− %s · −3 de fama" % Datos.pesoK(c))
	s.emit("espera", v)
func _asusta(dt: float) -> void: # la gente se corre del mutante, hasta que lo conoce
	if pa.flag("musgo"): return
	for a in pa.amigos:
		if a.np != "mutante" or a.get("amigo", false) or a.z > 0: continue
		for c in s.cust:
			if c.st == "next" and c.z < 0 and Vector2(c.x - a.x, c.z - a.z).length() < 4 and azar() < dt * .12: s.say(c, "¡Un mutante!"); c.list = []; s.happy(-.05)

# ---------- radiación y mutaciones ----------
func radia(n: float) -> void:
	if X.mut.size() >= E.MUT.size(): return
	X.rad = clampf(X.rad + n, 0, 100)
	if X.rad >= 100: var k: String = uno(E.MUT.keys().filter(func(q): return not X.mut.has(q))); X.mut.append(k); X.rad = 0.0; s.emit("muta", k)
func yodo() -> bool:
	if X.yodo < 1 or X.rad <= 0: return false
	X.yodo -= 1; X.rad = maxf(0, X.rad - 40); s.emit("venda"); return true
func desmuta(k: String) -> bool: # el doctor Vidal la revierte
	if not X.mut.has(k) or s.S.money < 50000 or X.yodo < 2: return false
	s.pay(50000, "varios"); X.yodo -= 2; X.mut.erase(k); s.emit("venda"); return true

# ---------- modo aguante ----------
func puede_aguante() -> String:
	if X.fin == "" and s.S.lvl < 15: return "Nivel 15"
	if s.S.phase != "closed": return "Con el súper cerrado"
	return "" if s.raid == null and pa.golpes == null and not agu else "Ahora no"
func aguanta() -> void:
	if puede_aguante() == "": agu = {"ola": 0, "mal": 0, "t": 5.0}; pa.nocheT = -2; X.barr = [pa.hp_barr(), pa.hp_barr()]; s.emit("aguante", 0)
func ola_fin(robo: bool) -> void:
	if robo: agu.mal += 1
	else: X.chat += 2 + agu.ola; s.gain(10 + agu.ola * 4)
	if agu.mal >= 3: rinde_aguante()
	else: agu.t = 7.0; X.vida = minf(100, X.vida + 12); X.barr = [minf(pa.hp_barr(), X.barr[0] + 3), minf(pa.hp_barr(), X.barr[1] + 3)]; s.emit("ola", [agu.ola, agu.mal])
func rinde_aguante() -> void:
	if agu == null: return
	var n: int = agu.ola - 1; var rec: bool = n > X.agu; X.agu = maxi(X.agu, n); agu = null; s.raid = null; s.foes = []; pa.fuegos = []; s.stat("aguantes"); s.emit("aguante", [n, rec])

# ---------- bestias gigantes ----------
func llega_bestia() -> void:
	if bes == null: bes = {"x": -44.0, "hp": 40.0 + s.S.lvl * 1.5, "max": 40.0 + s.S.lvl * 1.5, "enojo": 0.0, "st": "pasa", "t": 0.0, "g": 0.0, "d": 1.0}; s.emit("bestia", "llega")
func oye(n: float) -> void: # ruidos que hace el jugador
	if bes and bes.st == "pasa" and absf(bes.x - 4) < 20: bes.enojo += n
func hiere(n: float) -> void:
	if bes == null or bes.st == "cae": return
	bes.hp -= n; bes.d = 1.0; bes.g = .3
	if bes.st == "pasa" and absf(bes.x - 4) < 24: bes.enojo += 3
	if bes.hp <= 0: bes.st = "cae"; bes.t = 0.0; s.stat("bestias"); s.gain(150 + s.S.lvl * 8); X.chat += 80 + s.S.lvl; s.earn(40000 + s.S.lvl * 2000, false); s.happy(6); s.emit("bestia", "cae"); s.checkGoals()
func _bestia(dt: float) -> void:
	var b: Dictionary = bes; b.t += dt; b.g = maxf(0, b.g - dt)
	match b.st:
		"pasa":
			b.x += dt * 1.9
			if absf(b.x - 4) < 13 and pa.apagon <= 0 and aca: b.enojo += dt * .42 # con las luces prendidas se acerca a mirar
			if b.enojo > 5: b.st = "ataca"; b.t = 0.0; b.g = 3.0; s.emit("bestia", "ataca")
			elif b.x > 52: bes = null; s.happy(2); s.gain(40 + s.S.lvl * 2); s.stat("silencios"); s.emit("bestia", "fue")
		"ataca":
			b.x = move_toward(b.x, 4.0, dt * 2.6)
			if absf(b.x - 4) < 1 and b.g <= 0:
				b.g = 4.2; s.emit("bestia", "golpe"); var q: Vector2i = s.dim()
				for i in 2:
					if s.S.dirt.size() < 14: s.S.dirt.append({"id": s.nid(), "x": 1 + azar() * (q.x - 2), "z": -1 - azar() * (q.y - 2), "s": 1.0})
				for f in s.S.furn:
					for u in f.get("slots", []):
						if u.n > 0 and azar() < .06: u.n -= 1
				s.emit("items")
				if pa.yo != null and aca and pa.yo.y > -3.5: pa.golpea(14)
				for o in s.otros:
					if o.p.y > -3.5: pa.golpea(14, o.id)
			if b.t > 34: b.st = "pasa"; b.enojo = -99.0; b.x = maxf(b.x, 4.0)
		"cae":
			if b.t > 9: bes = null
func apaga_todo() -> void: # la llave general: oscuridad a propósito
	if pa.apagon > 0: pa.apagon = 0; s.emit("luz")
	else: pa.apagon = 75.0; pa._g = 0.0; s.emit("apagado")

# ---------- segundo local ----------
func puede_sucursal(k: String) -> String:
	if X.suc != null: return "Ya tenés una"
	if s.S.lvl < 22: return "Nivel 22"
	if X.exp.get(k, 0) < 4: return "Limpialo: %d de 4 viajes" % X.exp.get(k, 0)
	return "" if s.S.money >= 350000 else Datos.pesoK(350000)
func abre_sucursal(k: String) -> void:
	if puede_sucursal(k) == "": s.pay(350000, "local"); X.suc = {"k": k, "st": 0, "enc": null, "ay": 0, "tot": 0}; s.stat("sucursal"); s.gain(400); s.emit("goalito"); s.checkGoals()
func encarga(id: Variant) -> void:
	for e in s.S.staff:
		if e.get("suc", false): e.erase("suc")
		if id != null and e.id == id: s.release(e); e.suc = true
	X.suc.enc = id
func surte(c: int) -> void:
	if s.S.money >= c: s.pay(c, "mercadería"); X.suc.st += roundi(c * 1.0); s.emit("cash")
func _dia_sucursal() -> void:
	var u = X.suc
	if u == null: return
	var e = null
	for q in s.S.staff:
		if q.get("suc", false): e = q
	u.enc = e.id if e else null
	if e == null: u.ay = 0; return
	var v: int = mini(u.st, roundi((14000 + s.S.lvl * 1600) * (.75 + .12 * e.lvl) * (.7 + s.S.rep / 200.0))); u.st -= v; u.ay = roundi(v * 1.62); u.tot += u.ay
	if u.ay: s.earn(u.ay); msg("La sucursal vendió " + Datos.pesoK(u.ay))
	if u.st < v: msg("La sucursal se queda sin mercadería")

# ---------- radio ----------
func radio() -> void:
	var o := [["Cambiar la música", func(): X.tema = {"radio": "tango", "tango": "surf", "surf": "marcha", "marcha": "radio"}[X.tema]; s.emit("tema"); radio(), true]]
	if s.S.day > X.airD: o.append(["Pasar un aviso del súper", _aviso, true]); o.append(["Charlar con Nené", _nene, true])
	o.append(["Apagar el micrófono", pa.despues, true]); pregunta("Radio Barrio", "Tu propia frecuencia", RADIO_MENU, o)
func _aviso() -> void:
	var l: Array = Datos.LIC.filter(func(q): return s.S.lic.has(q.id)); l.shuffle(); var o := []
	for q in l.slice(0, 4): o.append(["Oferta en " + q.name.to_lower(), func(): X.airD = s.S.day; X.aviso = {"lic": q.id, "d": s.S.day + 1}; pregunta("Radio Barrio", "En el aire", LOCUTOR + "\n\nHasta mañana se vende mucho más: " + q.name.to_lower()), true])
	pregunta("Radio Barrio", "En el aire", "¿Qué querés promocionar?", o)
func _nene() -> void:
	X.airD = s.S.day; var n: Array = NENE[int(X.airD) % NENE.size()]; pregunta("Nené Ruda", "Del otro lado de la radio", n[0], n[1].map(func(q): return [q[0], func(): pregunta("Nené Ruda", "Del otro lado de la radio", q[1] + "\n\n" + pa.da(q[2])), true]))
func pregunta(quien: String, ofi: String, t: String, ops := []) -> void: # un cartel delante del jugador, en cualquier lugar
	pa._dice({"np": "aviso", "name": quien, "ofi": ofi, "st": "espera"}, t, ops if ops.size() else [["Seguir", pa.despues, true]])

# ---------- partida nueva plus ----------
func hereda() -> Dictionary: # lo que pasa a la vuelta siguiente
	return {"plus": X.plus + 1, "armas": X.armas, "arma": X.arma, "tal": X.tal, "trof": X.trof, "mios": X.mios, "prem": X.prem, "agu": X.agu, "vendas": X.vendas, "chat": 60, "dif": X.dif, "cuad": X.cuad.filter(func(q): return q.get("ref", false))}

# ---------- día y paso ----------
func dia(primero: bool) -> void:
	bes = null; agu = null
	if primero: return
	if fecha(s.S.day - 1) and not fecha(): _liquida("fecha")
	if fecha() and not fecha(s.S.day - 1): etiqueta(); s.S.mk.fecha = 1.0; s.S.price.fecha = roundi(Datos.BY.fecha.cost * 1.72 / 5.0) * 5; s.dropBox("fecha", 12); msg(E.FECHAS[fecha()].t + "\nLlegó una caja de " + Datos.BY.fecha.name.to_lower())
	if s.S.day % 30 == 0 and X.gus: X.gus[int(azar() * 2)] = int(azar() * 5)
	_dia_personal(); _dia_sucursal(); X.salF = false
func tick(dt: float) -> void:
	for a in pa.amigos:
		if a.get("sayT", 0.0) > 0:
			a.sayT -= dt
			if a.sayT <= 0: a.say = ""
	_personal(dt); _asusta(dt)
	if s.S.event and s.S.event.has("storm") and aca and pa.yo != null and pa.yo.y > 0 and s.S.phase == "open": radia(dt * (.5 if pa.pico <= 0 else 1.2))
	if X.mut.has("pulmon"): X.vida = minf(100, X.vida + dt * .35)
	if bes: _bestia(dt)
	if agu and s.raid == null:
		agu.t -= dt
		if agu.t <= 0:
			agu.ola += 1
			s.startRaid(mini(14, 2 + agu.ola))
			s.raid.agu = true
			if agu.ola % 4 == 0: s.raid.boss = true; s.raid.j = ["caldera", "mecha", "martillo", "enjambre"][(agu.ola / 4 - 1) % 4]
