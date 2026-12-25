extends RefCounted
## Lo que se hace con las manos fuera de atender: hablar, revisar objetos, pelear, encender el generador, cuidar plantas, cocinar y viajar.
const Datos := preload("res://src/datos.gd"); const Sim := preload("res://src/sim.gd"); const Mundo := preload("res://src/mundo.gd"); const Gente := preload("res://src/gente.gd"); const Viaje := preload("res://src/viaje.gd"); const E := preload("res://src/extra.gd"); const Pantalla := preload("res://src/pantalla.gd"); const Panel_ := preload("res://src/panel.gd"); const Manos := preload("res://src/manos.gd"); const Deco := preload("res://src/deco.gd"); const Feria := preload("res://src/feria.gd"); const Armas := preload("res://src/armas.gd"); const Ambulante := preload("res://src/ambulante.gd"); const Ciudad := preload("res://src/ciudad.gd")
const TAPIA := Vector3(-4.93, 0, -1.3) # la puerta tapiada, en la pared del fondo del depósito
var g; var sitio = null; var dlg := Panel_.new(); var cambiando := false; var negro := 0.0; var rojo := 0.0; var ult = null; var vuelta: Array = []; var linterna: MeshInstance3D; var caza := false; var foco := Vector3.FORWARD; var tir := 0.0; var visto := {}; var mn: Manos; var deco: Deco; var feria: Feria; var arm: Armas; var amb: Ambulante; var abriendo := []; var _lfin := 0; var _lprox := 0; var _pie := 0.0; var _cai := 0.0; var _esp := 0.0; var _ab := 0.0; var _hab := {}; var _rui := 0.0
var pa: get = _pa
func _pa(): return g.sim.pa
func _init(main) -> void:
	g = main; var s := Pantalla.new(); s.preparar(g, 900, 640, _dialogo); g.add_child(dlg); dlg.preparar(s, .66); g.paneles.append(dlg); linterna = g.mundo.pieza(g.mundo.mallas["arma.linterna"], g.mundo.mats.movil, g); linterna.visible = false; mn = Manos.new(g, self); arm = Armas.new(g, self); amb = Ambulante.new(g, self); deco = Deco.new(g, self); feria = Feria.new(g, self); g.deco = deco
func en(k: String) -> bool: return sitio == null and g.ciu.adentro != null and g.ciu.adentro[0].k == k
func hay_pelea() -> bool: return caza or (sitio == null and (g.sim.raid != null or pa.vi.bes != null))
func pisa() -> String: return "nieve" if g.ciu.adentro == null and (g.cabeza.z > .2 or g.lejos) else ("piso" if g.ciu.adentro == null else {"torre": "madera_p", "casa": "madera_p", "cabana": "madera_p", "refugio": "madera_p"}.get(g.ciu.adentro[0].k, "piso"))
func lento() -> void: # golpe perfecto: el tiempo se frena un instante
	var a := Time.get_ticks_msec()
	if not g.opt.lento or a < _lprox: return
	_lfin = a + 850; _lprox = a + 7000; Engine.time_scale = .25; g.snd.suena("lento")
func enemigos() -> Array: return sitio.foes if sitio else g.sim.foes + g.ciu.foes
func habil(p) -> bool: return p.lado == ("left" if g.opt.zurdo else "right")

