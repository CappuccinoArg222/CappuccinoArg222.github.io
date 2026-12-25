extends "res://src/viaje.gd"
## Manejar el camión. El camión queda quieto en el origen mirando a -z y lo que se mueve es el camino: marea menos.
const VOL := Vector3(-.42, 1.36, -.42); const RV := .21; const ANCHO := 4.6
var dest := ""; var nivel := 1; var vel := 0.0; var lat := 1.6; var dist := 0.0; var largo := 760.0; var chapa := 100.0; var giro := 0.0; var obst := []; var orilla := []; var emb := []; var llego := false; var toma := {}; var sacude := 0.0; var bocina := 0.0

func _init(sim, a: String) -> void:
	super(sim, "ruta"); dest = a; nivel = maxi(1, s.pa.nivel("camion")); salida = Vector3(0, 0, 999); bot = 3; var q := 60.0
	while q < largo - 40: # obstáculos cada vez más juntos, siempre con un carril libre
		var c := azar(); var o: float = (azar() * 2 - 1) * 2.7; obst.append({"s": q, "o": o, "k": "ruta_auto" if c < .4 else ("ruta_pozo" if c < .7 else "k_barril"), "r": azar() * TAU, "ya": false})
		if c > .85: obst.append({"s": q + 3, "o": -o, "k": "k_barril", "r": 0.0, "ya": false})
		q += 26 + azar() * 22
	q = -20.0
	while q < largo + 160:
		for e in [-1, 1]:
			var c := azar(); orilla.append([q + azar() * 6, e * (7.5 + azar() * 16), "ruta_roca" if c < .35 else ("ruta_arbol" if c < .7 else ("ruta_ruina" if c < .8 else "ruta_roca")), azar() * TAU, .7 + azar() * 1.1])
		orilla.append([q, -6.2, "ruta_poste", 0.0, 1.0]); q += 14.0
	emb = [largo * .26, largo * .62]
	if s.S.lvl > 26: emb.append(largo * .82)
static func eje(q: float) -> float: return sin(q * .011) * 16 + sin(q * .027 + 1) * 5 # por dónde va el camino
func en(q: float, o: float) -> Vector3: return Vector3(eje(q) - eje(dist) + o - lat, 0, dist - q)
func libre(_x: float, _z: float) -> bool: return true
func ve(_a: Vector2, _b: Vector2) -> bool: return true
func distrae(_p: Vector2) -> int: return 0
func espalda(_f: Dictionary) -> bool: return false

# ---------- volante ----------
func _ang(p: Vector3) -> float: var d := p - VOL; return atan2(d.y * .8 - d.z * .6, d.x)
func agarra(i: int, p: Vector3) -> bool:
	if p.distance_to(VOL) > .34: return false
	toma[i] = _ang(p); return true
func suelta(i: int) -> void: toma.erase(i)
func dobla(i: int, p: Vector3) -> void:
	if not toma.has(i): return
	var a := _ang(p); giro = clampf(giro - wrapf(a - toma[i], -PI, PI) / maxf(1, toma.size()), -2.2, 2.2); toma[i] = a

func tick(dt: float) -> void:
	t += dt; ruido = 0; s.pa.yo = yo; sacude = maxf(0, sacude - dt); bocina = maxf(0, bocina - dt)
	if toma.is_empty(): giro = lerpf(giro, 0.0, 1 - exp(-dt * 2.5))
	var fuera := absf(lat) > ANCHO - .9; var tope := (12.5 + nivel * 1.5) * (.45 if fuera else 1.0); vel = move_toward(vel, tope if dist < largo - 25 else 3.0, dt * (9.0 if vel > tope else 3.2)); dist += vel * dt
	lat = clampf(lat + clampf(giro / 1.25, -1, 1) * vel * .42 * dt - (eje(dist) - eje(dist - vel * dt)) * .35, -ANCHO - .6, ANCHO + .6) # en las curvas el camión se va para afuera
	if fuera and sacude <= 0: sacude = .3; s.emit("banquina")
	for o in obst:
		if o.ya or absf(o.s - dist - 1.6) > 1.7: continue
		if absf(o.o - lat) < {"ruta_auto": 2.0, "ruta_pozo": 1.3, "k_barril": 1.35}[o.k]: o.ya = true; var d: float = {"ruta_auto": 26.0, "ruta_pozo": 9.0, "k_barril": 7.0}[o.k] / (.7 + nivel * .3); chapa -= d; vel *= .35 if o.k == "ruta_auto" else .75; s.emit("choque", o)
	while emb.size() and dist > emb[0]: emb.pop_front(); _emboscada()
	for f in foes: _moto(f, dt)
	foes = foes.filter(func(f): return not f.gone)
	if chapa <= 0 or s.pa.X.vida <= 0: caido = true
	elif dist >= largo and not llego: llego = true; s.emit("llegaste", dest)
