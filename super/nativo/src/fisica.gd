extends RefCounted
## El cuerpo y las cosas: paredes que frenan al visor y a las manos, objetos con peso que se agarran, se caen, ruedan y se revolean.
## Cada cosa suelta es {id, d, x, y, z, q, du}: d dice qué es, du quién la movió por última vez (ese visor la simula). Viven en sim.S.cos y se guardan.
const Datos := preload("res://src/datos.gd"); const Sim := preload("res://src/sim.gd"); const Mundo := preload("res://src/mundo.gd"); const Robot := preload("res://src/robot.gd")
const PARED := 1; const SUELTO := 2; const MANO := 4; const MUEBLE := 16; const ANDA := .19; const TOPE := 70
const FORMA := { # malla, masa, nombre
	"bot": ["botella", .6, "Botella: tirala para distraer"], "vd": ["venda", .1, "Venda: frotala en el otro brazo"], "cart": ["cartuchos", .1, "Cartuchos"], "pel": ["pelota", .15, ""], "nafta": ["c_bidon", 4.0, "Bidón de nafta"], "yodo": ["c_frasco", .15, "Pastillas de yodo"], "chat": ["c_chatarra", .8, "Chatarra"], "semi": ["c_semillas", .05, "Semillas"], "mun": ["c_municion", .5, "Balas"], "mis": ["obj.mision", 1.0, "Lo que buscabas"], "lam": ["c_lampazo", 1.2, "Lampazo: pasalo por la mugre"], "mat": ["c_matafuego", 3.0, "Matafuego: gatillo para usarlo"], "cam": ["obj.camara", .8, "Cámara: gatillo para sacar la foto"], "rod": ["rodillo", .5, "Rodillo: apoyalo en la pared"], "pap": ["c_papel", .02, "Papel"], "bal": ["balde", .8, "Balde"], "cargador": ["a_cargador", .3, ""], "vaina": ["a_vaina", .02, ""]}
const MARMA := {"pistola": 1.1, "fusil": 3.4, "recortada": 2.6, "rayos": 1.6, "machete": .9, "cano": 1.4}
var g; var tienda: StaticBody3D; var sucia := true; var nat := []; var _f := {}; var esfera := SphereShape3D.new(); var capsula := CapsuleShape3D.new(); var valida := Vector3.INF; var vy := 0.0; var pies := 0.0; var _rig := Transform3D.IDENTITY; var _q := PhysicsShapeQueryParameters3D.new(); var _r := PhysicsRayQueryParameters3D.new(); var _tn := 0.0; var aire := 0.0
func _init(main) -> void: g = main; esfera.radius = .13; capsula.radius = ANDA; tienda = StaticBody3D.new(); tienda.collision_mask = 0; g.add_child(tienda); _rig = g.rig.global_transform
func esp() -> PhysicsDirectSpaceState3D: return g.get_world_3d().direct_space_state
func lista() -> Array: return g.sim.S.cos
func rayo(a: Vector3, b: Vector3, m := PARED) -> Dictionary: _r.from = a; _r.to = b; _r.collision_mask = m; _r.hit_from_inside = false; return esp().intersect_ray(_r)

# ---------- choque del local, de los muebles y de las cajas quietas ----------
func _caja(a: Vector3, b: Vector3, capa := PARED) -> void:
	var c: StaticBody3D = tienda if capa == PARED else tienda.get_child(0); var s := BoxShape3D.new(); s.size = (b - a).abs().max(Vector3.ONE * .02); s.margin = .01; var o := c.create_shape_owner(c); c.shape_owner_set_transform(o, Transform3D(Basis.IDENTITY, (a + b) / 2)); c.shape_owner_add_shape(o, s)