# ---------- qué se puede tocar ----------
func apunta(p, H) -> void:
	var o: Vector3 = g._o; var cen := Callable(g, "centrado")
	if sitio:
		for c in sitio.cofres:
			if c.ab < 1: g._prueba(p, cen.call(c.x, c.z, .5, .5, .6, .6), {"k": "cofre", "c": c})
		return
	for v in g.ciu.M: # cajones, armarios, baúles y paredes flojas
		var b = g.ciu.M[v]
		if absf(b.o.x + 33 - o.x) > 36 or absf(b.o.z + 25 - o.z) > 28: continue
		if not H:
			for c in b.cofres:
				if absf(c.p.x - o.x) + absf(c.p.z - o.z) < 2.6 and absf(c.p.y - o.y) < 2 and not pa.X.ciu.abi.has(c.id):
					var q: Vector3 = c.t.affine_inverse() * p.pos; var m: AABB = c.m; var w := q.clamp(m.position, m.end)
					if w.distance_to(q) < .09: g._fija(w.distance_to(q) + .1, {"k": "cofre", "c": c})
		for q in b.secretos:
			if q.ab < 1 and q.has("m"): g._prueba(p, AABB(q.p - q.t / 2, q.t), {"k": "secreto", "q": q})
	if en("refugio"):
		deco.apunta(p, H)
		for i in Viaje.REPISAS: var q: Vector3 = Viaje.repisa(i) + Ciudad.REF; g._prueba(p, cen.call(q.x, q.z, .42, .34, q.y - .02, .4), {"k": "repisa", "i": i})
		if not H: g._prueba(p, cen.call(7.9 + Ciudad.REF.x, -2.3 + Ciudad.REF.z, 2.0, 1.5, .2, .7), {"k": "cama"}); g._prueba(p, cen.call(1.6 + Ciudad.REF.x, 2.6 + Ciudad.REF.z, 1.2, .5, .7, .6), {"k": "radio"})
		return
	feria.apunta(p, H)
	if g.lejos or (H and H.has("obj")): return
	deco.apunta(p, H)
	if g.sim.S.dep and not H and pa.X.tapia > 0: g._prueba(p, AABB(TAPIA + Vector3(-.1, 0, -.6), Vector3(.35, 2.1, 1.2)), {"k": "tapia"})
	for e in g.sim.S.staff:
		if e.get("her", 0) > 0 and not H and not e.get("suc", false): g._prueba(p, cen.call(e.x, e.z, .7, .7, 0, 1.8), {"k": "emp", "e": e})
	for v in pa.amigos:
		if v.st != "espera" or H: continue
		if v.get("ofrece", false) and v.np == "trueque": var q := mano_de(v); g._prueba(p, AABB(q - Vector3.ONE * .14, Vector3.ONE * .28), {"k": "obj", "v": v})
		g._prueba(p, cen.call(v.x, v.z, .6, .6, .6, 1.2), {"k": "npc", "v": v})
	for q in pa.X.gote: g._prueba(p, cen.call(q.x, q.z, .4, .4, 0, .9), {"k": "gota", "q": q})
	if (pa.apagon > 0 or pa.vi.bes != null) and not H: g._prueba(p, AABB(Mundo.TAB + Vector3(-.3, -.75, -.4), Vector3(.6, 1.1, .5)), {"k": "tablero"})
	if (pa.pico > 0 or pa.golpes) and not H: g._prueba(p, AABB(Vector3(2.95, 0, -.3), Vector3(2.1, 2.4, .6)), {"k": "persiana"})
	if pa.mascota and not H: var m: Dictionary = pa.mascota; g._prueba(p, cen.call(m.x, m.z, .45, .45, 0 if m.tipo == "perro" else .75, .7), {"k": "mascota"})
	for f in g.sim.S.furn:
		if not f.k in ["huerta", "cocina", "taller"] or Vector2(f.x - o.x, f.z - o.z).length() > 2: continue
		if f.k == "huerta":
			if not H or H.has("semi"):
				for i in 4: var q := Sim.rot(f, -.48 + (i % 2) * .96, -.21 + (i / 2) * .42); var w: bool = f.r % 2 == 1; g._prueba(p, cen.call(q.x, q.y, .4 if w else .9, .9 if w else .4, .4, .45), {"k": "cantero", "f": f, "i": i})
		elif f.k == "cocina": g._prueba(p, g.caja_mueble(f, 1.25), {"k": "olla", "f": f})
		elif not H: g._prueba(p, g.caja_mueble(f, 1.1), {"k": "banco"})
func mano_de(v: Dictionary) -> Vector3: # dónde tiene la mano derecha un personaje
	var c = v.get("_g"); return c.M[12] * Vector3(0, -.3, .06) if c and c.M.has(12) else Vector3(v.x, 1.1, v.z)
func describe(p, T: Dictionary) -> String:
	var H = p.hold
	match T.k:
		"npc": return "%s\nHablar" % T.v.name
		"obj": return "%s\nAgarralo y miralo de cerca" % E.OBJ[T.v.o][0]
		"gota": return "Poner un balde" if not T.q.b else ("Vaciar el balde" if T.q.n > 8 else "Se está llenando")
		"tablero" when pa.vi.bes != null: return "Prender todo" if pa.apagon > 0 else "Apagar todo"
		"tapia":
			if pa.X.tapia > 0: return "Suena hueco del otro lado…\nNivel 10" if g.sim.S.lvl < 10 else "Mantené para arrancar la tabla\n%d %%" % roundi(_pie * 100)
			return ""
		"emp": return "%s está herido\n%s" % [T.e.name, "Vendar" if pa.X.vendas > 0 else "No te quedan vendas"]
		"secreto": return "Esta pared suena hueca…"
		"puesto": return feria.describe(T)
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
			var id: String = H.box.p if H and H.has("box") else (H.p if H and H.has("p") else "")
			if id: return "Echar %s" % Datos.BY[id].name.to_lower() if pa.falta(T.f).has(id) else "Esa receta no lo lleva"
			return "%s · %s\nFalta %s" % [r[0], Datos.pesoK(r[2]), pa.lista(pa.falta(T.f))]
		"banco": return "Fabricar"
		"cofre": return "Atender" if sitio else "Abrir"
		"repisa": var o: String = pa.X.refu[T.i] if T.i < pa.X.refu.size() else ""; return E.OBJ[o][0] if o else ("Dejar un hallazgo" if H and H.has("ant") else "Estante libre")
		"cama": return "Descansar"
		"radio": return "Salir al aire con Nené"
	return ""
