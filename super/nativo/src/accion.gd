extends RefCounted
## Lo que se hace con las manos fuera de atender: hablar, revisar objetos, pelear, encender el generador, cuidar plantas, cocinar y viajar.
const Datos := preload("res://src/datos.gd"); const Sim := preload("res://src/sim.gd"); const Mundo := preload("res://src/mundo.gd"); const Gente := preload("res://src/gente.gd"); const Viaje := preload("res://src/viaje.gd"); const E := preload("res://src/extra.gd"); const Pantalla := preload("res://src/pantalla.gd"); const Panel_ := preload("res://src/panel.gd"); const Manos := preload("res://src/manos.gd"); const Deco := preload("res://src/deco.gd"); const Feria := preload("res://src/feria.gd"); const Ruta := preload("res://src/ruta.gd")
const TAPIA := Vector3(-4.93, 0, -1.3) # la puerta tapiada, en la pared del fondo del depósito
const LIBRES := ["ui", "belt", "box", "fuego", "tablero", "persiana", "cofre", "salida", "npc", "gota", "tapia", "pizarra", "pared", "emp"] # con esto delante el gatillo no dispara
const COL := {"npc": "#ffd27a", "obj": "#ffd27a", "cofre": "#ffd27a", "salida": "#8dffb8", "tablero": "#a8d84a", "persiana": "#ff9a4a", "gota": "#8fd4f5", "fuego": "#ff7a3a", "cantero": "#8fd46a", "olla": "#ffb35a", "mascota": "#ffc0a0", "repisa": "#ffd27a", "cama": "#c0b0ff", "radio": "#ffd27a", "banco": "#a8d84a", "tapia": "#c9a25a", "emp": "#ff9a8a", "puesto": "#ffd27a", "pato": "#ffe08a", "pared": "#ffd27a", "pizarra": "#ffd27a", "bestia": "#ff5a3a"}
var g; var sitio = null; var dlg := Panel_.new(); var cambiando := false; var negro := 0.0; var rojo := 0.0; var tiros := 2; var ult = null; var vuelta: Array = []; var tajo := {}; var linterna: MeshInstance3D; var caza := false; var foco := Vector3.FORWARD; var tir := 0.0; var visto := {}; var mn: Manos; var deco: Deco; var feria: Feria; var _lfin := 0; var _lprox := 0; var _pie := 0.0; var _aire := 40.0; var _cai := 0
var pa: get = _pa
func _pa(): return g.sim.pa
func _init(main) -> void:
	g = main; var s := Pantalla.new(); s.preparar(g, 900, 640, _dialogo); g.add_child(dlg); dlg.preparar(s, .66); g.paneles.append(dlg); linterna = g.mundo.pieza(g.mundo.mallas["arma.linterna"], g.mundo.mats.movil, g); linterna.visible = false; mn = Manos.new(g, self); deco = Deco.new(g, self); feria = Feria.new(g, self); g.deco = deco
func lejos() -> bool: return sitio != null
func peligro() -> bool: return sitio != null and not sitio.paz
func hay_pelea() -> bool: return peligro() if sitio else (g.sim.raid != null or pa.vi.bes != null or g.sim.foes.any(func(f): return f.kind != "bug" and f.st != "down"))
func arma_de(p) -> String: # qué arma tiene esta mano, o ""
	if feria.juego == "tiro": return "rayos" if habil(p) else ""
	if g.opt.fund: return p.arma if hay_pelea() else ("rayos" if p.tgt.get("k") == "foe" else "") # los bichos sueltos se matan sin sacar nada
	return pa.X.arma if habil(p) or not p.es_mano or p.tgt.get("k") == "foe" else ""
func lento() -> void: # golpe perfecto: el tiempo se frena un instante
	var a := Time.get_ticks_msec()
	if not g.opt.lento or a < _lprox: return
	_lfin = a + 850; _lprox = a + 7000; Engine.time_scale = .25; g.snd.suena("lento")
func enemigos() -> Array: return sitio.foes if sitio else g.sim.foes
func habil(p) -> bool: return p.lado == ("left" if g.opt.zurdo else "right")

# ---------- a qué se apunta ----------
func apunta(p, H) -> void:
	var o: Vector3 = g._o; var cen := Callable(g, "centrado")
	if sitio:
		for f in sitio.foes:
			if f.st != "down" and Vector2(f.x - o.x, f.z - o.z).length() < 16 and sitio.ve(sitio.yo, Vector2(f.x, f.z)): var bug: bool = f.kind == "bug"; g._prueba(p, cen.call(f.x, f.z, .48 if bug else .84, .48 if bug else .84, 0, .32 if bug else 1.85), {"k": "foe", "f": f}, 16, true)
		for c in sitio.cofres:
			if c.ab < 1: g._prueba(p, cen.call(c.x, c.z, .95, .95, 0, c.h), {"k": "cofre", "c": c}, 2.3, true)
		g._prueba(p, cen.call(sitio.salida.x, sitio.salida.z, 1.1, 1.1, 0, 2.2), {"k": "salida"}, 3.2)
		feria.apunta(p, H)
		if sitio.k == "ruta": return
		if sitio.k == "refugio":
			deco.apunta(p, H)
			for i in Viaje.REPISAS: var q: Vector3 = Viaje.repisa(i); g._prueba(p, cen.call(q.x, q.z, .42, .34, q.y - .02, .4), {"k": "repisa", "i": i}, 3.0, true)
			g._prueba(p, cen.call(7.9, -2.3, 2.0, 1.5, 0, .8), {"k": "cama"}, 3.0); g._prueba(p, cen.call(1.6, 2.6, 1.2, .5, .7, .6), {"k": "radio"}, 3.0, true)
		return
	if H and H.has("obj"): return
	deco.apunta(p, H)
	if pa.vi.bes and pa.vi.bes.st != "cae": var b: Dictionary = pa.vi.bes; g._prueba(p, AABB(Vector3(b.x - 3.4, 0, Mundo.ZB - 1.7), Vector3(6.8, 5.6, 3.4)), {"k": "bestia"}, 30)
	if g.sim.S.dep and not H: g._prueba(p, AABB(TAPIA + Vector3(-.1, 0, -.6), Vector3(.35, 2.1, 1.2)), {"k": "tapia"}, 2.6, true)
	for e in g.sim.S.staff:
		if e.get("her", 0) > 0 and not H and not e.get("suc", false): g._prueba(p, cen.call(e.x, e.z, .7, .7, 0, 1.8), {"k": "emp", "e": e}, 3)
	for v in pa.amigos:
		if v.st != "espera": continue
		if v.get("ofrece", false) and v.np == "trueque" and not H: var q := mano_de(v); g._prueba(p, AABB(q - Vector3.ONE * .14, Vector3.ONE * .28), {"k": "obj", "v": v}, 2.6, true)
		g._prueba(p, cen.call(v.x, v.z, .7, .7, 0, 1.85), {"k": "npc", "v": v}, 5)
	for q in pa.fuegos: g._prueba(p, cen.call(q.x, q.z, .8, .8, 0, 1.0), {"k": "fuego", "q": q}, 6, true)
	for q in pa.X.gote: g._prueba(p, cen.call(q.x, q.z, .36, .36, 0, .28), {"k": "gota", "q": q}, 4, true)
	if pa.apagon > 0 or pa.vi.bes != null: g._prueba(p, AABB(Mundo.TAB + Vector3(-.3, -.75, -.3), Vector3(.6, 1.1, .4)), {"k": "tablero"}, 3.2, true)
	if pa.pico > 0 or pa.golpes: g._prueba(p, AABB(Vector3(2.95, 0, -.12), Vector3(2.1, 2.4, .3)), {"k": "persiana"}, 4.5, true)
	if pa.mascota and not H: var m: Dictionary = pa.mascota; g._prueba(p, cen.call(m.x, m.z, .45, .45, 0 if m.tipo == "perro" else .75, .55), {"k": "mascota"}, 2.5, true)
	for f in g.sim.S.furn:
		if not f.k in ["huerta", "cocina", "taller"] or Vector2(f.x - o.x, f.z - o.z).length() > 4: continue
		if f.k == "huerta":
			if not H:
				for i in 4: var q := Sim.rot(f, -.48 + (i % 2) * .96, -.21 + (i / 2) * .42); var w: bool = f.r % 2 == 1; g._prueba(p, cen.call(q.x, q.y, .4 if w else .9, .9 if w else .4, .4, .45), {"k": "cantero", "f": f, "i": i}, 3, true)
		elif f.k == "cocina": g._prueba(p, g.caja_mueble(f, 1.25), {"k": "olla", "f": f}, 3, true)
		elif not H: g._prueba(p, g.caja_mueble(f, 1.1), {"k": "banco"}, 3)