func local() -> void:
	sucia = false
	if tienda.get_child_count() == 0: var m := StaticBody3D.new(); m.collision_layer = MUEBLE; m.collision_mask = 0; tienda.add_child(m)
	for c in [tienda, tienda.get_child(0)]:
		for o in c.get_shape_owners(): c.remove_shape_owner(o)
	var S: Dictionary = g.sim.S; var q: Vector2i = g.sim.dim(); var H := 3.3; var e := .09; var dep: bool = S.dep > 0; var X: Dictionary = g.sim.pa.X
	_caja(Vector3(-e, 0, -q.y - e), Vector3(q.x + e, H, -q.y + e)); _caja(Vector3(q.x - e, 0, -q.y), Vector3(q.x + e, H, 0)); _caja(Vector3(-e, 0, -e), Vector3(3, H, e)); _caja(Vector3(5, 0, -e), Vector3(q.x + e, H, e)); _caja(Vector3(3, 2.35, -e), Vector3(5, H, e)); _caja(Vector3(-5, H - .1, -q.y), Vector3(q.x, H + .1, 0))
	if not dep: _caja(Vector3(-e, 0, -q.y), Vector3(e, H, 0)); _caja(Vector3(-9, 0, -9), Vector3(-e, 6, 0))
	else:
		var d: float = -Datos.DEPO[S.dep - 1].d; _caja(Vector3(-e, 0, -q.y), Vector3(e, H, -3.5)); _caja(Vector3(-e, 0, -2), Vector3(e, H, 0)); _caja(Vector3(-e, 2.3, -3.5), Vector3(e, H, -2)); _caja(Vector3(-5, 0, d - e), Vector3(0, H, d + e)); _caja(Vector3(-5, 0, -e), Vector3(0, H, e)); _caja(Vector3(-5 - e, 0, d), Vector3(-5 + e, H, -1.9)); _caja(Vector3(-5 - e, 0, -.7), Vector3(-5 + e, H, 0)); _caja(Vector3(-5 - e, 2.15, -1.9), Vector3(-5 + e, H, -.7)); _caja(Vector3(-9, 0, -9), Vector3(-5, 6, -3.2))
		if X.tapia > 0: _caja(Vector3(-5 - e, 0, -1.9), Vector3(-5 + e, 2.2, -.7))
	_caja(Vector3(q.x + e, 0, -9), Vector3(q.x + 6, 9, 0))
	if g.sim.pa.cerrado: _caja(Vector3(3, 0, -e), Vector3(5, 2.4, e))
	for f in S.furn:
		if f.get("_hide"): continue
		var m: AABB = g.mundo.mallas["mueble." + f.k].get_aabb(); var d := Sim.dims(f); var al: float = m.end.y if f.k != "caja" else .88
		if al < .15: continue
		_caja(Vector3(f.x - d.x * .25 + .03, 0, f.z - d.y * .25 + .03), Vector3(f.x + d.x * .25 - .03, al, f.z + d.y * .25 - .03), MUEBLE)
	for b in S.boxes:
		if b.at == "f": _caja(Vector3(b.x - .25, b.y, b.z - .2), Vector3(b.x + .25, b.y + .32, b.z + .2), MUEBLE)

# ---------- el jugador: camina con una cápsula y la cabeza no atraviesa nada ----------
func _barre(s: Shape3D, o: Vector3, d: Vector3, m := PARED | MUEBLE) -> float: # cuánto del movimiento entra
	_q.shape = s; _q.transform = Transform3D(Basis.IDENTITY, o); _q.motion = d; _q.collision_mask = m; _q.margin = 0.0; return esp().cast_motion(_q)[0]