# ---------- apretar una vez ----------
func actuar(p, T: Dictionary) -> void:
	var X: Dictionary = pa.X
	match T.k:
		"npc": habla(T.v)
		"obj": T.v.ofrece = false; T.v.saluda = false; p.hold = {"obj": T.v.o, "v": T.v}; g.snd.suena("take"); g.toast("Acercalo a tus ojos para ver las pistas")
		"gota": pa.balde(T.q)
		"tablero":
			if pa.vi.bes != null: pa.vi.apaga_todo()
		"emp": g.snd.suena("error") if not pa.vi.cura(T.e) else null
		"puesto": feria.actuar(p, T)
		"persiana":
			if pa.golpes == null: pa.persiana()
		"cantero":
			var c: Dictionary = pa.cantero(T.f, T.i)
			if c.s == "":
				var e: String = pa.siembra(T.f, T.i)
				if e: g.toast(e); g.snd.suena("error")
			elif c.g >= 1: p.hold = pa.cosecha(T.f, T.i); g.snd.suena("put"); p.vibra(.5, 40); g.toast("Cosechaste %d de %s" % [p.hold.n, E.SEMI[p.hold.p].to_lower()])
		"olla":
			if pa.olla(T.f).t <= 0: pa.receta(T.f); g.snd.suena("click")
		"banco":
			g.tableta.ir("taller")
			if not g.tabP.on: g.alternar_tableta()
		"repisa":
			while X.refu.size() <= T.i: X.refu.append("")
			var a: String = X.refu[T.i]
			if a: X.refu[T.i] = ""; Sim.sacar(X.mios, a); p.hold = {"ant": a}; g.snd.suena("take")
		"cama": X.vida = 100.0; g.robot.enchufa(); fundido(func(): g.toast("Dormiste un rato. Estás como nuevo")); g.sim.happy(.2)
		"radio": g.snd.suena("chime"); pa.vi.radio()
		"cofre":
			if sitio: return
			abre_cofre(T.c)
func habla(v: Dictionary) -> void:
	if g.red.hay() and v.get("ocup", -1) != -1 and v.ocup != g.red.yo and v.get("ocuT", 0.0) > pa.s.S.t: g.toast("Está hablando con otro")
	else: v.ocup = g.red.yo; v.ocuT = pa.s.S.t + 12; pa.hablar(v)
func abre_cofre(c: Dictionary) -> void: # la puerta cruje y lo de adentro cae a tus pies
	if pa.X.ciu.abi.has(c.id): return
	pa.X.ciu.abi[c.id] = 1; var o: Vector3 = c.p; g.snd.golpe("cajon" if c.n in ["cajon", "cartones", "ropero", "alacena"] else "armario", o); g.ciu_ruido(o, .3); g.sim.gain(3); g.sim.stat("cofres")
	for p in g.P: p.vibra(.5, 60) if p.on and p.pos.distance_to(o) < 1 else null
	for i in c.it.size(): var a: Vector3 = c.t.basis.z.normalized(); g.fis.crea(c.it[i].duplicate(true), Transform3D(Basis(Vector3.UP, i * 2.1), o + a * .12 + Vector3(0, .1 * i, 0)), a * .9 + Vector3(randf() - .5, .8, randf() - .5) * .5)
	if c.it.is_empty(): g.toast("Vacío")
func coloca(p, T: Dictionary) -> bool: # se soltó algo sobre un lugar que lo recibe
	var H = p.hold; var X: Dictionary = pa.X
	match T.k:
		"olla":
			var B: Dictionary = H.box if H.has("box") else H; var n := 0
			if not B.has("p"): return false
			while B.n > 0 and pa.echa(T.f, B.p): B.n -= 1; n += 1
			if not n: g.snd.suena("error"); return false
			g.snd.suena("gota"); p.vibra(.4, 30); g.sucio = 2
			if (g.sim.empty(B) if H.has("box") else B.n < 1): p.hold = null; return true
		"repisa":
			while X.refu.size() <= T.i: X.refu.append("")
			if H.has("ant") and X.refu[T.i] == "": X.refu[T.i] = H.ant; X.mios.append(H.ant); p.hold = null; g.snd.suena("put"); return true
		"pared":
			if H.has("cua"): deco.cuelga(p, T); return true
		"cantero":
			if H.has("semi") and pa.cantero(T.f, T.i).s == "":
				X.semi[H.semi] += H.n; var c: Dictionary = pa.cantero(T.f, T.i); c.s = H.semi; c.g = .02; c.w = 1.0; X.semi[H.semi] -= 1; p.hold = null; g.snd.suena("put"); return true
	return false
