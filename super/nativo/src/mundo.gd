extends Node3D
## Todo lo que se ve: local, calle, muebles, productos, personas y efectos. Port de super/src/gfx.js y mundo.js.
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
const Lote := preload("res://src/lote.gd")
const Gente := preload("res://src/gente.gd")
const HI := 3.2
var mallas := {}; var tex := {}; var mats := {}; var t := 0.0; var gente: Gente; var cerca := {}; var lejos := {}; var dyn := {}; var muebles := {}; var vidrios := {}
var tags: Lote; var suciedad: Lote; var contacto: Lote; var lamp: Lote; var foco: Lote; var torreta: Lote; var rayoL: Lote; var chispaL: Lote; var cuervo: Lote; var mula: Lote; var pata: Lote
var cascara: Node3D; var pisoM: MeshInstance3D; var puertas := []; var abierto := []; var camion: MeshInstance3D; var nave: Node3D; var haz: Node3D; var ventilador: MeshInstance3D; var neon: ShaderMaterial; var hojas := []; var globos := []
var rayos := []; var chispas := []; var vuelos := []; var dk := 0.0; var fuera := 9.0; var tormenta := 0.0; var alarma := 0.0; var destello := 0.0; var trueno := 0.0; var inNeon := []; var cuad: ArrayMesh; var suelo: ArrayMesh; var fuente: FontFile

static func rnd(s: float) -> float: var x := sin(s * 127.1) * 43758.5453; return x - floorf(x)
static func pos(x: float, y: float, z: float, ry := 0.0, sx := 1.0, sy := 1.0, sz := 1.0) -> Transform3D:
	var c := cos(ry); var s := sin(ry); return Transform3D(Vector3(c * sx, 0, -s * sx), Vector3(0, sy, 0), Vector3(s * sz, 0, c * sz), Vector3(x, y, z))
static func leer(p: String) -> Array: # [cabecera, datos]
	var f := FileAccess.get_file_as_bytes("res://datos/%s.dat" % p); var r := f.slice(4).decompress(f.decode_u32(0), FileAccess.COMPRESSION_ZSTD); var n := r.decode_u32(0)
	return [Datos.ent(JSON.parse_string(r.slice(4, 4 + n).get_string_from_utf8())), r.slice(4 + n)]
static func malla(e: Dictionary, d: PackedByteArray) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not e.n: return m
	var a := []; a.resize(Mesh.ARRAY_MAX); var parte := func(c: String) -> PackedByteArray: return d.slice(e[c][0], e[c][0] + e[c][1])
	a[Mesh.ARRAY_VERTEX] = parte.call("pos").to_vector3_array(); a[Mesh.ARRAY_CUSTOM0] = parte.call("col").to_float32_array(); a[Mesh.ARRAY_INDEX] = parte.call("idx").to_int32_array()
	if e.uv[1]: a[Mesh.ARRAY_TEX_UV] = parte.call("uv").to_vector2_array()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
static func cuadro(p: Array, uv: Array) -> ArrayMesh: # cuatro puntos en sentido antihorario visto de frente
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array(p); a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(uv); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2]); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func mat(sh: String, p := {}, orden := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % sh); m.render_priority = orden
	for k in p: m.set_shader_parameter(k, p[k])
	return m
func pieza(m: Mesh, mt: Material, padre: Node = self) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mt; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; padre.add_child(o); return o
func textura(nombre: String) -> ImageTexture:
	var v: Variant = tex[nombre]
	if v is PackedByteArray: var i := Image.new(); i.load_png_from_buffer(v); i.generate_mipmaps(); v = ImageTexture.create_from_image(i); tex[nombre] = v
	return v

