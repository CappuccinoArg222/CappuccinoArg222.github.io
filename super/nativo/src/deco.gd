extends RefCounted
## Decorar: pintar paredes y piso con rodillo, sacar fotos, y colgar fotos y carteles que se escriben con la mano.
const COLORES := ["#b8432b", "#d99a2b", "#e6d9a8", "#5f8a3c", "#2f7f78", "#2f5f9a", "#7a3f7f", "#d9789a", "#efece0", "#26241f"]
const PX := 50.0; const ANCHO := 1024; const ALTO := 128; const PISO := 512 # paredes: 3 filas (oeste, fondo, este) de 20 m × 3,2 m
var g; var acc; var pared: Image; var piso: Image; var tp: ImageTexture; var tf: ImageTexture; var sucio := 0.0; var toca := false; var casa := Node3D.new(); var arriba := Node3D.new(); var nodos := []; var ult := {}; var vp := SubViewport.new(); var ojo := Camera3D.new(); var flash := 0.0; var ocupado := false
func _init(main, a) -> void:
	g = main; acc = a; g.add_child(casa); g.add_child(arriba); vp.size = Vector2i(512, 384); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.msaa_3d = Viewport.MSAA_2X; g.add_child(vp); vp.add_child(ojo); ojo.fov = 62; ojo.far = 130; ojo.near = .08
func X() -> Dictionary: return acc.pa.X
func _abre(b: Variant, w: int, h: int) -> Image:
	var i := Image.new()
	if b is PackedByteArray and i.load_png_from_buffer(b) == OK and i.get_width() == w and i.get_height() == h: i.convert(Image.FORMAT_RGBA8); return i
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
func cargar() -> void: # al abrir una partida
	var p = X().pint; pared = _abre(p.w if p else null, ANCHO, ALTO * 3); piso = _abre(p.f if p else null, PISO, PISO); tp = ImageTexture.create_from_image(pared); tf = ImageTexture.create_from_image(piso); RenderingServer.global_shader_parameter_set("pintura", tp); RenderingServer.global_shader_parameter_set("pintura_piso", tf); colgar()

# ---------- cuadros ----------
func colgar() -> void:
	for n in nodos: n.o.queue_free()
	nodos = []
	for q in X().cuad:
		if q.has("p"): _nodo(q)
func _imagen(q: Dictionary) -> Image:
	var i := Image.new(); var b: PackedByteArray = q.img
	if b.size() < 4 or (i.load_png_from_buffer(b) if b[0] == 0x89 else i.load_jpg_from_buffer(b)) != OK: i = Image.create_empty(64, 32, false, Image.FORMAT_RGBA8); i.fill(Color("#efe6d0"))
	i.convert(Image.FORMAT_RGBA8); return i
func _nodo(q: Dictionary) -> void:
	var o := Node3D.new(); (arriba if q.ref else casa).add_child(o); o.transform = Transform3D(Basis(Vector3.UP, q.a), Vector3(q.p[0], q.p[1], q.p[2])); var c := BoxMesh.new(); c.size = Vector3(q.w + .05, q.h + .05, .02); var m: MeshInstance3D = g.mundo.pieza(c, g.mundo.mat("guante"), o); m.position.z = .01; var im := _imagen(q); var t := ImageTexture.create_from_image(im); var e: MeshInstance3D = g.mundo.pieza(g.mundo.cuad, g.mundo.mat("cartel", {"t": t}, 4), o); e.position.z = .023; e.scale = Vector3(q.w, q.h, 1); nodos.append({"q": q, "o": o, "i": im, "t": t})
func devuelve(q: Dictionary) -> void: # sin colgar: queda en la lista de la tableta
	if not X().cuad.any(func(c): return is_same(c, q)): X().cuad.append(q)
func _plano() -> Array: # paredes donde se puede pintar o colgar: [eje, valor, giro, fila de pintura]
	if acc.sitio: return [[0, .1, PI / 2, -1], [0, 8.9, -PI / 2, -1], [2, -2.9, 0.0, -1], [2, 2.9, PI, -1]]
	var d: Vector2i = g.sim.dim(); return [[0, .06, PI / 2, 0], [2, -d.y + .06, 0.0, 1], [0, d.x - .06, -PI / 2, 2]]
