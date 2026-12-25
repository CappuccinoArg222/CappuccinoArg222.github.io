extends RefCounted
## Los juegos de la feria: tiro al blanco, embocar latas y la maquinita. También la maquinita del refugio.
const E := preload("res://src/extra.gd"); const Pantalla := preload("res://src/pantalla.gd"); const Panel_ := preload("res://src/panel.gd")
const FER := preload("res://src/ciudad.gd").FER; const TIRO := FER + Vector3(2.2, 0, -2.8); const LATAS := FER + Vector3(6.2, .98, -2.72)
var g; var acc; var juego := ""; var t := 0.0; var patos := []; var latas := []; var puntos := 0; var maq := Panel_.new(); var nave := 0.0; var bala := []; var malos := []; var dirm := 1.0; var ola := 0; var vidas := 3; var _c := 0.0; var _f := 0.0; var _mt := 0.0
func _init(main, a) -> void:
	g = main; acc = a; var s := Pantalla.new(); s.preparar(g, 400, 460, _pinta); g.add_child(maq); maq.preparar(s, .52); g.paneles.append(maq)
func aca() -> bool: return acc.en("feria")
func tick_(n: int) -> void:
	if n > 0: acc.pa.X.tick += n; g.toast("+%d boletos" % n); g.snd.suena("goal")
func apunta(p, H) -> void:
	if not aca() or H != null: return
	for q in [[1.0, -2.7, "tiro"], [5.0, -2.7, "latas"], [2.4, 2.0, "premios"]]: g._prueba(p, AABB(FER + Vector3(q[0], .7, q[1]), Vector3(2.4, .5, .9)), {"k": "puesto", "n": q[2]})
func describe(T: Dictionary) -> String:
	match T.n:
		"tiro": return "" if juego else "Tiro al blanco: 30 segundos"
		"latas": return "" if juego else "Voltear las latas: cuatro pelotas"
	return "Canjear premios\nTenés %d boletos" % acc.pa.X.tick
func actuar(_p, T: Dictionary) -> void:
	match T.n:
		"tiro":
			if juego == "": juego = "tiro"; t = 30.0; puntos = 0; g.snd.suena("chime"); g.fis.crea({"arma": "rayos", "balas": 99, "mag": true, "feria": 1}, Transform3D(Basis(Vector3.UP, .4), TIRO + Vector3(0, 1.1, .75))); patos = range(9).map(func(i): return {"p": TIRO + Vector3(-.85 + (i % 3) * .85, 1.12 + (i / 3) * .42, .1), "v": i % 2 == 0, "t": randf() * 2, "n": 1 + i / 3})
		"latas":
			if juego == "":
				juego = "latas"; t = 25.0; puntos = 0; g.snd.suena("chime"); _arma_latas()
				for i in 4: g.fis.crea({"pel": 1}, Transform3D(Basis.IDENTITY, LATAS + Vector3(-.3 + i * .2, .25, .85)))
		"premios": premios()
func tira(o: Vector3, d: Vector3) -> void: # un disparo del juego
	if juego != "tiro": return
	for q in patos:
		if q.v and AABB(q.p - Vector3(.15, .12, .1), Vector3(.3, .26, .2)).intersects_ray(o, d) != null: q.v = false; q.t = 1.2 + randf(); puntos += q.n; g.snd.suena("lata"); g.dinero(q.p, "+%d" % q.n); return
func _arma_latas() -> void:
	latas = []
	for f in 3:
		for i in 3 - f: latas.append({"p": LATAS + Vector3((i - (2 - f) / 2.0) * .125, f * .15 + .075, 0), "v": Vector3.ZERO, "w": 0.0, "a": 0.0, "caida": false})
func pega(q: Dictionary) -> bool: # una pelota que vuela
	if juego != "latas" or not aca(): return false
	for l in latas:
		if not l.caida and l.p.distance_to(q.p) < .14:
			for o in latas: # se caen las que toca y las de arriba
				var d: float = o.p.distance_to(q.p)
				if not o.caida and (d < .2 or (o.p.y > l.p.y + .05 and absf(o.p.x - l.p.x) < .13)): o.caida = true; o.v = q.v * .45 + Vector3(randf() - .5, 1 + randf(), 0); o.w = randf() * 14 - 7; puntos += 1
			g.snd.suena("lata"); return true
	return false
func premios(desde := 0) -> void:
	var X: Dictionary = acc.pa.X; var o := []
	for e in E.PREMIOS.slice(desde, desde + 3): o.append(["%s · %s" % [e[1], "ya es tuyo" if X.prem.has(e[0]) else "%d boletos" % e[2]], func(): X.tick -= e[2]; X.prem.append(e[0]); g.snd.suena("win"); g.fiesta(); premios(desde), X.tick >= e[2] and not X.prem.has(e[0])])
	o.append(["Ver más", func(): premios(3 if desde == 0 else 0), true]); o.append(["Listo", acc.pa.despues, true]); acc.pa.vi.pregunta("Premios", "Feria del páramo", "Tenés %d boletos. Lo que ganes queda en tu refugio." % X.tick, o)
func _fin(ok: bool) -> void:
	juego = ""; g.toast("¡Tenemos un ganador!" if ok else "¡Uy, por poquito!"); g.snd.suena("win" if ok else "close")
	for e in g.fis.lista().duplicate():
		if e.d.has("feria") or e.d.has("pel"): g.fis.borra(e)
	for p in g.P:
		if p.hold and (p.hold.has("feria") or p.hold.has("pel")): p.hold = null