func mano_de(v: Dictionary) -> Vector3: # dónde tiene la mano derecha un personaje
	var c = v.get("_g"); return c.M[12] * Vector3(0, -.3, .06) if c and c.M.has(12) else Vector3(v.x, 1.1, v.z)
func describe(p, T: Dictionary) -> String:
	match T.k:
		"npc": return "%s\nHablar" % T.v.name
		"obj": return "%s\nAgarralo y miralo de cerca" % E.OBJ[T.v.o][0]
		"fuego": return "Mantené para apagar"
		"gota": return "Poner un balde" if not T.q.b else ("Vaciar el balde" if T.q.n > 8 else "Se está llenando")
		"tablero" when pa.vi.bes != null: return "Prender todo" if pa.apagon > 0 else "Apagar todo"
		"tapia":
			if pa.X.tapia > 0: return "Suena hueco del otro lado…\nNivel 10" if g.sim.S.lvl < 10 else "Mantené para arrancar la tabla\n%d %%" % roundi(_pie * 100)
			var no := puede("sotano"); return no if no else "Bajar"
		"emp": return "%s está herido\n%s" % [T.e.name, "Vendar" if pa.X.vendas > 0 else "No te quedan vendas"]
		"bestia": return ""
		"puesto", "pato": return feria.describe(T)
		"pared", "pizarra": return deco.describe(p, T)
		"tablero": return "Generador: tirá de la soga\n%d %%" % roundi(minf(1, pa._g / 2.6) * 100) if pa.X.nafta > 0 else "Sin nafta: fabricá un bidón en el taller"
		"persiana": return "¡Aguantá la persiana!\n%d %%" % roundi(minf(1, pa.golpes.ag / 7) * 100) if pa.golpes else ("Subir la persiana" if pa.cerrado else "Bajar la persiana")
		"mascota": return "%s\nMantené para acariciar" % pa.X.masc.nombre
		"cantero":
			var c: Dictionary = pa.cantero(T.f, T.i)
			if c.s == "": return "Sembrar"
			return "%s · %d %%\n%s" % [E.SEMI[c.s], roundi(c.g * 100), "Cosechar" if c.g >= 1 else ("Mantené para regar" if c.w < .5 else "Bien regada")]
		"olla":
			var o: Dictionary = pa.olla(T.f); var r: Array = E.REC[o.r]
			if o.t > 0: return "%s: listo en %d s\nMantené para revolver" % [r[0], ceili(o.t)]
			var H = p.hold; var id: String = H.box.p if H and H.has("box") else (H.p if H and H.has("p") else "")
			if id: return "Echar %s" % Datos.BY[id].name.to_lower() if pa.falta(T.f).has(id) else "Esa receta no lo lleva"
			return "%s · %s\nFalta %s" % [r[0], Datos.pesoK(r[2]), pa.lista(pa.falta(T.f))]
		"banco": return "Fabricar"
		"cofre": return "Revisar" if T.c.ab <= 0 else "Revisando %d %%" % roundi(T.c.ab * 100)
		"salida": return "Volver al súper"
		"repisa": var o: String = pa.X.refu[T.i] if T.i < pa.X.refu.size() else ""; return E.OBJ[o][0] if o else ("Exponer un hallazgo" if libres_().size() else "Estante libre")
		"cama": return "Descansar"
		"radio": return "Salir al aire con Nené"
	return ""
func libres_() -> Array: # hallazgos que todavía no están en el estante
	var a: Array = pa.X.mios.duplicate()
	for o in pa.X.refu: a.erase(o)
	return a