func pega(o: Vector3, d: Vector3, maxi_ := 5.0) -> Variant: # dónde toca una pared: {p, a, fila}
	var mejor = null; var bt := maxi_
	for w in _plano():
		var n := Vector3(sin(w[2]), 0, cos(w[2])); var dn := d.dot(n)
		if dn > -.05: continue
		var t: float = (w[1] - o[w[0]]) / d[w[0]]
		if t < -.1 or t >= bt: continue
		var p := o + d * t
		if p.y > .1 and p.y < 3.1: bt = t; mejor = {"p": p, "a": w[2], "fila": w[3], "t": maxf(t, 0.0)}
	return mejor

# ---------- a qué se apunta con algo de decorar en la mano, o a un cartel para escribirlo ----------
func aca() -> bool: return acc.sitio == null or acc.sitio.k == "refugio"
func apunta(p, H) -> void:
	if not aca(): return
	if H == null:
		if acc.hay_pelea(): return
		for n in nodos:
			if n.q.ref != (acc.sitio != null) or n.q.t != "cartel": continue
			var i: Transform3D = n.o.global_transform.affine_inverse(); var a: Vector3 = i * g._o; var v: Vector3 = i.basis * g._d
			if v.z > -.05 or a.z < 0: continue
			var t := -a.z / v.z; var q := a + v * t
			if t < 2.5 and absf(q.x) < n.q.w / 2 and absf(q.y) < n.q.h / 2: g._fija(t, {"k": "pizarra", "n": n, "u": Vector2(q.x / n.q.w + .5, .5 - q.y / n.q.h)})
		return
	if H.has("rod") or H.has("cua"):
		var h = pega(g._o, g._d)
		if h != null: g._fija(h.t, {"k": "pared", "a": h.a, "fila": h.fila})
		elif H.has("rod") and not acc.sitio and g._d.y < -.1:
			var t: float = -g._o.y / g._d.y
			var q: Vector3 = g._o + g._d * t
			if t < 5 and g.sim.region(g.Sim.cel(q.x, q.z)) == 1: g._fija(t, {"k": "pared", "fila": 3, "a": 0.0})
func describe(p, T: Dictionary) -> String:
	if T.k == "pizarra": return ""
	if p.hold and p.hold.has("cua"): return "Colgar acá"
	return "Mantené para pintar"
func actuar(p, T: Dictionary) -> void:
	if T.k == "pared" and p.hold and p.hold.has("cua"): cuelga(p, T)
func cuelga(p, T: Dictionary) -> void:
	var q: Dictionary = p.hold.cua; var r: Vector3 = T.p; q.p = [r.x, clampf(r.y, .5, 2.7), r.z]; q.a = T.a; q.ref = acc.sitio != null; devuelve(q); p.hold = null; _nodo(q); g.snd.suena("put"); g.toast("Escribilo apretando y moviendo la mano" if q.t == "cartel" else "Colgada"); g.sim.stat("cuadros")
func sostiene(p, T: Dictionary, _dt: float) -> void:
	if T.k == "pizarra": _raya(T.n, T.u, p.i)
	elif T.k == "pared" and p.hold and p.hold.has("rod") and T.fila >= 0: _pinta(T, p)
func suelta(i: int) -> void: ult.erase(i)
func _raya(n: Dictionary, u: Vector2, i: int) -> void:
	var a := Vector2(u.x * n.i.get_width(), u.y * n.i.get_height()); var b: Vector2 = ult[i][1] if ult.has(i) and is_same(ult[i][0], n) else a; ult[i] = [n, a]; var c := Color("#1d1512"); var L := maxi(1, ceili(a.distance_to(b) / 2))
	for k in L + 1: var q := b.lerp(a, k / float(L)); n.i.fill_rect(Rect2i(int(q.x) - 3, int(q.y) - 3, 7, 7).intersection(Rect2i(Vector2i.ZERO, n.i.get_size())), c)
	n.t.update(n.i); n.sucio = 1
func _pinta(T: Dictionary, p) -> void:
	var c := Color(COLORES[p.hold.rod]) if p.hold.rod < COLORES.size() else Color(0, 0, 0, 0); var im := piso if T.fila == 3 else pared; var r: Vector3 = T.p; var v: Vector2; var lim := Rect2i(0, 0, PISO, PISO)
	if T.fila == 3: v = Vector2(r.x, -r.z) * PISO / 20.48
	else: v = Vector2((r.x if T.fila == 1 else -r.z) * PX, (3.2 - r.y) / 3.2 * ALTO + T.fila * ALTO); lim = Rect2i(0, T.fila * ALTO, ANCHO, ALTO)
	var R := 6 if T.fila == 3 else 11
	for y in range(-R, R + 1): im.fill_rect(Rect2i(int(v.x) - (R - absi(y) / 4), int(v.y) + y, 2 * (R - absi(y) / 4), 1).intersection(lim), c)
	toca = true; sucio = maxf(sucio, .01)
	if int(g.t / .25) != p.limpio: p.limpio = int(g.t / .25); p.vibra(.15, 20); g.snd.suena("rodillo")