func herramienta(p, T: Dictionary, dt: float) -> void: # lampazo, matafuego y rodillo
	var H = p.hold; var X: Transform3D = p.fis.T
	if H.has("lam"):
		var pu := X * Vector3(0, -1.15, 0); var v: float = pu.distance_to(p.fis.get("pu", pu)) / maxf(dt, .001); p.fis.pu = pu
		if pu.y < .3 and v > .25:
			for d in g.sim.S.dirt:
				if Vector2(d.x - pu.x, d.z - pu.z).length() < .5:
					g.sim.cleanDirt(d, dt * minf(v, 2) * .9)
					if int(g.t / .25) != p.limpio: p.limpio = int(g.t / .25); g.snd.suena("clean"); p.vibra(.25, 20)
					break
	elif H.has("mat") and p.press and H.mat > 0:
		H.mat -= dt / 14.0; var o := X * Vector3(.1, -.1, 0); var d: Vector3 = p.d; g.mundo.nube(o + d * .2, d * 4.5); p.vibra(.3, 20)
		if int(g.t / .22) != p.limpio: p.limpio = int(g.t / .22); g.snd.golpe("gas", o, .8)
		for q in pa.fuegos.duplicate():
			var w := Vector3(q.x, .3, q.z) - o
			if w.length() < 3.2 and w.normalized().dot(d) > .72: pa.apaga(q, dt * 1.6)
		for f in enemigos(): if Vector3(f.x, f.get("y", 0.0) + 1.3, f.z).distance_to(o + d * 1.2) < 1.2: f.hurt = maxf(f.hurt, .4)
	elif T.k in ["pared", "pizarra"]: deco.sostiene(p, T, dt)
func soltar_obj(p) -> void:
	var H = p.hold
	p.hold = null
	H.v.ofrece = H.v.st == "espera"
	g.snd.suena("take")
	if H.v.st == "espera": pa.hablar(H.v)

# ---------- mantener apretado ----------
func sostiene(p, T: Dictionary, dt: float) -> void:
	match T.k:
		"secreto":
			if int(g.t / .3) != p.limpio: p.limpio = int(g.t / .3); g.snd.golpe("piedra", p.pos); p.vibra(.7, 60)
			if g.ciu.empuja_secreto(T.q, dt * mn.fuerza()): g.fiesta(); g.toast("¡Un cuarto escondido!"); g.sim.stat("secretos"); g.sim.gain(30)
		"pared", "pizarra": deco.sostiene(p, T, dt)
		"tapia":
			if pa.X.tapia > 0 and g.sim.S.lvl >= 10:
				_pie += dt / 2.4
				if int(g.t / .3) != p.limpio: p.limpio = int(g.t / .3); p.vibra(.5, 40); g.snd.suena("madera")
				if _pie >= 1:
					_pie = 0.0; pa.X.tapia -= 1; g.snd.suena("build"); g.fis.sucia = true; g.mundo.chispazo(TAPIA + Vector3(.2, 1.2, 0), 20, Color(.6, .45, .25), 3); g.toast("¡Una escalera que baja!\nLlevá algo para defenderte" if pa.X.tapia < 1 else "Quedan %d tablas" % pa.X.tapia)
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
			if sitio and sitio.abre(T.c, dt): p.vibra(.8, 60)

# ---------- golpes ----------
func _pega(f: Dictionary, d: float, parte: String, dir: Vector3, filo: bool) -> void:
	var esp: bool = sitio == null and f.kind != "bug" and f.has("l") and g.ciu.espalda(f, g.cabeza)
	if esp: d *= 4
	g.sim.hit(f, d, parte, dir, filo)
	if f.st == "down" and f.kind != "bug" and (esp or parte == "cabeza"):
		lento(); g.sim.stat("perfectos")
		if esp: g.toast("Por la espalda: ni se enteró")
func _empuja(f: Dictionary, d: Vector3, m: float) -> void:
	var x: float = f.x + d.x * m; var z: float = f.z + d.z * m
	if f.kind != "boss" and (sitio.libre(x, z) if sitio else (g.ciu.libre(x, z, f.l) if f.has("l") else g.sim.link(Sim.cel(f.x, f.z), Sim.cel(x, z)) or Sim.cel(f.x, f.z) == Sim.cel(x, z))): f.x = x; f.z = z