# ---------- carga por pasos, para que el visor nunca quede congelado ----------
func cargar(paso: Callable) -> void:
	await paso.call("Buscando las cajas de herramientas…"); var a := leer("texturas")
	for k in a[0]: tex[k] = a[1].slice(a[0][k][0], a[0][k][0] + a[0][k][1])
	RenderingServer.global_shader_parameter_set("mugre", textura("mugre")); await paso.call("Pegando las etiquetas…"); textura("atlas")
	await paso.call("Armando góndolas oxidadas…"); a = leer("mallas")
	for k in a[0]: mallas[k] = malla(a[0][k], a[1])
	await paso.call("Levantando la calle…")
	cuad = cuadro([Vector3(-.5, -.5, 0), Vector3(.5, -.5, 0), Vector3(.5, .5, 0), Vector3(-.5, .5, 0)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]); suelo = cuadro([Vector3(-.5, 0, .5), Vector3(.5, 0, .5), Vector3(.5, 0, -.5), Vector3(-.5, 0, -.5)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	mats = {"solido": mat("solido"), "movil": mat("movil"), "vidrio": mat("vidrio", {}, 5), "brillo": mat("brillo"), "producto": mat("producto", {"atlas": textura("atlas"), "colores": textura("colores")}), "gente": mat("gente"), "pared": mat("solido")}
	for k in mallas:
		if k.begins_with("forma."): var n: String = k.substr(6); cerca[n] = Lote.new(self, mallas[k], mats.producto); lejos[n] = Lote.new(self, mallas["lejos." + n], mats.producto); dyn[n] = Lote.new(self, mallas[k], mats.producto)
		elif k.begins_with("mueble."): muebles[k.substr(7)] = Lote.new(self, mallas[k], mats.solido)
		elif k.begins_with("vidrio."): vidrios[k.substr(7)] = Lote.new(self, mallas[k], mats.vidrio)
	tags = Lote.new(self, cuad, mat("etiqueta")); suciedad = Lote.new(self, suelo, mat("calco", {"t": textura("mancha")}, 2)); contacto = Lote.new(self, suelo, mat("calco", {"t": textura("sombra2"), "fuerza": .55}, 1))
	gente = Gente.new(self, mallas, mats.gente, mat("calco", {"t": textura("sombra")}, 3), suelo)
	lamp = Lote.new(self, mallas.lampara, mat("lampara")); foco = Lote.new(self, mallas.foco, mat("lampara", {"foco": 1.0})); torreta = Lote.new(self, mallas.torreta, mats.solido); rayoL = Lote.new(self, mallas.rayo, mats.brillo); chispaL = Lote.new(self, mallas.chispa, mats.brillo); cuervo = Lote.new(self, mallas.cuervo, mats.brillo); mula = Lote.new(self, mallas.mula, mats.movil); pata = Lote.new(self, mallas.pata, mats.movil)
	pieza(mallas.calle, mats.solido); pieza(mallas.noche, mat("noche")); pieza(mallas.charcos, mat("charco", {}, 1)); camion = pieza(mallas.camion, mats.movil); camion.visible = false; nave = Node3D.new(); add_child(nave); pieza(mallas.nave, mats.movil, nave); haz = pieza(mallas.haz, mat("haz", {"foco": 1.0}, 9), nave); haz.position = Vector3(.8, -2.3, 0)
	for e in Datos.X.carteles:
		var m := cartel(e, self)
		if e.glow: hojas.append(m)
	for i in 2:
		var e: Dictionary = Datos.X.abierto[i].merged({"glow": 1}); var o := Node3D.new(); add_child(o); abierto.append(o); cartel(e, o); var b: MeshInstance3D = o.get_child(0).duplicate(); o.add_child(b); b.transform = Transform3D(Basis(Vector3.UP, PI) * b.transform.basis, b.position - Vector3(0, 0, .02))
	for i in 2: var o := Node3D.new(); add_child(o); o.position = Vector3(4, 0, .05); pieza(mallas["puerta%d" % i], mats.movil, o); pieza(mallas["puertav%d" % i], mats.vidrio, o); puertas.append(o)
	ventilador = pieza(mallas.ventilador, mats.movil); cascara = Node3D.new(); add_child(cascara); await paso.call("Encendiendo el cielo…"); _cielo()
	fuente = Datos.fuente("lexend-latin-700-normal")
	for i in 9: var l := Label3D.new(); l.font = fuente; l.font_size = 40; l.pixel_size = .0021; l.outline_size = 16; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.shaded = false; l.modulate = Color("#f2e3bd"); l.render_priority = 12; l.outline_render_priority = 11; l.visible = false; add_child(l); globos.append(l)
func cartel(e: Dictionary, padre: Node) -> MeshInstance3D:
	var m: Array = e.m; var o := pieza(cuad, mat("cartel", {"t": textura(e.tex), "brilla": float(e.glow)}, 4), padre); o.transform = Transform3D(Vector3(m[0], m[1], m[2]) * e.w, Vector3(m[4], m[5], m[6]) * e.h, Vector3(m[8], m[9], m[10]), Vector3(m[12], m[13], m[14])); return o
func _cielo() -> void:
	var s := SphereMesh.new(); s.radius = 110; s.height = 220; s.radial_segments = 24; s.rings = 12; pieza(s, mat("cielo", {}, -10))
	for i in 2:
		var r: float = [78.0, 58.0][i]; var h: float = [26.0, 17.0][i]; var P := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
		for k in 49:
			var a := k / 48.0 * TAU; P.append_array([Vector3(sin(a) * r, h / 2, cos(a) * r), Vector3(sin(a) * r, -h / 2, cos(a) * r)]); U.append_array([Vector2(k / 48.0, 0), Vector2(k / 48.0, 1)])
			if k < 48: var q := k * 2; I.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); pieza(m, mat("ciudad", {"t": textura("ciudad%d" % i), "lejos": [.62, .38][i]}, -8 + i)).position = Vector3(8, h / 2 - 2, 0)
	var f := Lote.new(self, cuadro([Vector3(-.5, 0, 0), Vector3(.5, 0, 0), Vector3(.5, 1, 0), Vector3(-.5, 1, 0)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]), mat("fuego", {}, 11)); f.begin()
	for e in Datos.X.fuegos: f.push(Transform3D(Basis.IDENTITY, Vector3(e[0], e[1], e[2])), 1, 1, 1, e[3], e[4], e[5], fposmod(e[0], 10))
	f.end(); var a := []; a.resize(Mesh.ARRAY_MAX); var P := PackedVector3Array()
	for i in 420: P.append(Vector3(rnd(i * 5.1), rnd(i * 5.1 + 1.7), rnd(i * 5.1 + 3.4)) * 14)
	a[Mesh.ARRAY_VERTEX] = P; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a); m.custom_aabb = Lote.VACIO; pieza(m, mat("ceniza", {}, 12)).name = "Ceniza"