func _emboscada() -> void:
	s.emit("emboscada")
	for i in 1 + mini(3, s.S.lvl / 14): var hp: float = (2.0 + s.S.lvl / 16.0) * s.pa.vi.k_hp(); var e := -1.0 if i % 2 else 1.0; foes.append({"id": s.nid(), "exp": 1, "seed": int(azar() * 900000), "kind": "raider", "x": e * (3 + i * .4), "z": 26.0 + i * 5, "ang": PI, "hp": hp, "max": hp, "st": "caza", "t": 0.0, "hurt": 0.0, "gone": false, "work": false, "mov": false, "loot": [], "cut": 0, "pz": {}, "caida": 0.0, "hunde": 0.0, "golpe": 0.0, "aim": false, "monta": true, "y": -.06, "lado": e, "fase": azar() * TAU, "_cp": 2.5 + i, "sv": 0.0, "ult": Vector2.ZERO})
func _moto(f: Dictionary, dt: float) -> void: # va y viene al costado del camión, disparando
	if f.st == "down": f.y = 0.0; f.monta = false; f.z += vel * dt; f.t -= dt; f.caida += dt; f.gone = f.z > 40 or f.t <= 0; return
	f.hurt = maxf(0, f.hurt - dt); f.golpe = maxf(0, f.golpe - dt * 2.5); f._cp -= dt; var hz := -7.0 + sin(t * .5 + f.fase) * 4.0; f.z += clampf(hz - f.z, -5, 5) * dt * .8; f.x += (f.lado * (3.0 + sin(t * .7 + f.fase) * .5) - f.x) * dt; f.ang = PI
	if chapa > 0 and absf(clampf(giro / 1.25, -1, 1)) > .55 and signf(giro) == f.lado and absf(f.z) < 2.6 and absf(f.x) < 3.4: s.hit(f, 99, "torso", Vector3(f.lado, .3, 0), true); s.emit("choque", f); return # lo apretaste contra la banquina
	if f._cp <= 0 and f.z < 6: f._cp = 2.6 + azar(); f.golpe = 1.0; s.emit("balazo", {"a": Vector3(f.x, 1.5, f.z), "f": f, "d": 5}); chapa -= 1.5

func dibuja(m) -> void: # todo lo que pasa por la ventana
	var M4 := func(q: float, o: float, r: float, e: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, r).scaled(Vector3.ONE * e), en(q, o))
	var q0 := floorf(dist / 4) * 4 - 16
	for i in 34: var q := q0 + i * 4; var p := en(q, 0); m.cosa("ruta_piso", Transform3D(Basis(Vector3.UP, atan2(eje(q + 2) - eje(q - 2), -4.0) + PI), p))
	for o in orilla:
		if o[0] > dist - 14 and o[0] < dist + 125: m.cosa(o[2], M4.call(o[0], o[1], o[3], o[4]))
	for o in obst:
		if o.s > dist - 10 and o.s < dist + 120 and not (o.ya and o.k != "ruta_auto" and o.k != "ruta_pozo"): m.cosa(o.k, M4.call(o.s, o.o, o.r if o.k != "ruta_pozo" else 0.0, 1.0))
	for f in foes: m.cosa("moto", Transform3D(Basis(Vector3.UP, PI if f.st != "down" else 1.2), Vector3(f.x + (0.0 if f.st != "down" else .9), 0, f.z)))
	if dist > largo - 120: m.cosa("ruta_cartel", M4.call(largo + 14, 5.2, PI, 1.0))
	m.cosa("cabina", Transform3D()); m.cosa("volante", Transform3D(Basis(Vector3.RIGHT, -.64) * Basis(Vector3.BACK, -giro), VOL)); m.cosa("aguja", Transform3D(Basis(Vector3.BACK, 1.9 - 3.6 * vel / 20.0), Vector3(-.42, 1.44, -.717))); m.cosa("aguja", Transform3D(Basis(Vector3.BACK, 1.9 - 3.6 * maxf(0, chapa) / 100.0), Vector3(-.16, 1.44, -.717)))