# ---------- por cuadro ----------
func cuadro(dt: float) -> void:
	pa.yo = Vector2(g.cabeza.x, g.cabeza.z); pa.vi.aca = sitio == null and not g.lejos; pa.presente = sitio == null
	if _lfin and (Time.get_ticks_msec() > _lfin or cambiando): _lfin = 0; Engine.time_scale = 1.0
	if sitio: sitio.yo = pa.yo; sitio.agach = g.agachado(); if not cambiando: sitio.tick(dt)
	mn.cuadro(dt); arm.cuadro(dt); amb.cuadro(dt); deco.cuadro(dt); feria.cuadro(dt)
	if pa.vi.bes and not sitio and g.vigA > .3: pa.vi.oye(dt * .5) # caminar también hace ruido
	rojo = maxf(0, rojo - dt * 1.8); negro = move_toward(negro, 1.0 if cambiando else 0.0, dt * 3.2); var m: ShaderMaterial = g.vineta.material_override; m.set_shader_parameter("todo", negro); m.set_shader_parameter("rojo", maxf(maxf(rojo, .45 * (1 - pa.X.vida / 35.0) if pa.X.vida < 35 else 0.0), (1 - g.robot.resto / 60.0) * (.45 + .15 * sin(g.t * 6)))); g.vineta.visible = g.vineta.visible or negro > 0 or rojo > 0 or pa.X.vida < 35 or g.robot.resto < 60; g.mundo.manija = Vector3.INF
	caza = sitio == null and g.ciu.foes.any(func(f): return f.st == "caza")
	_rui -= dt
	if _rui < 0 and sitio == null: # lo que se oye cuando no hay nadie
		_rui = 7 + randf() * 14
		if g.adentro > .5 and not en("refugio"): g.snd.golpe(["cruje", "goteo", "lejano", "susurro", "metal"][randi() % 5], g.cabeza + Vector3(randf() - .5, .2, randf() - .5).normalized() * 6, .5)
		elif g.lejos: g.snd.golpe(["aullido", "lejano"][randi() % 2], g.cabeza + Vector3(randf() - .5, .3, randf() - .5).normalized() * 9, .35)
	for f in g.ciu.foes: # respiran, gruñen y arrastran los pies: se los oye antes de verlos
		if f.st == "down" or Vector2(f.x - g.cabeza.x, f.z - g.cabeza.z).length() > 13: continue
		f._vz = f.get("_vz", randf() * 4) - dt
		if f._vz < 0: f._vz = 2.2 + randf() * 3.5 if f.st == "caza" else 5 + randf() * 7; g.snd.golpe({"palido": "gemido", "reptil": "chillido", "bug": "bicho", "raider": "tos"}.get(f.kind, "gemido"), Vector3(f.x, f.y + 1.4, f.z), .9 if f.st == "caza" else .55)
	if g.caido() and sitio == null and not cambiando: # tirado: un compañero cerca lo puede levantar; si no, se vuelve al súper
		_cai += dt; var am: bool = g.red.hay() and g.red.otros.values().any(func(o): return o.visto and not o.caido and o.cab.origin.distance_to(g.cabeza) < 40)
		if am and _cai < 25:
			if int(_cai) % 6 == 0 and int(_cai - dt) % 6 != 0: g.toast("Te apagaste.\nUn compañero puede ponerte una pila")
		elif _cai > 1.2: _cai = 0; fundido(_desmayo)
	else: _cai = 0.0
	_luz(dt); _panel(); _charlas(dt)
	if sitio: return
	for p in g.P:
		var H = p.hold
		if H and H.has("obj"):
			if H.v.st != "espera": p.hold = null; continue
			if p.pos.distance_to(g.cabeza) < .45 and p.vivo: pa.mira(H.v, dt)
		if pa.mascota and p.on and p.pos.distance_to(Vector3(pa.mascota.x, .45 if pa.mascota.tipo == "perro" else .95, pa.mascota.z)) < .32:
			pa.mima(dt)
			if int(g.t / .3) != p.limpio: p.limpio = int(g.t / .3); p.vibra(.15, 20)
		p.antes = p.pos
		if p.on and p.vivo:
			for c in g.sim.cust:
				if c.st == "flee" and Vector2(c.x - p.pos.x, c.z - p.pos.z).length() < .4 and p.pos.y < 1.9: g.sim.catchThief(c); p.vibra(1, 120); break
	for v in pa.amigos:
		if v.get("ofrece", false) and v.np == "trueque": var q := mano_de(v); g.mundo.cosa("obj." + v.o, Mundo.pos(q.x, q.y, q.z, v.ang + sin(g.t) * .3, 1.3, 1.3, 1.3))
	if en("refugio"): _refugio()
func _refugio() -> void:
	var X: Dictionary = pa.X; var R: Vector3 = Ciudad.REF; var m = g.mundo
	if X.prem.has("maquinita"): m.cosa("f_maquina", Mundo.pos(6.9 + R.x, 0, 2.5 + R.z, PI))
	for i in 4:
		var k: String = ["oso", "pez", "gorro", "globo2"][i]
		if X.prem.has(k): m.cosa("premio." + k, Mundo.pos([3.7, 5.3, 7.2, 1.6][i] + R.x, [.52, .52, .62, .8][i], [2.35, 2.4, -2.5, 2.5][i] + R.z, PI if i != 2 else 0.0))
	for i in X.refu.size():
		if X.refu[i]: var q: Vector3 = Viaje.repisa(i) + R; m.cosa("obj." + X.refu[i], Mundo.pos(q.x, q.y + .12, q.z, sin(i * 2.3) * .3, 1.35, 1.35, 1.35))
	for i in X.trof.size(): m.cosa("obj.trofeo", Mundo.pos(3.5 + i * .5 + R.x, 2.32, -2.72 + R.z, 0, 1.6, 1.6, 1.6), 1, .8, .6)