# ---------- edificio: se rehace al ampliar o pintar ----------
func construir(sim: Sim) -> void:
	for c in cascara.get_children(): c.queue_free()
	var S := sim.S; var q := sim.dim(); var a := leer("local_%d_%d" % [S.exp, S.dep]); var e: Dictionary = a[0]
	mats.pared.set_shader_parameter("pared", _v3(Color(Datos.WALLS[S.wall][1]).srgb_to_linear())); pieza(malla(e.b, a[1]), mats.pared, cascara); pieza(malla(e.v, a[1]), mats.vidrio, cascara); pieza(malla(e.l, a[1]), mats.brillo, cascara)
	neon = null
	for c in e.carteles:
		var o := cartel(c, cascara)
		if c.neon: neon = o.material_override
	var p := pieza(suelo, mat("piso", {"piso": textura("piso%d" % S.floor)}), cascara); p.transform = Transform3D(Basis.from_scale(Vector3(q.x, 1, q.y)), Vector3(q.x / 2.0, 0, -q.y / 2.0))
	inNeon = e.inNeon; ventilador.position = Vector3(e.fan[0], e.fan[1], e.fan[2]); lamp.begin(); foco.begin()
	for l in e.lamps: var x := Transform3D(Basis.IDENTITY, Vector3(l[0], HI - .05, l[1])); lamp.push(x); foco.push(x)
	lamp.end(); foco.end(); var P := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for h in e.haces: P.append(Vector3(h[0], h[1], h[2])); U.append(Vector2(h[3], 0))
	for i in range(0, P.size(), 4): I.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var z := []; z.resize(Mesh.ARRAY_MAX); z[Mesh.ARRAY_VERTEX] = P; z[Mesh.ARRAY_TEX_UV] = U; z[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, z); pieza(m, mat("haz", {}, 10), cascara)