func metido(s: Shape3D, o: Vector3, m := PARED | MUEBLE) -> bool: _q.shape = s; _q.transform = Transform3D(Basis.IDENTITY, o); _q.motion = Vector3.ZERO; _q.collision_mask = m; return esp().intersect_shape(_q, 1).size() > 0
func _capsula(c: Vector3) -> Vector3: var h := maxf(.45, c.y - pies - .42); capsula.height = maxf(h, ANDA * 2 + .02); return Vector3(c.x, pies + .42 + capsula.height / 2, c.z)
func camina(d: Vector3) -> Vector3: # devuelve lo que de verdad se movió
	var c: Vector3 = g.cabeza; var o := _capsula(c); var s: Shape3D = capsula
	if metido(s, o): s = esfera; o = c # asomado sobre un mostrador: manda la cabeza
	if metido(s, o): return d
	var k := _barre(s, o, d); var r := d * k * (.98 if k < 1 else 1.0); o += r
	if k < 1:
		for q in [Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
			var w: Vector3 = q * (1 - k)
			if w.length() < .0005: continue
			var j := _barre(s, o, w); w *= j * (.98 if j < 1 else 1.0); o += w; r += w
	return r
func cabeza(dt: float) -> void: # lo que se mueve el visor de verdad: contra la pared, el que se corre es el mundo
	var c: Vector3 = g.cam.global_position
	if g.acc.sitio: valida = c; return
	if not valida.is_finite() or valida.distance_to(c) > 1.2 or metido(esfera, valida): valida = c
	else:
		var d := c - valida; var k := 1.0 if d.length() < .0002 else _barre(esfera, valida, d)
		if k < 1:
			var o := valida + d * k * .98
			for q in [Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]: var w: Vector3 = q * (1 - k); o += w * _barre(esfera, o, w) * .98
			g.rig.position += Vector3(o.x - c.x, 0, o.z - c.z); c = Vector3(o.x, c.y, o.z)
		valida = c
	g.cabeza = c
	var h := rayo(Vector3(c.x, pies + .95, c.z), Vector3(c.x, pies - 30, c.z)); var y: float = h.position.y if h else pies # el piso
	if y > pies - .02 and vy <= 0: pies = lerpf(pies, y, 1 - exp(-dt * 18)) if y - pies < .5 else y; vy = 0; aire = 0
	elif pies - y < .32: pies = lerpf(pies, y, 1 - exp(-dt * 18)); vy = 0; aire = 0
	else:
		vy -= 9.8 * dt; aire += dt; pies = maxf(y, pies + vy * dt)
		if pies <= y:
			if vy < -7.5: g.sim.pa.golpea(-(vy + 7.0) * 6); g.snd.suena("golpe")
			else: g.snd.suena("step")
			vy = 0
	var yy: float = pies + g.altura(); var dy: float = yy - g.rig.position.y; g.rig.position.y = yy; g.cabeza.y += dy; valida.y += dy
func planta(p: Vector3) -> void: valida = Vector3.INF; pies = p.y; vy = 0 # tras un salto de lugar
func acomoda_mano(p) -> void: # la mano se queda de este lado de la pared
	if g.acc.sitio: return
	var a: Vector3 = g.cabeza - Vector3(0, .12, 0); var h := rayo(a, p.pos + (p.pos - a).normalized() * .05)
	if h: var d: Vector3 = h.position + h.normal * .05 - p.pos; p.corre(d)

# ---------- qué es cada cosa ----------
func malla(d: Dictionary) -> String:
	if d.has("arma"): return "arma." + ("dorada" if d.arma == "rayos" and g.sim.pa.X.prem.has("dorada") else d.arma)
	if d.has("ant"): return "obj." + d.ant
	for k in FORMA:
		if d.has(k): return FORMA[k][0]
	return ""
func medida(d: Dictionary) -> Array: # [centro, tamaño, masa]
	if d.has("box"): return [Vector3(0, .16, 0), Vector3(.5, .32, .38), 3.0 + mini(d.box.n, 24) * .22]
	if d.has("p"): var p: Dictionary = Datos.BY[d.p]; return [Vector3(0, p.h / 2, 0), Vector3(p.w, p.h, p.d) * (.8 if g.sim.S == null else .95), clampf(p.w * p.h * p.d * 480, .12, 3.0) * d.get("n", 1)]
	if d.has("pila"): return [Vector3.ZERO, Vector3(.07, .1, .07), .7]
	if d.has("mod"): return [Vector3.ZERO, Vector3(.13, .06, .06), .4]
	if d.has("cua"): return [Vector3.ZERO, Vector3(d.cua.w, d.cua.h, .03), .6]
	var k := malla(d); var b: AABB = _f.get(k, AABB())
	if not _f.has(k): b = g.mundo.mallas[k].get_aabb() if g.mundo.mallas.has(k) else AABB(-Vector3.ONE * .04, Vector3.ONE * .08); _f[k] = b
	var m := 0.5
	if d.has("arma"): m = MARMA.get(d.arma, 1.0)
	else:
		for q in FORMA:
			if d.has(q): m = FORMA[q][1]
	return [b.get_center(), b.size, m]
func nombre(d: Dictionary) -> String:
	if d.has("box"): return "%s\nCaja con %d" % [Datos.BY[d.box.p].name, d.box.n]
	if d.has("p"): return Datos.BY[d.p].name + (" × %d" % d.n if d.get("n", 1) > 1 else "")
	if d.has("arma"): return "%s\n%s" % [g.acc.E.ARMAS[d.arma], "%d en el cargador" % d.get("balas", 0) if g.acc.arm.CAP.has(d.arma) else ""]
	if d.has("mun"): return "%d balas de %s" % [d.n, {"pistola": "pistola", "fusil": "fusil", "recortada": "escopeta", "rayos": "lanzarrayos"}[d.mun]]
	if d.has("pila"): return "%s · %d %%" % [Robot.PILAS[d.pila.t][0], roundi(d.pila.c * 100)]
	if d.has("mod"): return "%s\n%s" % Robot.MODS[d.mod].slice(0, 2)
	if d.has("ant"): return g.acc.E.OBJ[d.ant][0]
	if d.has("mis"): return g.acc.E.lugar(d.mis).obj
	if d.has("semi"): return "Semillas de " + g.acc.E.SEMI[d.semi].to_lower()
	if d.has("chat"): return "Chatarra × %d" % d.chat
	for k in FORMA:
		if d.has(k): return FORMA[k][2]
	return ""
func dibuja(d: Dictionary, T: Transform3D, D: Dictionary) -> void:
	if d.has("box"): g.mundo.caja(D, d.box, T.scaled_local(Vector3(.5, .32, .38)), d.get("_ab", false))
	elif d.has("p"):
		var q: Dictionary = Datos.BY[d.p]; var n: int = d.get("n", 1)
		for i in mini(n, 6): D[q.shape].push((T * Transform3D(Basis.IDENTITY, Vector3((i % 3 - (minf(n, 3) - 1) / 2.0) * q.w * .9, (i / 3) * q.h, 0))).scaled_local(Vector3(q.w, q.h, q.d) * .95), 1, 1, 1, q.i)
	elif d.has("pila"): g.cuerpos.pila(d.pila, T)
	elif d.has("mod"): g.cuerpos.suelta("modulo", T, Color(Robot.COLORES[Robot.MODS.keys().find(d.mod) * 2]), 6.9)
	elif d.has("cua"): g.mundo.cosa("cuadro", T.scaled_local(Vector3(d.cua.w, d.cua.h, 1)), .5, .36, .24)
	elif d.has("rod"): var c := Color(g.deco.COLORES[d.rod]) if d.rod < g.deco.COLORES.size() else Color.WHITE; c = c.srgb_to_linear(); g.mundo.cosa("rodillo", T); g.mundo.cosa("rodillo_tela", T, c.r, c.g, c.b)
	elif d.has("arma"): g.acc.arm.dibuja(d, T)
	elif d.has("cargador"): g.acc.arm.dibuja_municion(d if d.n > 0 else {"cargador": d.cargador, "n": 1}, T)
	else: var k := malla(d); if k: g.mundo.cosa(k, T)

# ---------- cuerpos ----------
func _cuerpo(e: Dictionary, T: Transform3D, quieto := false) -> RigidBody3D:
	var m := medida(e.d); var b := RigidBody3D.new(); var s := BoxShape3D.new(); s.size = m[1].max(Vector3.ONE * .025); s.margin = .005; var o := b.create_shape_owner(b); b.shape_owner_set_transform(o, Transform3D(Basis.IDENTITY, m[0])); b.shape_owner_add_shape(o, s); b.mass = m[2]; b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = m[0]; b.collision_layer = SUELTO; b.collision_mask = PARED | SUELTO | MANO | MUEBLE; b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; b.angular_damp = .4; b.linear_damp = .05; b.contact_monitor = true; b.max_contacts_reported = 1; b.continuous_cd = m[1].length() < .3
	var pm := PhysicsMaterial.new(); pm.friction = .8; pm.bounce = .25 if e.d.has("pel") or e.d.has("bot") else .08; b.physics_material_override = pm; g.add_child(b); b.global_transform = T; b.body_entered.connect(_choco.bind(e)); b.sleeping = quieto; e._b = b; return b
func _choco(_otro: Node, e: Dictionary) -> void:
	var b: RigidBody3D = e.get("_b")
	if b == null or b.freeze: return
	var v: float = e.get("_v", Vector3.ZERO).length(); var p := b.global_position
	if e.d.has("bot") and v > 3.6: g.acc.mn.rompe(e, p); return
	if v > .7 and g.t - e.get("_ts", -1.0) > .12: e._ts = g.t; g.snd.golpe("box" if e.d.has("box") else ("lata" if e.d.has("arma") or e.d.has("chat") or e.d.has("mun") or e.d.has("vaina") else "put"), p, clampf(v / 5, .15, 1))
	if v > 2.4: g.ciu_ruido(p, .3)
func crea(d: Dictionary, T: Transform3D, v := Vector3.ZERO, w := Vector3.ZERO) -> Dictionary: # aparece una cosa suelta
	var e := {"id": g.sim.nid(), "d": d, "du": g.red.yo, "x": T.origin.x, "y": T.origin.y, "z": T.origin.z, "q": T.basis.get_rotation_quaternion()}; lista().append(e); var b := _cuerpo(e, T.orthonormalized()); b.linear_velocity = v; b.angular_velocity = w; _limita(); return e
func _limita() -> void: # que el piso no se llene para siempre: se van primero los productos y la chatarra más viejos
	if lista().size() <= TOPE: return
	for e in lista():
		if (e.d.has("p") or e.d.has("chat") or e.d.has("vaina") or e.d.has("cargador")) and not e.has("_ag"): borra(e); return
func borra(e: Dictionary) -> void:
	if e.get("_b"): e._b.queue_free(); e._b = null
	Sim.sacar(lista(), e); nat = nat.filter(func(o): return not is_same(o, e))
func pose(e: Dictionary) -> Transform3D: return e._b.global_transform if e.get("_b") else Transform3D(Basis(e.q), Vector3(e.x, e.y, e.z))
func cerca(p, r := .13) -> Variant: # la cosa suelta que está tocando la mano
	var m = null; var md := r
	for l in [lista(), nat]:
		for e in l:
			if e.has("_ag") or (e.d.has("box") and e.d.box == null) or absf(e.x - p.pos.x) + absf(e.z - p.pos.z) > 1.6 or (e.has("du") and g.red.agarrada(e)): continue
			var T := pose(e); var q := medida(e.d); var v: Vector3 = T.affine_inverse() * p.pos - q[0]; var d: float = (v.abs() - q[1] / 2).max(Vector3.ZERO).length() + v.length() * .02
			if d < md: md = d; m = e
	return m

# ---------- en la mano ----------
func toma(p, d: Dictionary, e = null) -> void: # p.hold pasa a ser d; si e es null, la cosa nace en la mano
	var H := mano(p); var T := H; var pega: bool = e == null or d.has("arma") or d.has("lam") or d.has("mat") or d.has("cam") or d.has("rod")
	if e != null: T = pose(e); if e.get("_b"): e._b.queue_free(); e._b = null; Sim.sacar(lista(), e); nat = nat.filter(func(o): return not is_same(o, e))
	var m := medida(d); var s := BoxShape3D.new(); s.size = (m[1] * .8).max(Vector3.ONE * .03); s.margin = 0; var off := Transform3D.IDENTITY
	if d.has("box"): off = Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, -.2, -.17)) if e == null else H.affine_inverse() * T
	elif not (d.has("arma") or d.has("lam") or d.has("mat") or d.has("cam") or d.has("rod")): off = Transform3D(Basis.IDENTITY, -m[0]) if e == null else H.affine_inverse() * T
	p.fis = {"T": T if e != null else H * off, "off": off, "s": s, "m": m[2], "c": m[0], "v": Vector3.ZERO, "w": Vector3.ZERO, "pega": pega, "b": null, "id": e.id if e != null and e.has("id") and e.has("du") else 0}
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = MANO; b.collision_mask = 0; var o := b.create_shape_owner(b); b.shape_owner_set_transform(o, Transform3D(Basis.IDENTITY, m[0])); b.shape_owner_add_shape(o, s); g.add_child(b); b.global_transform = p.fis.T; p.fis.b = b
func vacia(p) -> void: # la cosa dejó de existir (se puso en un estante, se comió…)
	if p.fis: p.fis.b.queue_free(); p.fis = null