# ---------- apretar una vez ----------
func actuar(p, T: Dictionary) -> void:
	var X: Dictionary = pa.X; var H = p.hold
	match T.k:
		"npc":
			if g.red.hay() and T.v.get("ocup", -1) != -1 and T.v.ocup != g.red.yo and T.v.get("ocuT", 0.0) > pa.s.S.t: g.toast("Está hablando con otro")
			else: T.v.ocup = g.red.yo; T.v.ocuT = pa.s.S.t + 12; pa.hablar(T.v)
		"obj": T.v.ofrece = false; T.v.saluda = false; p.hold = {"obj": T.v.o, "v": T.v}; g.snd.suena("take"); g.toast("Acercalo a tus ojos para ver las pistas")
		"gota": pa.balde(T.q)
		"tablero":
			if pa.vi.bes != null: pa.vi.apaga_todo()
		"tapia":
			if X.tapia < 1: viajar("sotano")
		"emp": g.snd.suena("error") if not pa.vi.cura(T.e) else null
		"puesto", "pato": feria.actuar(p, T)
		"pared": deco.actuar(p, T)
		"persiana":
			if pa.golpes == null: pa.persiana()
		"cantero":
			var c: Dictionary = pa.cantero(T.f, T.i)
			if c.s == "":
				var e: String = pa.siembra(T.f, T.i)
				if e: g.toast(e); g.snd.suena("error")
			elif c.g >= 1: p.hold = pa.cosecha(T.f, T.i); g.snd.suena("put"); p.vibra(.5, 40); g.toast("Cosechaste %d de %s" % [p.hold.n, E.SEMI[p.hold.p].to_lower()])
		"olla":
			if H:
				var B: Dictionary = H.box if H.has("box") else H; var n := 0
				while B.n > 0 and pa.echa(T.f, B.p): B.n -= 1; n += 1
				if n:
					g.snd.suena("gota")
					p.vibra(.4, 30)
					g.sucio = 2
					if (g.sim.empty(B) if H.has("box") else B.n < 1): p.hold = null
				else: g.snd.suena("error")
			elif pa.olla(T.f).t <= 0: pa.receta(T.f); g.snd.suena("click")
		"banco":
			g.tableta.ir("taller")
			if not g.tabP.on: g.alternar_tableta()
		"salida": volver(true)
		"repisa":
			while X.refu.size() <= T.i: X.refu.append("")
			var l := libres_(); var a: String = X.refu[T.i]; X.refu[T.i] = l[0] if a == "" and l.size() else ""; g.snd.suena("put")
		"cama": X.vida = 100.0; g.robot.enchufa(); fundido(func(): g.toast("Dormiste un rato. Estás como nuevo")); g.sim.happy(.2)
		"radio": g.snd.suena("chime"); pa.vi.radio()
func soltar_obj(p) -> void:
	var H = p.hold
	p.hold = null
	H.v.ofrece = H.v.st == "espera"
	g.snd.suena("take")
	if H.v.st == "espera": pa.hablar(H.v)

# ---------- mantener apretado ----------
func sostiene(p, T: Dictionary, dt: float) -> void:
	match T.k:
		"fuego":
			pa.apaga(T.q, dt * .8)
			if randf() < dt * 20: g.mundo.chispas.append([T.p, Vector3(randf() - .5, 1.4, randf() - .5), .5, Color(.6, .6, .6)])
		"pared", "pizarra": deco.sostiene(p, T, dt)
		"tapia":
			if pa.X.tapia > 0 and g.sim.S.lvl >= 10:
				_pie += dt / 2.4
				if int(g.t / .3) != p.limpio: p.limpio = int(g.t / .3); p.vibra(.5, 40); g.snd.suena("madera")
				if _pie >= 1:
					_pie = 0.0; pa.X.tapia -= 1; g.snd.suena("build"); g.mundo.chispazo(TAPIA + Vector3(.2, 1.2, 0), 20, Color(.6, .45, .25), 3); g.toast("¡Hay una puerta!\nBajá con el súper cerrado" if pa.X.tapia < 1 else "Quedan %d tablas" % pa.X.tapia)
		"tablero":
			if pa.vi.bes != null: return
			var v: float = clampf(p.pos.distance_to(p.antes) / maxf(dt, .001), 0, 2.5)
			g.mundo.manija = p.pos
			tir += dt
			pa.arranca(dt * (.55 + v * .8))
			if tir > .32: tir = 0; g.snd.suena("motor"); p.vibra(.7, 60)
		"persiana":
			if pa.golpes:
				pa.traba(dt)
				if int(g.t / .25) != p.limpio: p.limpio = int(g.t / .25); p.vibra(.35, 40)
		"mascota": pa.mima(dt)
		"cantero":
			var c: Dictionary = pa.cantero(T.f, T.i)
			if c.s and c.g < 1:
				c.w = minf(1, c.w + dt * .9)
				if randf() < dt * 25: g.mundo.agua(T.p + Vector3(randf() * .2 - .1, .25, randf() * .2 - .1))
		"olla":
			var o: Dictionary = pa.olla(T.f)
			if o.t > 0 and not p.hold: o.t = maxf(.01, o.t - dt * 1.6)
		"cofre":
			if sitio.abre(T.c, dt * (2.0 if g.robot.tiene("servos") else 1.0)): p.vibra(.8, 60)

# ---------- armas ----------
func armado(p) -> bool:
	if feria.juego == "tiro": return habil(p) and p.tgt.get("k") != "pato"
	if g.opt.fund: return hay_pelea() and p.arma != "" and p.hold == null
	if sitio: return peligro() and habil(p) and p.hold == null
	return hay_pelea() and (not p.es_mano or habil(p) or p.tgt.get("k") == "foe")
func cambia_arma() -> void:
	var A: Array = pa.X.armas; pa.X.arma = A[(A.find(pa.X.arma) + 1) % A.size()]; g.snd.suena("click"); g.toast(E.ARMAS[pa.X.arma])
	if g.opt.fund and hay_pelea():
		var p = g.P[0 if g.opt.zurdo else 1]; g.P[1 - p.i].arma = "" if g.P[1 - p.i].arma == pa.X.arma else g.P[1 - p.i].arma; p.arma = pa.X.arma