func _charlas(dt: float) -> void: # quien te espera te habla cuando te parás enfrente
	if sitio or pa.charla != null or hay_pelea() or g.tabP.on: _esp = 0.0; return
	for v in pa.amigos + ([amb.v] if amb.v else []):
		if v.st != "espera" or g.P.any(func(p): return p.hold and p.hold.has("obj")): continue
		var d := Vector2(v.x - g.cabeza.x, v.z - g.cabeza.z)
		if d.length() > 2.3: _hab.erase(v.id); continue
		if d.length() < 1.6 and d.normalized().dot(Vector2(g.mira.x, g.mira.z)) > .75 and not _hab.has(v.id):
			_esp += dt
			if _esp > .5: _esp = 0.0; _hab[v.id] = 1; amb.habla() if is_same(v, amb.v) else habla(v)
			return
	_esp = 0.0
func entro(e: Variant) -> void: # cambió de edificio
	if e == null: return
	var q: Dictionary = e[0]; var X: Dictionary = pa.X; var n: String = {"refugio": "Tu refugio", "feria": "Feria del páramo", "bunker": "Refugio 9", "torre": "Departamentos", "casa": "Una casa", "cabana": "Cabaña", "subte": "Subte", "sucursal": "Tu sucursal" if X.suc != null else ""}.get(q.k, Ciudad.SPEC[q.k][7].capitalize() if Ciudad.SPEC.has(q.k) else "")
	if n: g.toast(n)
	if q.has("paz") or X.ciu.vis.has(q.id): return
	X.ciu.vis[q.id] = 1; g.sim.stat("exped"); g.sim.gain(20 + g.sim.S.lvl * 2); pa.vi.radia(3); var k: String = {"cuartel": "deposito", "galpon": "puerto", "bunker": "sotano"}.get(q.k, q.k); X.exp[k] = X.exp.get(k, 0) + 1
	if q.k == "bunker": g.toast("Algo se mueve ahí abajo")
func busca_mision(d: Dictionary) -> bool: # el objeto de la historia está mientras haga falta
	return pa.X.sot == d.i if d.mis == "sotano" else pa.X.obj.get(d.mis, 0) < 1
func encontro(d: Dictionary) -> void:
	g.snd.suena("goal"); g.toast("¡Lo encontraste!\n" + E.lugar(d.mis).obj)
	if d.mis == "sotano" and pa.X.sot < 3:
		var q: Array = E.SOTANO[int(pa.X.sot)]; pa.vi.pregunta(q[0], "Refugio 9", q[1]); pa.X.sot += 1
		if pa.X.sot == 3: pa.X.flags.reactor = g.sim.S.day
func _luz(dt: float) -> void: # linterna en la cabeza del robot: alumbra adonde mirás, o adonde apunta la mano libre
	var on: bool = (sitio != null) or (g.adentro > .4 and not en("refugio")) or g.cabeza.y < -1 or (g.mundo.apag > .3 and g.cabeza.z < .3 and not g.lejos) or (g.lejos and g.sim.S.t > 1110); linterna.visible = false
	if not on: g.mundo.luz_mano(Vector3.ZERO, Vector3.FORWARD, 0); return
	var d: Vector3 = -g.cam.global_basis.z; foco = foco.lerp(d, 1 - exp(-dt * 12)).normalized(); g.mundo.luz_mano(g.cabeza + Vector3(0, .12, 0), foco, (2.2 + .7 * pa.nivel("linterna")) * (1.5 if pa.X.mut.has("ojos") else 1.0) * (.55 if g.robot.nivel() < .02 else 1.0) * (1.0 if sin(g.t * 31) * sin(g.t * 2.3) < .93 else .5))
func en_mano(p) -> void: # lo que se sostiene para revisar
	var H = p.hold; var b: Basis = p.giro(); g.mundo.cosa("obj." + H.obj, Transform3D(b.scaled(Vector3.ONE * 1.25), p.pos + b.y * .05))

# ---------- diálogos ----------
func _panel() -> void:
	var c = pa.charla if sitio == null or (pa.charla and pa.charla.v.np == "aviso") else null; var on: bool = c != null and not (c.v.np != "aviso" and hay_pelea())
	if on:
		var v: Dictionary = c.v
		var yo_: bool = v.np in ["fin", "aviso"]
		if not yo_ and Vector2(v.x - g.cabeza.x, v.z - g.cabeza.z).length() > 4.2: pa.despues(); return
		if not is_same(ult, v) or not dlg.on:
			var h: Vector3 = g.cabeza; var d: Vector3 = Vector3(v.x - h.x, 0, v.z - h.z).normalized() if not yo_ else g.mira; var r := d.cross(Vector3.UP); dlg.position = h + d * .56 + r * (.3 if not yo_ else 0.0) + Vector3(0, -.14, 0); var a := h - dlg.position; dlg.rotation = Vector3(-.06, atan2(a.x, a.z), 0); ult = v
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
func puede(k: String) -> String: # el sueño es lo único que no se recorre a pie
	return "Ahora no" if g.sim.raid != null or pa.golpes != null or pa.vi.agu != null or pa.vi.bes != null or g.red.activa() else ""