func mano(p) -> Transform3D: return Transform3D(p.giro(), p.pos)
func suelta(p, extra := Vector3.ZERO) -> Variant: # la abre: sigue sola con la velocidad que traía
	var d: Dictionary = p.hold; var f = p.fis
	if f == null: p.hold = null; return null
	var T: Transform3D = f.T; var fz: float = g.acc.mn.fuerza(); var v: Vector3 = g.acc.mn.vel[p.i] * (1.25 if not d.has("box") else .8) * fz / (1 + f.m * .06) + extra; var w: Vector3 = f.w.limit_length(12); d.erase("_ab"); p.hold = null; g.sucio = 2; return crea(d, T, v.limit_length(16), w)
func sigue(p, dt: float) -> void: # la cosa persigue a la mano: las pesadas tardan, y contra la pared se frenan
	var f = p.fis
	if f == null: return
	var otra = g.P[1 - p.i]; var dos: bool = f.has("dos") and f.dos; var ag: float = 1.0 / (1.0 + f.m * (.10 if dos else .24)); var k: float = 1 - exp(-dt * 60 * ag); var M: Transform3D = mano(p) * f.off; var T: Transform3D = f.T; var a := T.origin
	if p.hold.has("arma"): M = g.acc.arm.pose(p, M, otra)
	elif p.hold.has("box"): var y := atan2(-g.mira.x, -g.mira.z); M = Transform3D(Basis(Vector3.UP, y).slerp(M.basis.orthonormalized(), .25), M.origin) # las cajas se llevan derechas
	var q0 := T.basis.get_rotation_quaternion(); var q1 := M.basis.get_rotation_quaternion(); var q := q0.slerp(q1, k); var d := M.origin - a
	if d.length() > 1.5: T.origin = M.origin; d = Vector3.ZERO
	else: d *= k
	if not g.acc.sitio and d.length() > .0004:
		_q.shape = f.s; _q.transform = Transform3D(Basis(q), a + Basis(q) * f.c); _q.collision_mask = PARED; _q.motion = Vector3.ZERO
		if esp().intersect_shape(_q, 1).is_empty(): _q.motion = d; var u := esp().cast_motion(_q)[0]; if u < 1: p.vibra(.12, 12); d *= u * .97
	T.origin += d; T.basis = Basis(q); f.v = f.v.lerp((T.origin - a) / maxf(dt, .001), .4); var dq := q * q0.inverse(); f.w = f.w.lerp(dq.get_axis() * wrapf(dq.get_angle(), -PI, PI) / maxf(dt, .001), .4) if absf(dq.w) < .99999 else f.w * .7; f.T = T; f.b.global_transform = T