func disparar(p, T: Dictionary) -> void:
	if g.cool > 0 or cambiando: return
	var a := arma_de(p)
	if feria.juego == "tiro": g.cool = .3; g.mundo.rayo(p.gun_tip if p.gun_tip != null else p.pos, p.o + p.d * 4, Color(.4, 1, .4)); g.snd.suena("laser"); return
	if a == "" and not (T.k == "foe" and T.f.kind == "bug" and T.t == 0): g.cool = .5; mn.una_vez("saca", "Sacá un arma: acercá la mano a tu cintura\no a tu hombro, y apretá"); return
	var o: Vector3 = p.gun_tip if p.gun_tip != null else p.pos; var f = T.f if T.k == "foe" else null; var n: int = g.sim.upg("arma"); var filo: float = 1 + .25 * pa.nivel("filo")
	if f and f.kind == "bug" and T.t == 0: g.cool = .2; _pega(f, 9, "torso", p.d, false); p.vibra(.8, 50); return
	if a != "machete": g.ruido = .25
	if sitio and a != "machete": sitio.ruido = .5
	if not sitio and a != "machete": pa.vi.oye(2.0)
	if a == "machete":
		g.cool = .45; p.kick = -2.2; g.snd.suena("tajo")
		for e in enemigos().duplicate():
			if e.st != "down" and Vector2(e.x - p.pos.x, e.z - p.pos.z).length() < 1.7 and (Vector3(e.x, p.pos.y, e.z) - p.pos).normalized().dot(Vector3(p.d.x, 0, p.d.z).normalized()) > .55: var q: Array = Gente.parte(e, p.o, p.d); _pega(e, 3.2 * filo, q[0], p.d, true); p.vibra(1, 70); return
		return
	if a == "recortada":
		if tiros <= 0: g.cool = .4; g.snd.suena("click"); mn.una_vez("vacia", "Vacía. Cartuchos: en tu panza"); return
		tiros -= 1
		g.cool = .3 if tiros > 0 else 1.25
		if tiros <= 0 and not g.opt.fund: tiros = 2; g.snd.suena.call_deferred("recarga")
		if T.k == "bestia": pa.vi.hiere(7.0 * filo)
		g.snd.suena("tiro"); p.vibra(1, 130); p.kick = 2.4; g.mundo.chispazo(o + p.d * .1, 22, Color(1, .65, .25), 5); var dio := false
		for e in enemigos().duplicate():
			if e.st == "down": continue
			var v: Vector3 = Vector3(e.x, .15 if e.kind == "bug" else clampf(p.o.y + p.d.y * Vector2(e.x - p.o.x, e.z - p.o.z).length(), .2, 1.6), e.z) - p.o; var an := v.angle_to(p.d); var L := v.length()
			if an > .19 or L > 10 or (sitio and not sitio.ve(sitio.yo, Vector2(e.x, e.z))): continue
			var q: Array = Gente.parte(e, p.o, p.d); _pega(e, 6.0 * filo * clampf(1.35 - L / 9, .25, 1) * (1 - an * 2.5), q[0], p.d, true); dio = true; _empuja(e, p.d, .35)
		if not dio: g.mundo.chispazo(_pared(o, p.d, 9), 14, Color(.9, .8, .6), 3)
		return
	g.cool = .3 - n * .025; var fin := _pared(o, p.d, 16)
	if T.k == "bestia": pa.vi.hiere(1 + n * .5); fin = T.p
	if not f: # ayuda de puntería: unos 6 grados
		var b := .1
		for e in enemigos():
			if e.st == "down" or (sitio and not sitio.ve(sitio.yo, Vector2(e.x, e.z))): continue
			var v: Vector3 = Vector3(e.x, .15 if e.kind == "bug" else 1.1, e.z) - p.o; var an := v.angle_to(p.d)
			if an < b and v.length() < 22: b = an; f = e
	var pt := ["torso", fin]
	if f: pt = Gente.parte(f, p.o, p.d); fin = pt[1]
	g.mundo.rayo(o, fin, Color(.35, 1, .3)); g.snd.suena("laser"); p.vibra(.7, 35); p.kick = 1
	if f: _pega(f, 1 + n * .5, pt[0], p.d, false)
func _pega(f: Dictionary, d: float, parte: String, dir: Vector3, filo: bool) -> void:
	var esp: bool = sitio != null and f.kind != "bug" and sitio.espalda(f)
	if esp: d *= 4
	if pa.X.prem.has("dorada") and not filo: d *= 1.3
	g.sim.hit(f, d, parte, dir, filo)
	if f.st == "down" and f.kind != "bug" and (esp or parte == "cabeza"):
		lento()
		g.sim.stat("perfectos")
		if esp: g.toast("Por la espalda: ni se enteró")
func _empuja(f: Dictionary, d: Vector3, m: float) -> void:
	var x: float = f.x + d.x * m; var z: float = f.z + d.z * m
	if f.kind != "boss" and (sitio.libre(x, z) if sitio else g.sim.link(Sim.cel(f.x, f.z), Sim.cel(x, z)) or Sim.cel(f.x, f.z) == Sim.cel(x, z)): f.x = x; f.z = z
func _pared(o: Vector3, d: Vector3, L: float) -> Vector3: # hasta dónde llega un tiro
	if not sitio: return o + d * L
	for i in range(1, ceili(L / .2)):
		var q := o + d * i * .2
		if q.y < 0 or q.y > 2.9 or (not sitio.libre(q.x, q.z) and i > 2): return q
	return o + d * L
func _filo(p, dt: float) -> void: # el machete corta con el movimiento de la mano
	if arma_de(p) != "machete" or not p.gun.visible: tajo.erase(p.i); return
	var pu: Vector3 = g.rig.to_local(p.pos + p.d * .5); var a = tajo.get(p.i); tajo[p.i] = pu
	if a == null or pu.distance_to(a) / maxf(dt, .001) < 1.7: return
	for e in enemigos().duplicate():
		if e.st == "down" or e.get("_cm", 0.0) > g.t or Vector2(e.x - p.pos.x, e.z - p.pos.z).length() > 1.6: continue
		var q: Array = Gente.parte(e, p.pos, p.d, .62)
		if q[2] < 1.35 or (e.kind == "bug" and p.pos.y + p.d.y * .6 < .4): e._cm = g.t + .3; g.snd.suena("tajo"); p.vibra(1, 80); _pega(e, 3.4 * (1 + .25 * pa.nivel("filo")), q[0], (g.rig.to_global(pu) - g.rig.to_global(a)).normalized(), true)