func viajar(k: String) -> void:
	if k != "pesadilla" or puede(k) or cambiando or sitio: return
	g.cerrar_tableta(); g._vaciar_manos(); pa.despues(); g.fin_fantasma() if g.fantasma else null; g.guardar(); fundido(_suena)
func _suena() -> void:
	g.avisos.clear(); vuelta = [g.rig.position, g.rig.rotation.y, g.fis.pies]; var v = Viaje.new(g.sim, "pesadilla")
	if not g.opt.foes: v.foes = []
	sitio = v; g.mundo.entrar(v); var p := Vector2(v.salida.x, v.salida.z); var c := Viaje.pto(v._centro(Vector2i.ZERO)); g.fis.pies = 0.0; g.rig.position.y = g.altura(); _planta(c, (c - p).normalized()); g.toast("¿Estás dormido?\nSeguí el sonido del teléfono")
func levanta() -> void: # lo revivió un compañero
	_cai = 0.0; rojo = 0.0; g.snd.suena("level")
func _planta(p: Vector2, d: Vector2) -> void: # pone al jugador en un lugar mirando hacia d
	g.girar(atan2(-d.x, -d.y) - atan2(-g.mira.x, -g.mira.z)); g.rig.position += Vector3(p.x - g.cabeza.x, 0, p.y - g.cabeza.z); g.cabeza = g.cam.global_position; g.ultCab = Vector3.INF; g.fis.valida = Vector3.INF
func volver(_bien: bool) -> void: fundido(_vuelve)
func _vuelve() -> void:
	if sitio == null: return
	g.moch.guardar(); g._vaciar_manos(); sitio = null; pa.despues(); g.mundo.salir(); g.fis.pies = vuelta[2]; g.rig.position = vuelta[0]; g.rig.rotation.y = vuelta[1]; g.cabeza = g.cam.global_position; g.fis.valida = Vector3.INF; g.sucio = 2; g.precios = true; g.clave = ""; ult = null; pa.X.sue += 1; pa.X.sueD = g.sim.S.day; pa.X.vida = 100.0; g.snd.suena("chime")
# ---------- novedades ----------
func novedad(k: String, d: Variant) -> void:
	var s = g.snd; var m = g.mundo
	match k:
		"hit":
			if d.kind == "bug": s.suena("hurt"); m.chispazo(Vector3(d.x, d.get("y", 0.0) + .15, d.z), 8, Color(.6, .9, .1)); return
			var q := Gente.punto(d, d.get("_ult", "torso")); s.suena("carne" if m.gore else "hurt")
			if m.gore: m.sangrar(q, d.get("_de", Vector3.ZERO) * 1.9 + Vector3(0, .3, 0), 12)
			else: m.chispazo(q, 8, Color(1, .7, .3))
		"corte":
			if m.gore: s.suena("tajo"); m.mancha(Vector3(d.x, d.get("y", 0.0), d.z), .5)
		"down":
			_deja_botin(d)
			if d.kind == "bug": s.suena("squish"); m.chispazo(Vector3(d.x, d.get("y", 0.0) + .1, d.z), 16, Color(.6, .9, .1), 2); return
			var q := Vector3(d.x, d.get("y", 0.0) + 1, d.z)
			if m.gore: m.sangrar(q, d.get("_de", Vector3.ZERO) + Vector3(0, .6, 0), 26)
			else: m.chispazo(q, 26, Color(1, .55, .15), 4)
			s.suena("win" if d.kind == "boss" else "gruñe")
			if d.kind == "boss": g.fiesta(); g.toast("¡Cayó %s!" % E.JEFES[d.j][0])
			if d.kind == "boss" and d.j == "patrona" and d.has("l") and not g.sim.remoto: pa.gano()
		"escudo": s.suena("beep"); m.chispazo(Gente.punto(d, "anteL"), 10, Color(1, .9, .6), 3)
		"balazo":
			var o: Vector3 = d.a
			var mio: bool = d.get("q", 0) == g.red.yo
			if not mio and not g.red.otros.has(d.q): return
			var h: Vector3 = (g.cabeza if mio else g.red.otros[d.q].cab.origin) + Vector3(0, -.15, 0)
			var da := randf() < .5; var fi := h if da else h + Vector3(randf() - .5, randf() * .5, randf() - .5) * 1.6
			if sitio == null: # las paredes y los muebles también cubren
				var w: Dictionary = g.fis.rayo(o + (h - o).normalized() * .4, fi, 1 | 16)
				if w: da = false; fi = w.position; m.chispazo(fi, 6, Color(1, .8, .5), 2)
			m.rayo(o, fi, Color(1, .6, .2)); s.golpe("pistola", o, 1.0)
			m.chispazo(o, 8, Color(1, .7, .3), 3)
			if da and mio: pa.golpea(d.d)
		"pega":
			if d.q == g.red.yo: pa.golpea(d.d)
		"molotov": m.bombas.append({"a": d.a, "b": d.b, "t": 0.0}); s.suena("fuego")
		"fuego":
			s.suena("fuego")
			if not visto.has("f"): visto.f = 1; g.toast("¡Fuego! El matafuego está al lado de la puerta")
		"cria": s.suena("squish")
		"ruge": s.golpe({"palido": "grito", "reptil": "chillido", "bug": "bicho"}.get(d.kind, "alerta"), Vector3(d.x, d.get("y", 0.0) + 1.4, d.z), 1.0)
		"dolor":
			rojo = 1.0
			s.suena("hurt")
			for p in g.P: p.vibra(1, 90)
		"cae": pass
		"venda": s.suena("goal")
		"goalito": s.suena("level"); g.fiesta()
		"etiqueta": g.mundo.etiquetar(g)
		"tema": s.tema(pa.X.tema)
		"herido": s.suena("hurt"); g.toast("¡Hirieron a %s!\n%s" % [d.name, "Acercate y vendalo"])
		"rinde": s.suena("chime"); g.toast("Uno se rindió\nAcercate y decidí qué hacer con él")
		"muta": rojo = 1.0; s.suena("muta"); g.toast("¡MUTASTE! %s\n%s" % [E.MUT[d][0], E.MUT[d][1]])
		"huye": s.suena("siren"); g.toast("¡La Patrona escapa herida!\nVa para el Mercado Cenit")
		"persigue": g.toast("La Patrona se atrincheró en su súper\nMirá el mapa: Mercado Cenit")
		"sombra": s.suena("fantasma"); m.chispazo(Vector3(d.x, 1.1, d.z), 26, Color(.3, .15, .5), 3)
		"despierta": s.suena("telefono"); pa.vi.pregunta("Una voz conocida", "Del otro lado", E.SUENOS[int(pa.X.sue) % E.SUENOS.size()], [["Despertar", func(): pa.despues(); volver(true), true]])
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
		"charla": dlg.s.sucia = true; s.suena("click")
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
		"fabricado": # aparece arriba del banco
			var f = g.sim.S.furn.filter(func(q): return q.k == "taller"); var q: Vector3 = Vector3(f[0].x, 1.15, f[0].z) if f.size() else g.cabeza + g.mira * .5
			g.fis.crea(Armas.nueva(d, 0) if d in E.ARMAS else {"mun": d.substr(2), "n": 10 if d == "b_pistola" else 5}, Transform3D(Basis(Vector3.UP, 1.2), q))
		"barrio": s.suena("level"); g.fiesta(); g.toast("El barrio revive\n" + d)
		"ladra":
			if g._oye(d.x, d.z, 12): s.suena("ladra" if d.tipo == "perro" else "beep")
		"final": g.fiesta(); s.suena("win")