# ---------- cámara ----------
func foto(p) -> void:
	if ocupado: return
	ocupado = true
	ojo.global_transform = Transform3D(Basis.looking_at(p.d, Vector3.UP if absf(p.d.y) < .98 else Vector3.RIGHT), p.pos + p.d * .08)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	g.snd.suena("foto")
	p.vibra(1, 60)
	flash = 1.0
	for i in 3: await g.get_tree().process_frame
	var im: Image = vp.get_texture().get_image(); ocupado = false
	if im == null: return
	im.convert(Image.FORMAT_RGB8); var b := im.save_jpg_to_buffer(.82)
	if b.is_empty(): im.resize(256, 192); b = im.save_png_to_buffer()
	var q := {"t": "foto", "img": b, "w": .56, "h": .42, "ref": false, "a": 0.0, "d": g.sim.S.day}
	while X().cuad.filter(func(c): return c.t == "foto").size() >= 12: # la más vieja sin colgar deja lugar
		var v: Array = X().cuad.filter(func(c): return c.t == "foto" and not c.has("p")); var fuera: Dictionary = v[0] if v.size() else X().cuad.filter(func(c): return c.t == "foto")[0]; g.Sim.sacar(X().cuad, fuera); colgar()
	devuelve(q); g.sim.stat("fotos"); var o = g.P[1 - p.i]
	if o.on and o.hold == null and o.arma == "": o.hold = {"cua": q}
	g.toast("Foto lista: colgala apuntando a una pared")
func cartel_nuevo() -> Dictionary: var i := Image.create_empty(512, 256, false, Image.FORMAT_RGBA8); i.fill(Color("#efe0b4")); return {"t": "cartel", "img": i.save_png_to_buffer(), "w": 1.1, "h": .55, "ref": false, "a": 0.0, "d": g.sim.S.day}
func saca(q: Dictionary) -> void: q.erase("p"); colgar()
func tira(q: Dictionary) -> void: g.Sim.sacar(X().cuad, q); colgar()

func cuadro(dt: float) -> void:
	casa.visible = acc.sitio == null; arriba.visible = acc.sitio != null and acc.sitio.k == "refugio"; flash = maxf(0, flash - dt * 5)
	if toca: toca = false; tp.update(pared); tf.update(piso)
	if sucio > 0: # se guarda un rato después de la última pincelada
		sucio += dt
		if sucio > 3: sucio = 0; X().pint = {"w": pared.save_png_to_buffer(), "f": piso.save_png_to_buffer()}
	for n in nodos:
		if n.has("sucio"): n.sucio += dt
		if n.get("sucio", 0.0) > 2: n.erase("sucio"); n.q.img = n.i.save_png_to_buffer()
	for p in g.P:
		if p.hold == null: continue
		var b: Basis = p.giro()
		if p.hold.has("cam"): g.mundo.cosa("obj.camara", Transform3D(Basis.looking_at(-p.d, Vector3.UP if absf(p.d.y) < .98 else Vector3.RIGHT).scaled(Vector3.ONE * 1.15), p.pos))
		elif p.hold.has("rod"): var c := Color(COLORES[p.hold.rod]).srgb_to_linear() if p.hold.rod < COLORES.size() else Color(.8, .78, .7); g.mundo.cosa("rodillo", Transform3D(Basis.looking_at(p.d, Vector3.UP if absf(p.d.y) < .98 else Vector3.RIGHT), p.pos)); g.mundo.cosa("rodillo_tela", Transform3D(Basis.looking_at(p.d, Vector3.UP if absf(p.d.y) < .98 else Vector3.RIGHT), p.pos), c.r, c.g, c.b)
		elif p.hold.has("cua"): g.mundo.cosa("cuadro", Transform3D(b.scaled(Vector3(p.hold.cua.w, p.hold.cua.h, 1) * .45), p.pos + b.y * .08))