# ---------- por cuadro ----------
func cuadro(dt: float) -> void:
	pa.yo = Vector2(g.cabeza.x, g.cabeza.z); pa.vi.aca = sitio == null; pa.presente = sitio == null or peligro()
	if _lfin and (Time.get_ticks_msec() > _lfin or cambiando): _lfin = 0; Engine.time_scale = 1.0
	if sitio:
		sitio.yo = pa.yo; sitio.agach = g.cabeza.y - g.rig.position.y + g.altura() < 1.2 if sitio.k != "ruta" else false
		if sitio.paz and sitio.k != "refugio": sitio.tick(dt)
	mn.cuadro(dt); deco.cuadro(dt); feria.cuadro(dt); _aire -= dt
	if _aire < 0: # Nené habla por la radio cada tanto
		_aire = 75.0 + randf() * 70; var fe: String = pa.vi.fecha(); var l: Array = g.boca.LINEAS.radio
		if (sitio == null or sitio.k == "refugio") and not hay_pelea() and pa.charla == null and not g.boca.hablando() and g.opt.music > 0: g.boca.grita("radio", l[{"carnaval": 12, "invierno": 13, "navidad": 14}[fe]] if fe and randf() < .5 else (l[9] if pa.vi.bes else l[randi() % 12]), 3.5)
	if sitio and sitio.k == "ruta":
		for p in g.P:
			if not p.on: sitio.suelta(p.i)
			sitio.dobla(p.i, p.pos)
			if absf(p.palanca().x) > .25 and p.lado == "left": sitio.giro = lerpf(sitio.giro, p.palanca().x * 1.5, 1 - exp(-dt * 5))
	if pa.vi.bes and not sitio and g.vigA > .3: pa.vi.oye(dt * .5) # caminar también hace ruido
	rojo = maxf(0, rojo - dt * 1.8); negro = move_toward(negro, 1.0 if cambiando else 0.0, dt * 3.2); var m: ShaderMaterial = g.vineta.material_override; m.set_shader_parameter("todo", negro); m.set_shader_parameter("rojo", maxf(maxf(rojo, .45 * (1 - pa.X.vida / 35.0) if pa.X.vida < 35 else 0.0), (1 - g.robot.resto / 60.0) * (.45 + .15 * sin(g.t * 6)))); g.vineta.visible = g.vineta.visible or negro > 0 or rojo > 0 or pa.X.vida < 35 or g.robot.resto < 60; g.mundo.manija = Vector3.INF
	if peligro():
		if g.sim.remoto: sitio.t += dt; sitio.ruido = maxf(0, sitio.ruido - dt); sitio.caido = sitio.caido or pa.X.vida <= 0
		elif not cambiando: sitio.tick(dt)
		caza = sitio.foes.any(func(f): return f.st == "caza")
		if sitio.caido and not cambiando and not g.sim.remoto and g.red.todos_caidos(): volver(false)
		elif sitio.caido and g.red.hay() and int(g.t) % 6 == 0 and int(g.t) != _cai: _cai = int(g.t); g.toast("Te apagaste.\nUn compañero puede ponerte una pila")
	else: caza = false
	_luz(dt); _panel()
	for p in g.P:
		if p.on: _filo(p, dt)
		var H = p.hold
		if H and H.has("obj"):
			if H.v.st != "espera": p.hold = null; continue
			if p.pos.distance_to(g.cabeza) < .45 and p.vivo: pa.mira(H.v, dt)
		if pa.mascota and not sitio and p.on and p.pos.distance_to(Vector3(pa.mascota.x, .45 if pa.mascota.tipo == "perro" else .95, pa.mascota.z)) < .32:
			pa.mima(dt)
			if int(g.t / .3) != p.limpio: p.limpio = int(g.t / .3); p.vibra(.15, 20)
		p.antes = p.pos
	for v in pa.amigos:
		if v.get("ofrece", false) and v.np == "trueque" and not sitio: var q := mano_de(v); g.mundo.cosa("obj." + v.o, Mundo.pos(q.x, q.y, q.z, v.ang + sin(g.t) * .3, 1.3, 1.3, 1.3))
func _luz(dt: float) -> void: # linterna en la mano libre, o en la cabeza si no está a la vista
	var on: bool = (peligro() and sitio.k != "ruta") or (sitio == null and g.mundo.apag > .3 and g.cabeza.z < .3); var iz = null
	for p in g.P:
		if (not habil(p) if not g.opt.fund else p.arma == "" and p.hold == null and (iz == null or not habil(p))) and p.on and p.vivo: iz = p
	linterna.visible = on and iz != null and iz.hold == null
	if not on: g.mundo.luz_mano(Vector3.ZERO, Vector3.FORWARD, 0); return
	var o: Vector3 = iz.pos if iz else g.cabeza; var d: Vector3 = iz.d if iz else -g.cam.global_basis.z; foco = foco.lerp(d, 1 - exp(-dt * 16)).normalized(); g.mundo.luz_mano(o, foco, (2.3 + .7 * pa.nivel("linterna")) * (1.5 if pa.X.mut.has("ojos") else 1.0))
	if linterna.visible: linterna.transform = Transform3D(Basis.looking_at(foco, Vector3.UP if absf(foco.y) < .98 else Vector3.RIGHT).scaled(Vector3.ONE * 1.2), o)
func en_mano(p) -> void: # lo que se sostiene para revisar
	var H = p.hold; var b: Basis = p.giro(); g.mundo.cosa("obj." + H.obj, Transform3D(b.scaled(Vector3.ONE * 1.25), p.pos + b.y * .05))

# ---------- diálogos ----------
func _panel() -> void:
	var c = pa.charla if sitio == null or (pa.charla and pa.charla.v.np == "aviso") else null; var on: bool = c != null
	if on:
		var v: Dictionary = c.v
		var yo_: bool = v.np in ["fin", "aviso"]
		if not yo_ and Vector2(v.x - g.cabeza.x, v.z - g.cabeza.z).length() > 4.2: pa.despues(); return
		if not is_same(ult, v) or not dlg.on:
			var h: Vector3 = g.cabeza; var d: Vector3 = Vector3(v.x - h.x, 0, v.z - h.z).normalized() if not yo_ else g.mira; var r := d.cross(Vector3.UP); dlg.position = h + d * .82 + r * (.44 if not yo_ else 0.0) + Vector3(0, -.1, 0); var a := h - dlg.position; dlg.rotation = Vector3(-.06, atan2(a.x, a.z), 0); ult = v
	if dlg.on != on: dlg.on = on; dlg.s.sucia = true
func _dialogo(s) -> void:
	var c = pa.charla
	if c == null: s.fondo(s.C.bg); return
	s.fondo(s.C.bg); s.draw_rect(Rect2(0, 0, 900, 92), s.col(s.C.side)); s.title(c.quien, 32, 40, 42, s.C.gold, "left", 640); s.text(c.of, 32, 74, 20, s.C.soft, "left", 640); s.btn("x", "X", 830, 20, 54, 54, func(): pa.despues(), {"bg": s.C.red, "px": 26})
	var n: int = c.ops.size(); var h: float = 62.0 if n > 4 else 70.0; s.parrafo(c.t, 36, 128, 828, 27, s.C.ink)
	for i in n: var o: Array = c.ops[i]; s.btn("o%d" % i, o[0], 32, 640 - (n - i) * (h + 8) - 8, 836, h, func(): o[1].call(); dlg.s.sucia = true, {"on": o[2], "bg": s.C.green if i == 0 else s.C.side2, "px": 24})

# ---------- viajes ----------
func fundido(fn: Callable) -> void:
	if cambiando: return
	cambiando = true; await g.get_tree().create_timer(.4).timeout; fn.call(); await g.get_tree().process_frame; cambiando = false