# ---------- por cuadro ----------
func cuadro(dt: float) -> void:
	if sucia: local()
	var R: Transform3D = g.rig.global_transform
	if not R.is_equal_approx(_rig): # caminar o girar con la palanca lleva las cosas con uno, sin sacudirlas
		var D := R * _rig.affine_inverse()
		for p in g.P:
			if p.fis: p.fis.T = D * p.fis.T
		_rig = R
	for p in g.P: sigue(p, dt)
	if g.acc.sitio: return
	var yo: int = g.red.yo; var c: Vector3 = g.cabeza
	for e in lista().duplicate():
		if e.d.has("box") and e.d.box == null: continue # la caja todavía no llegó por la red
		var b: RigidBody3D = e.get("_b"); var lejos := absf(e.x - c.x) + absf(e.z - c.z) > 45
		if b == null:
			if not lejos: b = _cuerpo(e, pose(e), true)
			else: continue
		elif lejos: b.queue_free(); e._b = null; continue
		var mia: bool = e.get("du", 0) == yo or not g.red.hay()
		if b.freeze == mia: b.freeze = not mia
		if mia:
			if b.sleeping: _quieta(e, dt); continue
			e._v = b.linear_velocity; var T := b.global_transform; e.x = T.origin.x; e.y = T.origin.y; e.z = T.origin.z; e.q = T.basis.get_rotation_quaternion(); e._q = 0.0
			if e.y < pies - 40 or (e.d.has("vaina") and e.get("_e", 0.0) > 5): borra(e)
			e._e = e.get("_e", 0.0) + dt
		else: b.global_transform = b.global_transform.interpolate_with(Transform3D(Basis(e.q), Vector3(e.x, e.y, e.z)), 1 - exp(-dt * 14))
	_tn -= dt
	if _tn <= 0: _tn = .4; _naturales(c)
	for e in nat:
		if e._b and not e._b.sleeping: var o: Vector3 = e._b.global_position; e.x = o.x; e.y = o.y; e.z = o.z; e._v = e._b.linear_velocity