func _deja_botin(d: Dictionary) -> void: # lo que llevaba encima queda en el piso
	if not d.has("l") or g.sim.remoto or d.kind in ["bug", "reptil"]: return
	var it := []; var q := randf()
	if d.kind == "raider" or d.kind == "boss":
		if d.tira: it.append({"mun": ["pistola", "pistola", "recortada", "fusil"][randi() % 4], "n": 3 + randi() % 6})
		if d.tira and q < .22: it.append(Armas.nueva("pistola", randi() % 6))
		if q > .7: it.append({"vd": 0.0})
		if d.kind == "boss": it.append_array([Armas.nueva("fusil", 18), {"mun": "fusil", "n": 40}, {"pila": {"t": "atomica", "c": 1.0}}])
	if q > .45: it.append({"chat": 2 + randi() % 4})
	for i in it.size(): g.fis.crea(it[i], Transform3D(Basis(Vector3.UP, i * 2.0), Vector3(d.x, d.y + .9 + i * .12, d.z)), Vector3(randf() - .5, 1.2, randf() - .5) * 1.4)
func _desmayo() -> void: # despierta en el súper; algo de lo que llevaba se perdió
	if g.robot.apagado: g.robot.prende(); g.toast("Te enchufaron una pila de emergencia")
	var S: Dictionary = g.sim.S; g._vaciar_manos()
	if pa.vi.agu: pa.vi.rinde_aguante(); pa.X.vida = 60.0; return
	var c := roundi(maxi(0, S.money) * (.15 if pa.X.dif == 2 else .04)) if not g.lejos else 0; g.sim.pay(c, "asaltos"); pa.X.vida = 60.0; var n := 0
	if g.lejos:
		for i in g.robot.bolsa.size():
			if g.robot.bolsa[i] != null and (pa.X.dif == 2 or randf() < .5): g.robot.bolsa[i] = null; n += 1
	var q: Vector2 = g.sim.near(g.sim.dim().x / 2.0, -g.sim.dim().y + 1.2); g.fis.planta(Vector3.ZERO); g.rig.position.y = g.altura(); _planta(q, Vector2(0, 1)); g.ciu.trae([g.cabeza], true); g.toast("Te apagaste y te trajeron al súper\n" + ("Perdiste %d cosas de la mochila" % n if n else ("Te sacaron " + Datos.pesoK(c) if c else "No perdiste nada")))