func puede(k: String) -> String: # por qué no se puede ir, o ""
	var S: Dictionary = g.sim.S
	if g.sim.raid != null or pa.golpes != null: return "Primero resolvé lo que pasa en el súper"
	if k == "refugio": return ""
	if pa.vi.agu != null or pa.vi.bes != null: return "Ahora no"
	if k == "sotano" and pa.X.tapia > 0: return "Está tapiada"
	if E.LUGAR.has(k):
		var L: Dictionary = E.LUGAR[k]
		if S.lvl < L.lvl: return "Nivel %d" % L.lvl
		if L.has("cam") and pa.nivel("camion") < 1: return "Hace falta un camión"
		if L.has("flag") and not pa.flag(L.flag): return "Todavía no podés entrar"
	if not S.phase in ["pre", "closed"]: return "Con el súper cerrado"
	if k == "sucursal" and pa.X.suc == null: return "Todavía no la abriste"
	if k in ["feria", "sucursal", "pesadilla"]: return ""
	if pa.X.salio == S.day: return "Ya saliste hoy"
	return ""
func viajar(k: String) -> void:
	if puede(k) or cambiando or sitio: return
	var solo: bool = k in ["refugio", "feria", "sucursal"] # ahí cada uno va por su cuenta
	if g.red.activa() and k == "pesadilla": return
	if g.red.invitado() and not solo: g.cerrar_tableta(); g.red.pide("viajar", k); return
	g.cerrar_tableta(); g._vaciar_manos(); pa.despues(); g.fin_fantasma() if g.fantasma else null; g.guardar(); fundido(_llega.bind("ruta", k) if E.LUGAR.has(k) and E.LUGAR[k].has("cam") and g.opt.ruta and not g.red.hay() else _llega.bind(k))
func _llega(k: String, dest := "") -> void:
	g.avisos.clear() # los carteles de antes ya no vienen al caso
	if sitio: g.mundo.salir(); g.rig.position.y = vuelta[0].y # se bajó del camión
	else: vuelta = [g.rig.position, g.rig.rotation.y]
	var v = Viaje.new(g.sim, k) if k != "ruta" else Ruta.new(g.sim, dest); var L: Dictionary = E.lugar(k)
	if not v.paz and not g.opt.foes:
		v.foes = []
		if k == "ruta": v.emb = []
	if k == "ruta":
		pa.X.salio = g.sim.S.day; sitio = v; g.mundo.entrar(v); g.girar(atan2(0, 1) - atan2(-g.mira.x, -g.mira.z)); g.rig.position += Vector3(-.42 - g.cabeza.x, 1.92 - g.cabeza.y, .12 - g.cabeza.z); g.cabeza = g.cam.global_position; g.ultCab = Vector3.INF; g.snd.suena("motor"); g.toast("Agarrá el volante con las dos manos\nEsquivá lo que haya en la ruta"); g.guardar(); return
	if k == "pesadilla": g.sim.S.day += 0
	elif not v.paz: pa.X.salio = g.sim.S.day; pa.X.vida = maxf(pa.X.vida, 60)
	sitio = v; g.mundo.entrar(v); var p := Vector2(v.salida.x, v.salida.z); var c := Viaje.pto(v._centro(Vector2i(3, 0) if k == "feria" else (Vector2i(2, 0) if v.paz else Vector2i.ZERO))); _planta(c, (c - p).normalized()); g.snd.suena("step")
	if not v.paz and k != "pesadilla" and pa.X.acom != null:
		for e in pa.vi.libres():
			if e.id == pa.X.acom: v.suma(e)
	if k == "refugio": g.toast("Tu refugio, arriba del súper")
	elif k == "feria": g.toast("Feria del páramo\nApuntá a un puesto para jugar"); g.boca.grita("feria", "¡Pasen y prueben su puntería! ¡Tres tiros, tres premios!", 1)
	elif k == "sucursal": g.toast("Tu sucursal")
	elif k == "pesadilla": g.toast("¿Estás dormido?\nSeguí el sonido del teléfono")
	else: g.toast("%s\nMochila: %d lugares. Agachate y no te oyen" % [L.name, v.cap()]); g.guardar()
	if k == "cenit": g.boca.dice("patrona", "Bienvenido al Mercado Cenit. Hoy la oferta sos vos.")
	if not v.paz and g.red.hay():
		for q in ["sf", "sc", "sa", "sv"]: g.red._cambios(q, false)
		g.red._reparte(["sitio", v.empaca()])
func entra_remoto(v) -> void: # el anfitrión sale de expedición: vamos todos
	fundido(func():
		g.cerrar_tableta(); g.moch.guardar(); g._vaciar_manos(); pa.despues(); g.fin_fantasma() if g.fantasma else null; g.avisos.clear()
		if sitio: g.mundo.salir()
		else: vuelta = [g.rig.position, g.rig.rotation.y]
		pa.X.vida = maxf(pa.X.vida, 60); sitio = v; g.mundo.entrar(v)
		for q in ["sf", "sc", "sa", "sv"]: g.red._cambios(q, false)
		var p := Vector2(v.salida.x, v.salida.z); var c := Viaje.pto(v._centro(Vector2i.ZERO)); _planta(c, (c - p).normalized()); g.snd.suena("step"); g.toast("%s\nVan todos juntos" % E.lugar(v.k).name))
func vuelve_remoto(bien: bool, resumen: Variant, k: String) -> void:
	if sitio == null or sitio.k != k: return
	fundido(func(): sitio.paz = false; _baja_del_viaje(); g.tableta.viaje = resumen; pa.X.vida = maxf(pa.X.vida, 35); g.snd.suena("win" if bien else "close"); g.toast("De vuelta en el súper" if bien else "Se apagaron todos y los trajeron\nPerdieron parte del botín"))
func levanta() -> void: # lo revivió un compañero
	if sitio: sitio.caido = false
	rojo = 0.0; g.snd.suena("level")
func _planta(p: Vector2, d: Vector2) -> void: # pone al jugador en un lugar mirando hacia d
	g.girar(atan2(-d.x, -d.y) - atan2(-g.mira.x, -g.mira.z)); g.rig.position += Vector3(p.x - g.cabeza.x, 0, p.y - g.cabeza.z); g.cabeza = g.cam.global_position; g.ultCab = Vector3.INF
func volver(bien: bool) -> void:
	if g.red.invitado() and peligro(): g.red.pide("volver"); return
	fundido(_vuelve.bind(bien))
func _baja_del_viaje() -> void:
	sitio = null
	for p in g.P: p.hold = null; p.arma = ""; mn.agarre[p.i] = null
	pa.despues(); g.mundo.salir(); g.rig.position = vuelta[0]; g.rig.rotation.y = vuelta[1]; g.cabeza = g.cam.global_position; g.sucio = 2; g.precios = true; g.clave = ""; ult = null
	if g.robot.apagado: g.robot.prende()