static func _v3(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)

# ---------- muebles y sus sombras ----------
func acomodar(sim: Sim) -> void:
	for k in muebles: muebles[k].begin()
	for k in vidrios: vidrios[k].begin()
	contacto.begin()
	for f in sim.S.furn:
		f._ch = {}
		if f.get("_hide"): continue
		var x := pos(f.x, 0, f.z, f.r * PI / 2); muebles[f.k].push(x); var d: Dictionary = Datos.FURN[f.k]; contacto.push(pos(f.x, .006, f.z, f.r * PI / 2, d.w * .5 * 1.68, 1, d.d * .5 * 1.68))
		if vidrios.has(f.k): vidrios[f.k].push(x)
	for k in muebles: muebles[k].end()
	for k in vidrios: vidrios[k].end()
	contacto.end()

# ---------- productos quietos: góndolas, cajas en piso y estanterías ----------
func _espacio(f: Dictionary, k: int, id: String) -> PackedFloat32Array: # todas las unidades que entran, una atrás de otra; se guarda armado
	var c = f._ch.get(k)
	if c and c[0] == id: return c[1]
	var p: Dictionary = Datos.BY[id]; var s: Dictionary = Datos.FURN[f.k].slots[k]; var L := Datos.layout(p, s); var sg: float = s.get("f", 1); var fr: bool = p.keep == "fresco"; var b := PackedFloat32Array()
	for i in L[3]:
		var z: int = i / (L[0] * L[1]); var r: int = i % (L[0] * L[1]); var x: int = r % L[0]; var y: int = r / L[0]; var q := Sim.rot(f, s.x + (x - (L[0] - 1) / 2.0) * (s.w / L[0]) * sg, s.z + sg * (s.d / 2.0 - (z + .5) * s.d / L[2])); var o: float = 1 - z / float(L[2]) * .32
		b.append_array(Lote.fila(pos(q.x, s.y + y * p.h * (.8 if fr else 1.0), q.y, f.r * PI / 2 + (PI if sg < 0 else 0.0) + (rnd(i + k) * 1.5 - .7 if fr else 0.0), p.w, p.h, p.d), o, o, o, p.i))
	f._ch[k] = [id, b]; return b