func _quieta(e: Dictionary, dt: float) -> void: # lo que quedó tirado en el súper vuelve a la mercadería
	e._q = e.get("_q", 0.0) + dt; var s = g.sim
	if e.d.has("box") and e._q > .15 and s.region(Sim.cel(e.x, e.z)) > 0 and s.walk(e.x, e.z) and e.y < 1.7:
		var b: Dictionary = e.d.box; b.at = "f"; b.x = e.x; b.z = e.z; b.y = maxf(0, e.y - .0); b.r = Basis(e.q).get_euler().y; borra(e)
		if not s.S.boxes.has(b): s.S.boxes.append(b)
		s.settle(); s.emit("boxes"); g.sucio = 2; sucia = true
	elif e.d.has("p") and e._q > 14 and s.region(Sim.cel(e.x, e.z)) in [1, 2] and e.y < 2.2: g.acc.mn._repone(e.d.p, Vector3(e.x, 0, e.z), e.d.get("n", 1)); borra(e)
	elif (e.d.has("vaina") or e.d.has("cargador")) and e._q > 6: borra(e)
func _naturales(c: Vector3) -> void: # el botín de la ciudad está ahí, quieto, hasta que alguien lo toca
	var tom: Dictionary = g.sim.pa.X.ciu.tom; var hay := {}
	for e in nat.duplicate():
		if tom.has(e.id) or Vector2(e.x - c.x, e.z - c.z).length() > 17: e._b.queue_free(); nat = nat.filter(func(o): return not is_same(o, e))
		else: hay[e.id] = 1
	if g.acc.sitio: return
	for v in g.ciu.M:
		for q in g.ciu.M[v].botin:
			if hay.has(q.id) or tom.has(q.id) or absf(q.p.y - pies) > 3 or Vector2(q.p.x - c.x, q.p.z - c.z).length() > 13 or (q.d.has("mis") and not g.acc.busca_mision(q.d)): continue
			var e := {"id": q.id, "d": q.d.duplicate(true), "x": q.p.x, "y": q.p.y, "z": q.p.z}; _cuerpo(e, Transform3D(Basis(Vector3.UP, hash(q.id) % 628 / 100.0), q.p - medida(q.d)[0]), false); nat.append(e)
func dibuja_todo(D: Dictionary) -> void:
	var c: Vector3 = g.cabeza
	for l in [lista(), nat] if g.acc.sitio == null else []:
		for e in l:
			if e.d.has("box") and e.d.box == null: continue
			if absf(e.x - c.x) + absf(e.z - c.z) < 26 and absf(e.y - pies) < 4.5: dibuja(e.d, pose(e), D)
	for p in g.P:
		if p.fis and p.hold: dibuja(p.hold, p.fis.T, D)
func limpia() -> void: # se cambió de partida
	for e in nat: e._b.queue_free()
	nat = []; sucia = true; valida = Vector3.INF