func _vuelve(bien: bool) -> void:
	if sitio == null: return
	var v = sitio; g.moch.guardar(); g._vaciar_manos(); _baja_del_viaje()
	if v.k == "pesadilla": pa.X.sue += 1; pa.X.sueD = g.sim.S.day; pa.X.vida = 100.0; g.snd.suena("chime"); return
	if v.paz: return
	if v.k == "ruta": g.toast("El camión quedó en la banquina\nTe remolcaron hasta el súper"); g.snd.suena("close"); pa.X.vida = maxf(35, pa.X.vida); g.guardar(); return
	g.tableta.viaje = v.volver(bien)
	if g.red.hay(): g.red._reparte(["vuelve", bien, g.tableta.viaje, v.k])
	g.guardar()
	g.snd.suena("win" if bien else "close")
	g.toast("De vuelta en casa\nLa mercadería quedó en la vereda" if bien else "Te apagaste\nEn el páramo brutal se pierde todo" if pa.X.dif == 2 else "Te apagaste y te trajeron\nPerdiste parte del botín")
	g.tableta.ir("viajes"); g.tableta.page = 1
	if not g.tabP.on and pa.charla == null: g.alternar_tableta()

# ---------- novedades ----------
func novedad(k: String, d: Variant) -> void:
	var s = g.snd; var m = g.mundo
	match k:
		"hit":
			if d.kind == "bug": s.suena("hurt"); m.chispazo(Vector3(d.x, .15, d.z), 8, Color(.6, .9, .1)); return
			var q := Gente.punto(d, d.get("_ult", "torso")); s.suena("carne" if m.gore else "hurt")
			if m.gore: m.sangrar(q, d.get("_de", Vector3.ZERO) * 1.9 + Vector3(0, .3, 0), 12)
			else: m.chispazo(q, 8, Color(1, .7, .3))
		"corte":
			if m.gore: s.suena("tajo"); m.mancha(Vector3(d.x, 0, d.z), .5)
		"down":
			if d.kind == "bug": s.suena("squish"); m.chispazo(Vector3(d.x, .1, d.z), 16, Color(.6, .9, .1), 2); return
			var q := Vector3(d.x, 1, d.z)
			if m.gore: m.sangrar(q, d.get("_de", Vector3.ZERO) + Vector3(0, .6, 0), 26)
			else: m.chispazo(q, 26, Color(1, .55, .15), 4)
			s.suena("win" if d.kind == "boss" else "gruñe")
			if d.kind == "boss": g.fiesta(); g.toast("¡Cayó %s!" % E.JEFES[d.j][0])
		"escudo": s.suena("beep"); m.chispazo(Gente.punto(d, "anteL"), 10, Color(1, .9, .6), 3)
		"balazo":
			var o: Vector3 = d.a
			var mio: bool = d.get("q", 0) == g.red.yo
			if not mio and not g.red.otros.has(d.q): return
			var h: Vector3 = (g.cabeza if mio else g.red.otros[d.q].cab.origin) + Vector3(0, -.15, 0)
			var da := randf() < .5
			m.rayo(o, h if da else h + Vector3(randf() - .5, randf() * .5, randf() - .5) * 1.6, Color(1, .6, .2))
			s.suena("tiro")
			m.chispazo(o, 8, Color(1, .7, .3), 3)
			if da and mio: pa.golpea(d.d)
		"pega":
			if d.q == g.red.yo: pa.golpea(d.d)
		"molotov": m.bombas.append({"a": d.a, "b": d.b, "t": 0.0}); s.suena("fuego")
		"fuego":
			s.suena("fuego")
			if not visto.has("f"): visto.f = 1; g.toast("¡Fuego! Mantené apretado sobre las llamas para apagarlas")
		"cria": s.suena("squish")
		"ruge": s.suena("gruñe" if d.kind != "bug" else "squish")
		"dolor":
			rojo = 1.0
			s.suena("hurt")
			for p in g.P: p.vibra(1, 90)
		"cae":
			if not sitio: fundido(_desmayo)
		"venda": s.suena("goal")
		"goalito": s.suena("level"); g.fiesta()
		"etiqueta": g.mundo.etiquetar(g)
		"tema": s.tema(pa.X.tema)
		"voz": g.boca.dice(d.split("_")[0], pa.vi.DICE[d])
		"herido": s.suena("hurt"); g.toast("¡Hirieron a %s!\n%s" % [d.name, "Acercate y vendalo" if not sitio else "Terminá pronto y volvé"]); g.boca.grita("empleado", "¡Ay! ¡Me dieron!", 2)
		"rinde": s.suena("chime"); g.toast("Uno se rindió\nAcercate y decidí qué hacer con él"); g.boca.grita("preso", "¡Me rindo!", 2)
		"muta": rojo = 1.0; s.suena("muta"); g.toast("¡MUTASTE! %s\n%s" % [E.MUT[d][0], E.MUT[d][1]])
		"huye": s.suena("siren"); g.toast("¡La Patrona escapa herida!\nVa para el Mercado Cenit"); g.boca.dice("patrona", "¿Sabés cuánta gente come gracias a mí?")
		"persigue": g.toast("La Patrona se atrincheró en su súper\nTableta, Viajes: Mercado Cenit")
		"perdido": g.boca.grita("raider", "Se me escapó…", 4) if d.kind == "raider" else null
		"sombra": s.suena("fantasma"); m.chispazo(Vector3(d.x, 1.1, d.z), 26, Color(.3, .15, .5), 3)
		"despierta": s.suena("telefono"); pa.vi.pregunta("Una voz conocida", "Del otro lado", E.SUENOS[int(pa.X.sue) % E.SUENOS.size()], [["Despertar", func(): pa.despues(); volver(true), true]])
		"choque":
			s.suena("golpe"); s.suena("build")
			for p in g.P: p.vibra(1, 160)
			m.chispazo(Vector3(d.get("x", 0.0), .8, -2.4 if not d.has("x") else d.z), 30, Color(1, .6, .2), 5)
		"banquina":
			for p in g.P: p.vibra(.5, 60)
		"emboscada": s.suena("siren"); g.toast("¡EMBOSCADA!\nUna mano al volante, la otra al arma"); g.boca.grita("raider", "¡Todo lo que tengas, a la bolsa!", 2)
		"llegaste": s.suena("goal"); fundido(_llega.bind(d))
		"aguante":
			if d is Array: s.suena("win"); g.fiesta(); g.toast("Aguantaste %d oleadas%s" % [d[0], "\n¡Récord nuevo!" if d[1] else "\nTu récord es %d" % pa.X.agu]); g.guardar()
			else: s.suena("siren"); g.toast("MODO AGUANTE\nSi te roban tres veces, se termina")
		"ola": s.suena("goal"); g.toast("Oleada %d superada%s" % [d[0], "\nTe robaron %d de 3" % d[1] if d[1] else ""])
		"apagado": s.suena("apaga"); g.toast("Todo apagado. Quedate quieto")
		"bestia":
			match d:
				"llega": s.suena("bestia"); g.toast("Algo enorme camina por la avenida\nApagá todo en el tablero y no hagas ruido")
				"ataca": s.suena("bestia"); g.toast("¡Te vio! Disparale o esperá que se canse")
				"golpe":
					s.suena("build"); s.suena("bestia"); rojo = maxf(rojo, .3)
					for p in g.P: p.vibra(1, 220)
				"cae": s.suena("bestia"); g.fiesta(); lento(); g.toast("¡CAYÓ LA BESTIA!\nHay carne y chatarra para todo el barrio")
				"fue": s.suena("chime"); g.toast("Se fue. Ya podés respirar")
		"mina": s.suena("tiro"); m.chispazo(d + Vector3(0, .2, 0), 40, Color(1, .6, .2), 7); m.chispazo(d + Vector3(0, .4, 0), 20, Color(.4, .35, .3), 4)
		"barr": s.suena("golpe")
		"rota": s.suena("build"); g.toast("¡Rompieron una barricada!")
		"chispa": s.suena("chispa"); m.rayo(Vector3(2.6 if d.x < 4 else 5.4, 1.13, .75), Vector3(d.x, 1, d.z), Color(.5, .8, 1)); m.chispazo(Vector3(d.x, 1, d.z), 16, Color(.6, .85, 1), 3)
		"visita":
			if d.np == "buho": g.toast("Alguien silba en la oscuridad…")
		"espera":
			s.suena("chime")
			if d.np != "buho" and d.np != "fin": g.toast("%s quiere hablar con vos" % (d.name if d.np != "trueque" and d.np != "bando" else ("Un viajero que ofrece un trueque" if d.np == "trueque" else "Un enviado de " + d.name)))
		"pista": dlg.s.sucia = true; s.suena("click")
		"charla": dlg.s.sucia = true; s.suena("click"); _voz()
		"favor": s.suena("goal")
		"apagon": s.suena("apaga"); g.toast("¡APAGÓN!\nTirá de la soga del generador, al lado de la puerta")
		"luz": s.suena("open"); g.toast("Volvió la luz")
		"sin_nafta":
			if not visto.has(g.sim.S.day): visto[g.sim.S.day] = 1; g.toast("No te queda nafta. Se fabrica en el banco de taller")
		"golpes": s.suena("golpe"); g.toast("¡ESTÁN GOLPEANDO LA PERSIANA!\nPoné las manos y aguantá")
		"persiana":
			if d: s.suena("win"); g.toast("Se cansaron y se fueron")
			else: s.suena("build"); g.toast("¡Entraron!")
		"pico":
			if d: s.suena("siren"); g.toast("¡SE VIENE LO PEOR DE LA TORMENTA!\nBajá la persiana y refugiá a la gente")
			elif not d: s.suena("open")
		"cierra": s.suena("build")
		"gotera":
			s.suena("gota")
			if not visto.has("g"): visto.g = 1; g.toast("Una gotera: ponele un balde")
		"balde": s.suena("gota")
		"planta": s.suena("put")
		"hierve": s.suena("gota"); g.toast("A la olla. Revolvé para que salga antes")
		"plato": s.suena("chime"); g.toast("Seis porciones de %s\nLos clientes las compran al salir" % E.REC[d.pl[0]][0].to_lower())
		"come":
			if g._oye(d.x, d.z, 8): s.suena("cash"); g.dinero(Vector3(d.x, 1.5, d.z), "+ " + Datos.pesoK(E.REC[d.pl[0]][2]))
		"taller":
			s.suena("build")
			if d: g.toast(d + " listo")
		"barrio": s.suena("level"); g.fiesta(); g.toast("El barrio revive\n" + d)
		"botin":
			s.suena("take"); g.toast(sitio.nombre(d) if sitio else "")
			if (d.has("pila") and not g.robot.guarda(g.Robot.nueva(d.pila))) or (d.has("mod") and not g.robot.suma_mod(d.mod)): pa.X.chat += 4; g.toast("No te entra: quedó como chatarra")
			g.robot.guardar()
			if sitio and sitio.k == "sotano" and d.has("@") and pa.X.sot < 3: var q: Array = E.SOTANO[int(pa.X.sot)]; pa.vi.pregunta(q[0], "Refugio 9, subsuelo %d" % (pa.X.sot + 1), q[1])
		"llena": s.suena("error"); g.toast("Mochila llena")
		"ladra":
			if g._oye(d.x, d.z, 12): s.suena("ladra" if d.tipo == "perro" else "beep")
		"final": g.fiesta(); s.suena("win")