func productos(sim: Sim, ojo: Vector3, mira: Vector3) -> void:
	for k in cerca: cerca[k].begin(); lejos[k].begin()
	tags.begin()
	for f in sim.S.furn:
		if f.get("_hide"): continue
		var d: Dictionary = Datos.FURN[f.k]; var dx: float = f.x - ojo.x; var dz: float = f.z - ojo.z; var far := sqrt(dx * dx + dz * dz)
		if not d.has("slots") or (far > 2.6 and (dx * mira.x + dz * mira.z) / far < -.6): continue
		for k in d.slots.size():
			var s: Dictionary = f.slots[k]
			if s.p == "": continue
			var q: Dictionary = d.slots[k]; var sg: float = q.get("f", 1); var p: Dictionary = Datos.BY[s.p]; var a: float = f.r * PI / 2 + (PI if sg < 0 else 0.0)
			if -dx * sin(a) - dz * cos(a) <= -.3 and (d.d == 1 or f.k == "doble"): continue
			var L := Datos.layout(p, q); var n := mini(s.n, (1 if far > 7 else (2 if far > 3.4 else 9)) * L[0] * L[1])
			if n: (lejos if far > 3.4 else cerca)[p.shape].buf.append_array(_espacio(f, k, s.p).slice(0, n * 20))
			if far < 9:
				var low: bool = d.d == 2 and f.k != "doble"; var fz: bool = f.k == "freezer"; var v := Sim.rot(f, q.x, ((.503 if q.z > 0 else -.503) * sg if fz else q.z + .24) if low else (.262 if f.k == "heladera" else sg * (.48 if f.k == "doble" else .235)))
				tags.push(pos(v.x, (.72 if fz else q.y + .03) if low else q.y - .018, v.y, a + PI if fz and q.z < 0 else a, .3 if low else .19, .13 if low else .085), 1, 1.0 if s.n else .55, 1.0 if s.n else .5, p.i)
	for b in sim.S.boxes:
		if b.at == "f": caja(cerca, b, pos(b.x, b.y, b.z, b.get("r", 0.0) + b.id % 5 * .02 - .04, .52, .32, .4))
		elif b.at == "r":
			var f = sim.furn(b.f)
			if f: var q := Sim.rot(f, -.62 + b.i % 3 * .62, 0); caja(cerca, b, pos(q.x, .135 + (int(b.i) / 3) * .62, q.y, f.r * PI / 2, .52, .32, .4))
	for k in cerca: cerca[k].end(); lejos[k].end()
	tags.end()
func caja(B: Dictionary, b: Dictionary, m: Transform3D, abre := false) -> void:
	var p: Dictionary = Datos.BY[b.p]; B["abierta" if abre else "cerrada"].push(m, 1, 1, 1, p.i)
	if abre:
		var k := minf(1, minf(.2 / p.w, minf(.3 / p.h, .16 / p.d)))
		for i in mini(b.n, 8): B[p.shape].push(m * pos((i % 4 - 1.5) * .23, .35 if b.n > 8 else .1, -.22 if i > 3 else .22, 0, p.w * k * .62 / .52, p.h * k / .32 * .9, p.d * k * .9 / .4), .9, .9, .9, p.i)
static func cinta(r: Dictionary, i: int, listo: bool) -> Vector3: # lugar de cada producto en la cinta o ya embolsado
	if Datos.FURN[r.k].has("auto"): var q := Sim.rot(r, .15 + (i % 4) * .08 if listo else -.4 + (i % 3) * .1, -.15 + (i % 3) * .1); return Vector3(q.x, .9, q.y)
	var q := Sim.rot(r, .5 + (i % 4) * .14 if listo else -.03 - (i % 6) * .165, (i / 4) % 3 * .15 if listo else .02 + (i / 6) % 3 * .14); return Vector3(q.x, .885 + (i / 18) * .1, q.y)

# ---------- efectos ----------
func rayo(a: Vector3, b: Vector3, c := Color(1, .55, .15)) -> void: rayos.append({"a": a, "b": b, "t": 0.0, "d": maxf(.04, a.distance_to(b) / 26), "c": c})
func chispazo(p: Vector3, n := 14, c := Color(1, .6, .2), v := 2.6) -> void:
	for i in n:
		if chispas.size() < 120: chispas.append([p, Vector3((randf() - .5) * v, randf() * v, (randf() - .5) * v), .35 + randf() * .5, c])