func cuadro(dt: float) -> void:
	var ref: bool = acc.en("refugio") and acc.pa.X.prem.has("maquinita"); var hay: bool = aca() or ref
	if maq.on != hay: maq.on = hay; maq.s.sucia = true; juego = "" if not hay else juego
	if not hay: return
	maq.position = FER + Vector3(9.6, 1.44, -2.12) if aca() else preload("res://src/ciudad.gd").REF + Vector3(6.9, 1.44, 2.12); maq.rotation = Vector3(-.04, 0.0 if aca() else PI, 0)
	if juego == "maq": _maquina(dt)
	if not aca(): return
	for q in patos:
		if juego != "tiro": break
		q.t -= dt
		if q.t <= 0: q.v = not q.v; q.t = (1.4 if q.v else .7) + randf() * 1.3
		if q.v: g.mundo.cosa("pato", Transform3D(Basis.IDENTITY, q.p))
	for l in latas:
		if l.caida:
			if l.p.y > .08: l.v.y -= 9 * dt; l.p += l.v * dt; l.p.z = maxf(l.p.z, FER.z - 2.85); l.a += l.w * dt
		g.mundo.cosa("lata_feria", Transform3D(Basis(Vector3.BACK, l.a), l.p))
	if juego == "tiro":
		t -= dt
		if t <= 0: tick_(puntos / 2); _rec("tiro", puntos); _fin(puntos >= 16)
	elif juego == "latas":
		t -= dt
		if puntos >= 6 or t <= 0: tick_(puntos + (4 + int(t / 3) if puntos >= 6 else 0)); _fin(puntos >= 6)
func _rec(k: String, n: int) -> void:
	if n > int(acc.pa.X.rec.get(k, 0)): acc.pa.X.rec[k] = n; g.toast("¡Récord nuevo: %d!" % n)

# ---------- la maquinita: platillos que bajan ----------
func _nueva() -> void: juego = "maq"; puntos = 0; vidas = 3; ola = 0; nave = 0; bala = []; _oleada()
func _oleada() -> void:
	ola += 1; malos = []; dirm = 1.0
	for f in mini(4, 2 + ola / 2):
		for i in 6: malos.append(Vector2(-125 + i * 50, 70 + f * 34))
func _maquina(dt: float) -> void:
	_c -= dt; _f -= dt; var mejor = null
	for p in g.P: # la nave sigue a la mano más cercana, o a la palanca
		var l: Vector3 = maq.to_local(p.pos)
		if p.on and absf(l.z) < .75 and absf(l.y) < .8 and (mejor == null or absf(l.z) < absf(mejor.z)): mejor = l
		if absf(p.palanca().x) > .2: nave = clampf(nave + p.palanca().x * 260 * dt, -170, 170); mejor = null; break
	if mejor != null: nave = lerpf(nave, clampf(mejor.x * 700, -170, 170), 1 - exp(-dt * 14))
	if _f <= 0: _f = .38; bala.append(Vector3(nave, 400, -1)); g.snd.suena("bip")
	var baja := false
	for i in malos.size():
		malos[i].x += dirm * (34 + ola * 9) * dt
		if absf(malos[i].x) > 178: baja = true
	if baja:
		dirm = -dirm
		for i in malos.size(): malos[i].x = clampf(malos[i].x, -178, 178); malos[i].y += 14
	if malos.size() and randf() < dt * (.7 + ola * .25): var m: Vector2 = malos[randi() % malos.size()]; bala.append(Vector3(m.x, m.y, 1))
	var quedan := []
	for b in bala:
		b.y += b.z * (330 if b.z < 0 else 150 + ola * 12) * dt; var va := true
		if b.z < 0:
			for m in malos:
				if absf(m.x - b.x) < 17 and absf(m.y - b.y) < 13: malos.erase(m); puntos += 10; va = false; g.snd.suena("lata"); break
		elif absf(b.x - nave) < 20 and absf(b.y - 412) < 12: vidas -= 1; va = false; g.snd.suena("hurt")
		if va and b.y > 40 and b.y < 440: quedan.append(b)
	bala = quedan
	if malos.is_empty(): _oleada()
	if vidas <= 0 or malos.any(func(m): return m.y > 390): juego = "fin"; tick_(puntos / 60); _rec("maq", puntos)
	if _c <= 0: _c = .045; maq.s.sucia = true
func _pinta(s) -> void:
	s.fondo("#07120c"); s.title("PLATILLOS", 200, 26, 30, "#8dffb8", "center")
	if juego != "maq": s.text("Récord %d" % acc.pa.X.rec.get("maq", 0), 200, 120, 26, "#ffcf7a", "center"); (s.text("Hiciste %d" % puntos, 200, 170, 30, "#ffffff", "center", 380, 700) if juego == "fin" else null); s.btn("j", "JUGAR", 100, 230, 200, 84, _nueva, {"px": 36}); s.text("Mové la mano delante de la pantalla", 200, 360, 19, "#8dffb8", "center"); return
	s.text(puntos, 16, 26, 24, "#ffffff"); s.text("Vidas %d" % vidas, 384, 26, 20, "#ff8a7a", "right")
	for m in malos: s.rect(200 + m.x - 15, m.y - 5, 30, 10, "#c86aff", 5); s.rect(200 + m.x - 7, m.y - 11, 14, 9, "#e8c0ff", 5)
	for b in bala: s.rect(200 + b.x - 2, b.y - 7, 4, 14, "#fff27a" if b.z < 0 else "#ff5a4a", 2)
	s.rect(200 + nave - 18, 410, 36, 12, "#8dffb8", 4); s.rect(200 + nave - 4, 400, 8, 12, "#8dffb8", 2)