func _voz() -> void: # dice en voz alta lo que muestra el cartel
	var c = pa.charla
	if c == null: g.boca.calla(); return
	var q: String = c.v.np; var t: String = c.t
	if q == "fin": q = "locutor"
	if q == "aviso": q = {"Nené Ruda": "radio", "Radio Barrio": "locutor", "Una voz conocida": "sueno"}.get(c.quien, "nena" if "Papá" in t else "papel")
	if g.boca.dice(q, t): return
	for l in g.boca.LINEAS.get(q, []): # frase general para lo que cambia cada vez
		if t.begins_with(l.left(8)): g.boca.dice(q, l); return
	if q in ["trueque", "bando"] and c.ops.size() > 1: g.boca.dice(q, g.boca.LINEAS[q][0])
func _desmayo() -> void:
	if g.robot.apagado: g.robot.prende(); g.toast("Te enchufaron una pila de emergencia")
	var S: Dictionary = g.sim.S
	if pa.vi.agu: pa.vi.rinde_aguante(); pa.X.vida = 60.0; return
	var c := roundi(maxi(0, S.money) * (.15 if pa.X.dif == 2 else .04)); g.sim.pay(c, "asaltos"); pa.X.vida = 60.0; var q: Vector2 = g.sim.near(g.sim.dim().x / 2.0, -g.sim.dim().y + 1.2); _planta(q, Vector2(0, 1)); g.toast("Te apagaste\nTe sacaron " + Datos.pesoK(c))