# ---------- por cuadro ----------
func cuadrar(sim: Sim, dt: float, ojo: Vector3, mira: Vector3, manos: Callable) -> void:
	t += dt; var S := sim.S
	for k in dyn: dyn[k].begin()
	for r in sim.regs():
		var its: Array = r.get("_items", [])
		for i in its.size():
			var q: Dictionary = its[i]
			if q.held or q.fly: continue
			var p: Dictionary = Datos.BY[q.p]; var o := cinta(r, i, q.ok); var k := minf(1, .15 / maxf(p.w, p.d)); dyn[p.shape].push(pos(o.x, o.y, o.z, r.r * PI / 2 + PI, p.w * k, p.h * k, p.d * k), 1, 1, 1, p.i)
	for f in vuelos.duplicate():
		f.t += dt / f.d
		if f.t >= 1: Sim.sacar(vuelos, f); f.fin.call(); continue
		var e: float = f.t * f.t * (3 - 2 * f.t); var p: Dictionary = f.p; var o: Vector3 = f.a.lerp(f.b, e); dyn[p.shape].push(pos(o.x, o.y + sin(e * PI) * .13, o.z, f.r + e * 3, p.w * f.s, p.h * f.s, p.d * f.s), 1, 1, 1, p.i)
	manos.call(dyn)
	for s in S.staff:
		if s.get("_b") and s.has("_g"): var a: float = s._g.a; caja(dyn, s._b, pos(s._g.x + sin(a) * .36, .95, s._g.z + cos(a) * .36, a, .52, .32, .4), true)
	for k in dyn: dyn[k].end()
	gente.cuadrar(sim, dt, ojo, mira); var gi := 0
	for c in sim.cust:
		if c.say and gi < 9 and Vector2(c.x - ojo.x, c.z - ojo.z).length() < 11:
			var g: Label3D = globos[gi]; gi += 1; g.text = c.say; g.position = Vector3(c._g.x, c._g.h + .22, c._g.z) if c.has("_g") else Vector3(c.x, 1.9, c.z); g.outline_modulate = Color("#8f3320") if ["caro", "No hay", "voy", "demora"].any(func(w): return w in c.say) else Color("#2b2a22"); g.modulate.a = minf(1, c.sayT * 2); g.visible = true
	while gi < 9: globos[gi].visible = false; gi += 1
	suciedad.begin()
	for d in S.dirt: var s: float = .35 + d.s * .5; suciedad.push(pos(d.x, .008, d.z, d.id, s, 1, s))
	suciedad.end(); var hay := absf(ojo.x - 4) < 1.8 and absf(ojo.z) < 1.9
	for l in [sim.cust, S.staff, sim.foes]:
		for c in l:
			if absf(c.x - 4) < 1.6 and absf(c.z) < 1.7: hay = true
	dk = lerpf(dk, 1.0 if hay else 0.0, 1 - exp(-dt * 6)); puertas[0].position.x = 4 - .49 - dk * .9; puertas[1].position.x = 4 + .49 + dk * .9
	camion.visible = S.truck.size() > 0 or fuera < 6
	if S.truck.size(): fuera = 0; camion.position = Vector3(8 - pow(maxf(0, S.truck[0].t - 2), 1.6) * 1.1, -.12, 5.15)
	elif camion.visible: fuera += dt; camion.position.x = 8 + pow(maxf(0, fuera - 1), 2) * 1.6
	torreta.begin()
	for f in S.furn:
		if f.k == "torreta" and not f.get("_hide"): f._ta = f._aim if f.get("_aim") != null else f.get("_ta", 0.0) + dt * .4; torreta.push(pos(f.x, 0, f.z, f._ta))
	torreta.end(); rayoL.begin()
	for b in rayos.duplicate():
		b.t += dt / b.d
		if b.t >= 1: Sim.sacar(rayos, b); chispazo(b.b, 7, b.c); continue
		var o: Vector3 = b.a.lerp(b.b, b.t); rayoL.push(Transform3D(Basis.looking_at(b.b - b.a, Vector3.UP if absf((b.b - b.a).normalized().y) < .98 else Vector3.RIGHT), o), b.c.r * 1.6, b.c.g * 1.6, b.c.b * 1.6)
	rayoL.end(); chispaL.begin(); chispas = chispas.filter(func(p): p[2] -= dt; return p[2] > 0)
	for p in chispas: p[1].y -= 7 * dt; p[0] += p[1] * dt; p[0].y = maxf(.02, p[0].y); var s := minf(1.4, p[2] * 4); chispaL.push(pos(p[0].x, p[0].y, p[0].z, 0, s, s, s), p[3].r, p[3].g, p[3].b)
	chispaL.end(); abierto[0].visible = S.phase != "open"; abierto[1].visible = S.phase == "open"; ventilador.rotation.z = t * 1.8; _ambiente(sim, dt, ojo)

func _ambiente(sim: Sim, dt: float, ojo: Vector3) -> void:
	var S := sim.S; var n := smoothstep(.72, 1.0, (S.t - 480) / 780.0); var st: float = S.event.get("storm", 0) if S.event else 0; var q := sim.dim(); var G := RenderingServer
	tormenta = lerpf(tormenta, st, 1 - exp(-dt * .8)); alarma = lerpf(alarma, 1.0 if sim.raid else 0.0, 1 - exp(-dt * 3)); destello = maxf(0, destello - dt * 3.5)
	if st and randf() < dt * .16: destello = .7 + randf() * .6; trueno = .4 + randf() * 1.6
	if trueno > 0:
		trueno -= dt
		if trueno <= 0: sim.emit("thunder")
	G.global_shader_parameter_set("ambiente", Vector4(fmod(t, 1000), n, tormenta, destello)); G.global_shader_parameter_set("local_", Vector4(q.x, q.y, alarma, 0)); var k := .35 if sin(t * 31) * sin(t * 7.3) > .82 else 1.0
	if neon: neon.set_shader_parameter("alfa", k)
	G.global_shader_parameter_set("neon0", Vector4(q.x / 2.0, HI + .6, 1.2, 1.6 * k)); G.global_shader_parameter_set("neon1", Vector4(inNeon[0][0], inNeon[0][1], inNeon[0][2], .45 if sin(t * 27) * sin(t * 3.1) > .86 else 1.5)); G.global_shader_parameter_set("neon2", Vector4(inNeon[1][0], inNeon[1][1], inNeon[1][2], 1.5)); G.global_shader_parameter_set("neon3", Vector4(-.7, 1.3, 2.6, 1.1 + sin(t * 13) * .2 + sin(t * 29) * .15))
	for i in hojas.size(): hojas[i].material_override.set_shader_parameter("alfa", .3 if sin(t * (23 + i * 5)) * sin(t * (2.1 + i)) > .8 else 1.0)
	get_node("Ceniza").material_override.set_shader_parameter("ojo", ojo); mula.begin(); pata.begin()
	for i in 3:
		var b := Transform3D(Basis(Vector3.BACK, sin(t * 5 + i) * .02), Vector3(fmod(t * .85 + i * 2.7, 95) - 38, -.12 + absf(sin(t * 5 + i)) * .035, 9.8 + sin(i * 3) * .3)); mula.push(b)
		for j in 4: var p: Array = Datos.X.patas[j]; pata.push(b * Transform3D(Basis(Vector3.BACK, sin(t * 5 + i + (0.0 if j == 0 or j == 3 else PI)) * .42), Vector3(p[0], p[1], p[2])))
	mula.end(); pata.end(); nave.position = Vector3(8 + cos(t * .03) * 34, 21 + sin(t * .4) * .5, 34 + sin(t * .03) * 16); nave.rotation.y = -t * .03 - PI / 2; haz.rotation = Vector3(sin(t * .35) * .45, 0, cos(t * .27) * .4); cuervo.begin()
	for i in 7:
		var a := t * .25 + i * .5; var r := 9 + i; var o := Vector3(9 + cos(a) * r, 13 + sin(t * .5 + i) * 1.5, 17 + sin(a) * r * .6); var fl := sin(t * 9 + i * 2) * .6 * (1.0 if sin(t * .8 + i) > -.2 else .15)
		for j in 2: cuervo.push(Transform3D(Basis(Vector3.UP, -a + j * PI) * Basis(Vector3.BACK, fl) * Basis.from_scale(Vector3(1, 1, -1 if j else 1)), o))
	cuervo.end()
