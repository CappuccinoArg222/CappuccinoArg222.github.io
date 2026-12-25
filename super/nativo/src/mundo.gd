extends Node3D
## Todo lo que se ve: local, calle, muebles, productos, personas y efectos. Port de super/src/gfx.js y mundo.js.
const Datos := preload("res://src/datos.gd")
const Sim := preload("res://src/sim.gd")
const Lote := preload("res://src/lote.gd")
const Gente := preload("res://src/gente.gd")
const HI := 3.2; const ZB := 8.0 # por dónde camina la bestia
var mallas := {}; var tex := {}; var mats := {}; var t := 0.0; var gente: Gente; var cerca := {}; var lejos := {}; var dyn := {}; var muebles := {}; var vidrios := {}
var tags: Lote; var suciedad: Lote; var contacto: Lote; var lamp: Lote; var foco: Lote; var torreta: Lote; var rayoL: Lote; var chispaL: Lote; var cuervo: Lote; var mula: Lote; var pata: Lote
var cascara: Node3D; var pisoM: MeshInstance3D; var puertas := []; var abierto := []; var camion: MeshInstance3D; var nave: Node3D; var haz: Node3D; var ventilador: MeshInstance3D; var neon: ShaderMaterial; var globos := []; var cos_ := {}; var sangreL: Lote; var gotaL: Lote; var fuegoL: Lote; var manchas := []; var gotas := []; var gore := true; var sitio: Node3D; var viaje = null; var apag := 0.0; var pers := 0.0; var alza := 0.0; var bombas := []; var barrioN := -1; var barrioH: Node3D; var visibles := {}; var foco_ := Vector4(); var cielo_ := []; var piso_y := 0.0; var humoL: Lote; var holL: Lote; var agujeros := []; var nubes := []; var ocultos := {}; var _lej := false; var lapiz: SubViewport; var focoD := Vector4(0, 0, -1, 0)
var medidas := {}; var rayos := []; var chispas := []; var vuelos := []; var dk := 0.0; var fuera := 9.0; var tormenta := 0.0; var alarma := 0.0; var destello := 0.0; var trueno := 0.0; var inNeon := []; var cuad: ArrayMesh; var suelo: ArrayMesh; var fuente: FontFile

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
	for k in a[0]:
		if not (k.begins_with("gente.") or k.begins_with("mueble.") or k.begins_with("vidrio.")): mallas[k] = malla(a[0][k], a[1])
	for n in ["personas", "muebles", "cosas", "cosas2", "robots", "ciudad", "armas"]:
		a = leer(n)
		for k in a[0]: mallas[k] = malla(a[0][k], a[1])
	for k in mallas:
		if k.begins_with("c_"): medidas[k] = mallas[k].get_aabb()
	await paso.call("Lijando los relieves…"); a = leer("relieves"); var capas: Array[Image] = []
	for i in 8: var im := Image.new(); im.load_png_from_buffer(a[1].slice(a[0]["d%d" % i][0], a[0]["d%d" % i][0] + a[0]["d%d" % i][1])); im.generate_mipmaps(); capas.append(im)
	var rel := Texture2DArray.new(); rel.create_from_images(capas); RenderingServer.global_shader_parameter_set("detalle", rel); tex.relieves = rel; tex.sangre = a[1].slice(a[0].sangre[0], a[0].sangre[0] + a[0].sangre[1])
	var vc := Image.new(); vc.load_png_from_buffer(tex.colores); vc.convert(Image.FORMAT_RGBA8); var nc := Image.create_empty(100, 2, false, Image.FORMAT_RGBA8); nc.blit_rect(vc, Rect2i(0, 0, vc.get_width(), 2), Vector2i.ZERO); tex.colores = ImageTexture.create_from_image(nc) # dos lugares más: marca propia y producto de la fecha
	await paso.call("Levantando la calle…")
	cuad = cuadro([Vector3(-.5, -.5, 0), Vector3(.5, -.5, 0), Vector3(.5, .5, 0), Vector3(-.5, .5, 0)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]); suelo = cuadro([Vector3(-.5, 0, .5), Vector3(.5, 0, .5), Vector3(.5, 0, -.5), Vector3(-.5, 0, -.5)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	a = leer("texciu"); var ti := Image.new(); ti.load_png_from_buffer(a[1]); ti.convert(Image.FORMAT_RGBA8); var ci: Array[Image] = []
	for i in 16: var im := ti.get_region(Rect2i(0, i * 64, 64, 64)); im.generate_mipmaps(); ci.append(im)
	var tc := Texture2DArray.new(); tc.create_from_images(ci)
	mats = {"manzana": mat("manzana", {"t": tc}), "solido": mat("solido"), "movil": mat("movil"), "vidrio": mat("vidrio", {}, 5), "brillo": mat("brillo"), "producto": mat("producto", {"atlas": textura("atlas"), "colores": textura("colores")}), "gente": mat("gente"), "pared": mat("solido", {"viejo": 1.0}), "calle": mat("solido")}
	for k in mallas:
		if k.begins_with("forma."): var n: String = k.substr(6); cerca[n] = Lote.new(self, mallas[k], mats.producto); lejos[n] = Lote.new(self, mallas["lejos." + n], mats.producto); dyn[n] = Lote.new(self, mallas[k], mats.producto)
		elif k.begins_with("mueble."): muebles[k.substr(7)] = Lote.new(self, mallas[k], mats.solido) # "gondola" y "gondola.l", la versión lejana
		elif k.begins_with("vidrio."): vidrios[k.substr(7)] = Lote.new(self, mallas[k], mats.vidrio)
	sangreL = Lote.new(self, suelo, mat("sangre", {"t": textura("sangre")}, 2)); gotaL = Lote.new(self, _gota(), mat("gota")); fuegoL = Lote.new(self, cuadro([Vector3(-.5, 0, 0), Vector3(.5, 0, 0), Vector3(.5, 1, 0), Vector3(-.5, 1, 0)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]), mat("fuego", {}, 11))
	humoL = Lote.new(self, cuad, mat("humo", {"t": textura("sombra")}, 13)); holL = Lote.new(self, cuad, mat("calco", {"t": textura("sombra")}, 2))
	tags = Lote.new(self, cuad, mat("etiqueta")); suciedad = Lote.new(self, suelo, mat("calco", {"t": textura("mancha")}, 2)); contacto = Lote.new(self, suelo, mat("calco", {"t": textura("sombra2"), "fuerza": .55}, 1))
	gente = Gente.new(self, mallas, mats.gente, mat("calco", {"t": textura("sombra")}, 3), suelo, mats.movil); gente.sangra = sangrar
	lamp = Lote.new(self, mallas.lampara, mat("lampara")); foco = Lote.new(self, mallas.foco, mat("lampara", {"foco": 1.0})); torreta = Lote.new(self, mallas.torreta, mats.movil); rayoL = Lote.new(self, mallas.rayo, mats.brillo); chispaL = Lote.new(self, mallas.chispa, mats.brillo); cuervo = Lote.new(self, mallas.cuervo, mats.brillo); mula = Lote.new(self, mallas.mula, mats.movil); pata = Lote.new(self, mallas.pata, mats.movil)
	camion = pieza(mallas.camion, mats.movil); camion.visible = false; nave = Node3D.new(); add_child(nave); pieza(mallas.nave, mats.movil, nave); haz = pieza(mallas.haz, mat("haz", {"foco": 1.0}, 9), nave); haz.position = Vector3(.8, -2.3, 0)
	for i in 2:
		var e: Dictionary = Datos.X.abierto[i].merged({"glow": 1}); var o := Node3D.new(); add_child(o); abierto.append(o); cartel(e, o); var b: MeshInstance3D = o.get_child(0).duplicate(); o.add_child(b); b.transform = Transform3D(Basis(Vector3.UP, PI) * b.transform.basis, b.position - Vector3(0, 0, .02))
	for i in 2: var o := Node3D.new(); add_child(o); o.position = Vector3(4, 0, .05); pieza(mallas["puerta%d" % i], mats.movil, o); pieza(mallas["puertav%d" % i], mats.vidrio, o); puertas.append(o)
	ventilador = pieza(mallas.ventilador, mats.movil); cascara = Node3D.new(); add_child(cascara); await paso.call("Encendiendo el cielo…"); _cielo()
	fuente = Datos.fuente("lexend-latin-700-normal")
	for i in 9: var l := Label3D.new(); l.font = fuente; l.font_size = 40; l.pixel_size = .0021; l.outline_size = 16; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.shaded = false; l.modulate = Color("#f2e3bd"); l.render_priority = 12; l.outline_render_priority = 11; l.visible = false; add_child(l); globos.append(l)
func cartel(e: Dictionary, padre: Node) -> MeshInstance3D:
	var m: Array = e.m; var o := pieza(cuad, mat("cartel", {"t": textura(e.tex), "brilla": float(e.glow)}, 4), padre); o.transform = Transform3D(Vector3(m[0], m[1], m[2]) * e.w, Vector3(m[4], m[5], m[6]) * e.h, Vector3(m[8], m[9], m[10]), Vector3(m[12], m[13], m[14])); return o
func _cielo() -> void:
	var s := SphereMesh.new(); s.radius = 110; s.height = 220; s.radial_segments = 24; s.rings = 12; cielo_.append(pieza(s, mat("cielo", {}, -10)))
	for i in 2:
		var r: float = [78.0, 58.0][i]; var h: float = [26.0, 17.0][i]; var P := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
		for k in 49:
			var a := k / 48.0 * TAU; P.append_array([Vector3(sin(a) * r, h / 2, cos(a) * r), Vector3(sin(a) * r, -h / 2, cos(a) * r)]); U.append_array([Vector2(k / 48.0, 0), Vector2(k / 48.0, 1)])
			if k < 48: var q := k * 2; I.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); cielo_.append(pieza(m, mat("ciudad", {"t": textura("ciudad%d" % i), "lejos": [.62, .38][i]}, -8 + i))); cielo_[-1].position = Vector3(8, h / 2 - 2, 0)
	var a := []; a.resize(Mesh.ARRAY_MAX); var P := PackedVector3Array()
	for i in 420: P.append(Vector3(rnd(i * 5.1), rnd(i * 5.1 + 1.7), rnd(i * 5.1 + 3.4)) * 14)
	a[Mesh.ARRAY_VERTEX] = P; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a); m.custom_aabb = Lote.VACIO; pieza(m, mat("ceniza", {}, 12)).name = "Ceniza"

# ---------- edificio: se rehace al ampliar o pintar ----------
func construir(sim: Sim) -> void:
	for c in cascara.get_children(): c.queue_free()
	var S := sim.S; var q := sim.dim(); var a := leer("local_%d_%d" % [S.exp, S.dep]); var e: Dictionary = a[0]
	mats.pared.set_shader_parameter("pared", _v3(Color(Datos.WALLS[S.wall][1]).srgb_to_linear())); mats.pared.set_shader_parameter("pinta", 1.0); pieza(malla(e.b, a[1]), mats.pared, cascara); pieza(malla(e.v, a[1]), mats.vidrio, cascara); pieza(malla(e.l, a[1]), mats.brillo, cascara)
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
	for k in vidrios: vidrios[k].begin()
	contacto.begin()
	for f in sim.S.furn:
		f._ch = {}
		if f.get("_hide"): continue
		var x := pos(f.x, 0, f.z, f.r * PI / 2); var d: Dictionary = Datos.FURN[f.k]; contacto.push(pos(f.x, .006, f.z, f.r * PI / 2, d.w * .5 * 1.68, 1, d.d * .5 * 1.68))
		if vidrios.has(f.k): vidrios[f.k].push(x)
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
	for k in muebles: muebles[k].begin()
	tags.begin()
	for f in sim.S.furn:
		if f.get("_hide"): continue
		var d: Dictionary = Datos.FURN[f.k]; var dx: float = f.x - ojo.x; var dz: float = f.z - ojo.z; var far := sqrt(dx * dx + dz * dz)
		if far < 2.6 or (dx * mira.x + dz * mira.z) / far > -.15: muebles[f.k + ("" if far < 3.2 else ".l")].push(pos(f.x, 0, f.z, f.r * PI / 2))
		if not d.has("slots") or (far > 2.6 and (dx * mira.x + dz * mira.z) / far < -.15): continue
		for k in d.slots.size():
			var s: Dictionary = f.slots[k]
			if s.p == "": continue
			var q: Dictionary = d.slots[k]; var sg: float = q.get("f", 1); var p: Dictionary = Datos.BY[s.p]; var a: float = f.r * PI / 2 + (PI if sg < 0 else 0.0)
			if -dx * sin(a) - dz * cos(a) <= -.3 and (d.d == 1 or f.k == "doble"): continue
			var L := Datos.layout(p, q); var n := mini(s.n, (1 if far > 7 else (2 if far > 2.9 else 9)) * L[0] * L[1])
			if n: (lejos if far > 2.9 else cerca)[p.shape].buf.append_array(_espacio(f, k, s.p).slice(0, n * 20))
			if far < 9:
				var low: bool = d.d == 2 and f.k != "doble"; var fz: bool = f.k == "freezer"; var v := Sim.rot(f, q.x, ((.503 if q.z > 0 else -.503) * sg if fz else q.z + .24) if low else (.262 if f.k == "heladera" else sg * (.48 if f.k == "doble" else .235)))
				tags.push(pos(v.x, (.72 if fz else q.y + .03) if low else q.y - .018, v.y, a + PI if fz and q.z < 0 else a, .3 if low else .19, .13 if low else .085), 1, 1.0 if s.n else .55, 1.0 if s.n else .5, p.i)
	for b in sim.S.boxes:
		if b.at == "f": caja(cerca, b, pos(b.x, b.y, b.z, b.get("r", 0.0) + b.id % 5 * .02 - .04, .52, .32, .4))
		elif b.at == "r":
			var f = sim.furn(b.f)
			if f: var q := Sim.rot(f, -.62 + b.i % 3 * .62, 0); caja(cerca, b, pos(q.x, .135 + (int(b.i) / 3) * .62, q.y, f.r * PI / 2, .52, .32, .4))
	for k in cerca: cerca[k].end(); lejos[k].end()
	for k in muebles: muebles[k].end()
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
func chispazo(p: Vector3, n := 14, c := Color(1, .6, .2), v := 2.6, e := .5) -> void:
	for i in n:
		if chispas.size() < 120: chispas.append([p, Vector3((randf() - .5) * v, randf() * v, (randf() - .5) * v), .35 + randf() * .5, c, e])

# ---------- por cuadro ----------
func cuadrar(sim: Sim, dt: float, ojo: Vector3, mira: Vector3, manos: Callable, lej := false, den := 0.0, ciu = null, arm = null) -> void:
	t += dt; var S := sim.S; Gente.fecha = sim.pa.vi.fecha(); RenderingServer.global_shader_parameter_set("estilo", Vector4(ojo.x, ojo.y, ojo.z, estilo))
	for i in cielo_.size(): cielo_[i].position.x = ojo.x; cielo_[i].position.z = ojo.z; cielo_[i].visible = den < .99 or ojo.z > 0
	if lej != _lej: _lejos(lej)
	if lej: _afuera(sim, dt, ojo, mira, manos, den, ciu, arm); return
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
	gente.cuadrar(sim, dt, ojo, mira, sim.pa.amigos + ([sim.pa.mascota] if sim.pa.mascota else []) + _otros(ciu)); _paramo(sim, dt, ojo); var gi := 0
	for c in sim.cust + sim.pa.amigos + S.staff:
		if c.get("say", "") and gi < 9 and Vector2(c.x - ojo.x, c.z - ojo.z).length() < 11:
			var g: Label3D = globos[gi]; gi += 1; g.text = c.say; g.position = Vector3(c._g.x, c._g.h + .22, c._g.z) if c.has("_g") else Vector3(c.x, 1.9, c.z); g.outline_modulate = Color("#8f3320") if ["caro", "No hay", "voy", "demora"].any(func(w): return w in c.say) else Color("#2b2a22"); g.modulate.a = minf(1, c.get("sayT", 1.0) * 2); g.visible = true
	while gi < 9: globos[gi].visible = false; gi += 1
	suciedad.begin()
	for d in S.dirt:
		if d.get("k") != "sangre" or not gore: var s: float = .35 + d.s * .5; suciedad.push(pos(d.x, .008, d.z, d.id, s, 1, s))
	suciedad.end(); var hay := absf(ojo.x - 4) < 1.8 and absf(ojo.z) < 1.9
	for l in [sim.cust, S.staff, sim.foes, sim.pa.amigos]:
		for c in l:
			if c.get("st") != "down" and absf(c.x - 4) < 1.6 and absf(c.z) < 1.7: hay = true
	var ve_calle := ojo.z > -.4 or mira.z > -.82 # de espaldas a la vidriera no hace falta dibujar la calle
	if barrioH: barrioH.visible = ve_calle and ojo.z > -6
	dk = lerpf(dk, 1.0 if hay else 0.0, 1 - exp(-dt * 6)); puertas[0].position.x = 4 - .49 - dk * .9; puertas[1].position.x = 4 + .49 + dk * .9
	camion.visible = S.truck.size() > 0 or fuera < 6
	if S.truck.size(): fuera = 0; camion.position = Vector3(8 - pow(maxf(0, S.truck[0].t - 2), 1.6) * 1.1, -.12, 5.15)
	elif camion.visible: fuera += dt; camion.position.x = 8 + pow(maxf(0, fuera - 1), 2) * 1.6
	torreta.begin()
	for f in S.furn:
		if f.k == "torreta" and not f.get("_hide"): f._ta = f._aim if f.get("_aim") != null else f.get("_ta", 0.0) + dt * .4; torreta.push(pos(f.x, 0, f.z, f._ta))
	torreta.end(); efectos(dt); abierto[0].visible = S.phase != "open"; abierto[1].visible = S.phase == "open"; ventilador.rotation.z = t * 1.8 * (1 - apag); _ambiente(sim, dt, ojo); _luces(ciu, ojo, den, arm)
var estilo := 1.0
func _otros(ciu) -> Array: # los de la ciudad que están en el mismo piso
	if ciu == null: return []
	var v = get_parent().acc.amb.v; return ciu.foes.filter(func(f): return absf(f.y - piso_y) < 2.4 or f.has("esc")) + ([v] if v else [])
func _lejos(v: bool) -> void: # del súper no se ve nada: no se dibuja
	_lej = v
	if v:
		ocultos = {}; var q := quedan() + cielo_ + [get_node("Ceniza"), nave, humoL.mi, holL.mi, cuervo.mi]
		for c in get_children():
			if c is Node3D and not c in q and not c.is_in_group("ciudad"): ocultos[c] = c.visible; c.visible = false
	else:
		for c in ocultos:
			if is_instance_valid(c): c.visible = ocultos[c]
func _afuera(sim: Sim, dt: float, ojo: Vector3, mira: Vector3, manos: Callable, den: float, ciu, arm) -> void:
	for k in dyn: dyn[k].begin()
	manos.call(dyn)
	for k in dyn: dyn[k].end()
	gente.cuadrar(null, dt, ojo, mira, _otros(ciu)); _charcos(null, ciu.foes); efectos(dt); _ambiente(sim, dt, ojo); _luces(ciu, ojo, den, arm); fuegoL.begin(); fuegoL.end()
	for g in globos: g.visible = false
	RenderingServer.global_shader_parameter_set("modo", Vector4(den, 0, 0, 1.0 if ciu.adentro != null and ciu.adentro[0].has("paz") else 0.0))
func _luces(ciu, ojo: Vector3, den: float, arm) -> void: # adentro de un edificio alumbran sus lámparas; el fogonazo le gana a todo
	if ciu == null: return
	get_node("Ceniza").visible = den < .5; var G := RenderingServer
	if den > .02 or _lej:
		var ref: bool = ciu.adentro != null and ciu.adentro[0].has("paz")
		for i in 4:
			var e: Array = ciu.luces[i] if i < ciu.luces.size() else [Vector3(0, -50, 0), Color.BLACK, 0.0]; var fl: float = 1.0 if ref or sin(t * (19 + i * 3.7) + e[0].x) * sin(t * (2.3 + i) + e[0].z) < .75 else .2
			G.global_shader_parameter_set("neon%d" % i, Vector4(e[0].x, e[0].y, e[0].z, e[2] * fl * (2.4 if ref else 1.25))); G.global_shader_parameter_set("tinte%d" % i, Vector4(e[1].r, e[1].g, e[1].b, 0))
		_tin = true
	elif _tin:
		_tin = false
		for i in 4: G.global_shader_parameter_set("tinte%d" % i, ProjectSettings.get_setting("shader_globals/tinte%d" % i).value)
	if arm and arm.fogon > 0: G.global_shader_parameter_set("neon3", Vector4(arm.fogonP.x, arm.fogonP.y, arm.fogonP.z, 9.0 * arm.fogon / .06)); G.global_shader_parameter_set("tinte3", Vector4(arm.fogonC.r, arm.fogonC.g, arm.fogonC.b, 0)); _tin = true
var _tin := false
func dibuja_humo(l: Array, fogon: float, p: Vector3, c: Color, cam: Basis) -> void: # humo, polvo y la llamarada del caño
	humoL.begin()
	for h in l + nubes: var k: float = h[2] / h[3]; var s: float = .05 + k * (.42 if h.size() < 5 else .8); humoL.push(Transform3D(cam * Basis.from_scale(Vector3.ONE * s), h[0]), .62, .62, .6, (1 - k) * (.42 if h.size() < 5 else .6))
	if fogon > 0:
		for i in 3: var s := randf_range(.10, .22) * (1.0 if i else 1.5); humoL.push(Transform3D(cam * Basis(Vector3.BACK, randf() * TAU) * Basis.from_scale(Vector3(s, s * (.35 if i else 1.0), s)), p), c.r * 3, c.g * 3, c.b * 3, .95)
	humoL.end()
func nube(p: Vector3, v: Vector3) -> void: # polvo del matafuego
	if nubes.size() < 70: nubes.append([p, v + Vector3(randf() - .5, randf() * .3, randf() - .5), 0.0, randf_range(.7, 1.3), 1])
func agujero(p: Vector3, n: Vector3) -> void: # marca de bala en la pared
	agujeros.append(Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < .9 else Vector3.RIGHT).scaled(Vector3.ONE * .075), p + n * .006))
	if agujeros.size() > 60: agujeros.pop_front()
	holL.begin()
	for q in agujeros: holL.push(q, .02, .02, .02)
	holL.end()
func efectos(dt: float) -> void:
	rayoL.begin()
	for b in rayos.duplicate():
		b.t += dt / b.d
		if b.t >= 1: Sim.sacar(rayos, b); chispazo(b.b, 7, b.c); continue
		var o: Vector3 = b.a.lerp(b.b, b.t); rayoL.push(Transform3D(Basis.looking_at(b.b - b.a, Vector3.UP if absf((b.b - b.a).normalized().y) < .98 else Vector3.RIGHT), o), b.c.r * 1.6, b.c.g * 1.6, b.c.b * 1.6)
	rayoL.end(); chispaL.begin(); chispas = chispas.filter(func(p): p[2] -= dt; return p[2] > 0)
	for p in chispas: p[1].y -= 7 * dt; p[0] += p[1] * dt; p[0].y = maxf(piso_y + .02, p[0].y); var s: float = minf(1.4, p[2] * 4) * (p[4] if p.size() > 4 else .8); chispaL.push(pos(p[0].x, p[0].y, p[0].z, 0, s, s, s), p[3].r, p[3].g, p[3].b)
	chispaL.end(); _sangre(dt)
	for n in nubes: n[2] += dt; n[0] += n[1] * dt; n[1] *= exp(-dt * 2.2)
	nubes = nubes.filter(func(n): return n[2] < n[3])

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
	get_node("Ceniza").material_override.set_shader_parameter("ojo", ojo); mula.begin(); pata.begin()
	for i in 3:
		var b := Transform3D(Basis(Vector3.BACK, sin(t * 5 + i) * .02), Vector3(fmod(t * .85 + i * 2.7, 95) - 38, -.12 + absf(sin(t * 5 + i)) * .035, 9.8 + sin(i * 3) * .3)); mula.push(b)
		for j in 4: var p: Array = Datos.X.patas[j]; pata.push(b * Transform3D(Basis(Vector3.BACK, sin(t * 5 + i + (0.0 if j == 0 or j == 3 else PI)) * .42), Vector3(p[0], p[1], p[2])))
	mula.end(); pata.end(); nave.position = Vector3(8 + cos(t * .03) * 34, 21 + sin(t * .4) * .5, 34 + sin(t * .03) * 16); nave.rotation.y = -t * .03 - PI / 2; haz.rotation = Vector3(sin(t * .35) * .45, 0, cos(t * .27) * .4); cuervo.begin()
	for i in 7:
		var a := t * .25 + i * .5; var r := 9 + i; var o := Vector3(9 + cos(a) * r, 13 + sin(t * .5 + i) * 1.5, 17 + sin(a) * r * .6); var fl := sin(t * 9 + i * 2) * .6 * (1.0 if sin(t * .8 + i) > -.2 else .15)
		for j in 2: cuervo.push(Transform3D(Basis(Vector3.UP, -a + j * PI) * Basis(Vector3.BACK, fl) * Basis.from_scale(Vector3(1, 1, -1 if j else 1)), o))
	cuervo.end()

# ---------- sangre: gotas que vuelan y manchas que quedan ----------
func _gota() -> Mesh: var m := SphereMesh.new(); m.radius = .5; m.height = 1; m.radial_segments = 6; m.rings = 3; return m
func sangrar(p: Vector3, d: Vector3, n: int) -> void:
	if not gore: return
	for i in n:
		if gotas.size() > 170: break
		gotas.append({"p": p, "v": d * randf_range(.4, 1.5) + Vector3(randf() - .5, randf() * .8, randf() - .5) * 1.9, "r": randf_range(.006, .02), "c": Color(.24, .004, .004)})
func agua(p: Vector3, c := Color(.35, .55, .6)) -> void: gotas.append({"p": p, "v": Vector3.ZERO, "r": .011, "c": c, "agua": 1})
func mancha(p: Vector3, s: float) -> void:
	manchas.append([Vector3(p.x, p.y + .006 + (manchas.size() % 40) * .00012, p.z), s, randf() * TAU, randi() % 4, 0.0])
	if manchas.size() > 110: manchas.pop_front()
func _sangre(dt: float) -> void:
	gotaL.begin(); var y0 := piso_y
	for g in gotas:
		g.v.y -= 9.0 * dt; g.p += g.v * dt; var v: float = g.v.length(); var y: Vector3 = g.v / maxf(v, .01); var x := y.cross(Vector3.UP if absf(y.y) < .95 else Vector3.RIGHT).normalized(); gotaL.push(Transform3D(Basis(x * g.r, y * g.r * (1 + v * .45), x.cross(y) * g.r), g.p), g.c.r, g.c.g, g.c.b)
		if g.p.y < y0:
			g.fin = 1
			if not g.has("agua") and randf() < .5: mancha(Vector3(g.p.x, piso_y, g.p.z), g.r * randf_range(7, 20))
	gotaL.end(); gotas = gotas.filter(func(g): return not g.has("fin")); sangreL.begin()
	for m in manchas:
		m[4] += dt
		if m[4] < 90: sangreL.push(pos(m[0].x, m[0].y, m[0].z, m[2], m[1], 1, m[1]), 1, 1, 1, m[3], minf(1, m[4] / 40), minf(1, m[4] * 8) * clampf((90 - m[4]) / 12, 0, 1))
	for m in _charcos_: sangreL.push(m[0], 1, 1, 1, m[1], m[2], m[3])
	sangreL.end()
var _charcos_ := [] # manchas de sangre que hay que trapear y charcos debajo de los caídos
func _charcos(sim: Sim, foes: Array) -> void:
	_charcos_ = []
	if not gore: return
	if sim:
		for d in sim.S.dirt:
			if d.get("k") == "sangre": var s: float = .5 + d.s * .75; _charcos_.append([pos(d.x, .0115, d.z, d.id, s, 1, s), int(d.id) % 4, .55, minf(1, d.s * 1.5)])
	for f in foes:
		if f.st == "down" and f.kind != "bug": var s: float = minf(1.25, .2 + f.get("caida", 0.0) * .28) * (1.35 if f.kind == "boss" else 1.0); _charcos_.append([pos(f.x, f.get("y", 0.0) + .0125 + (int(f.id) % 7) * .0004, f.z, f.id, s, 1, s), (int(f.id) + 1) % 4, minf(.7, f.caida * .06), minf(1, f.t * .8)])

# ---------- lo del páramo ----------
func cosa(k: String, m: Transform3D, r := 1.0, g := 1.0, b := 1.0) -> void: # cualquier malla suelta, tantas veces como haga falta
	if not cos_.has(k): cos_[k] = Lote.new(self, mallas[k], mats.movil)
	cos_[k].push(m, r, g, b)
func _paramo(sim: Sim, dt: float, ojo: Vector3) -> void:
	var pa = sim.pa; var X: Dictionary = pa.X
	for f in sim.S.furn:
		if f.get("_hide") or not (f.has("can") or f.k == "cocina") or Vector2(f.x - ojo.x, f.z - ojo.z).length() > 9: continue
		if f.has("can"):
			for i in 4:
				var c: Dictionary = f.can[i]
				if c.s == "": continue
				var q := Sim.rot(f, -.48 + (i % 2) * .96, -.21 + (i / 2) * .42); var sec: float = 1.0 if c.w > 0 else .62
				if c.g < .18: cosa("planta.brote", pos(q.x, .46, q.y, i, 1 + c.g * 5, 1 + c.g * 5, 1 + c.g * 5), 1, sec, sec)
				else:
					var e: float = .35 + c.g * .65
					for j in 3: cosa("planta." + c.s, pos(q.x + cos(f.r * PI / 2) * (j - 1) * .27, .455, q.y - sin(f.r * PI / 2) * (j - 1) * .27, i * 2.0 + j * 1.7, e, e, e), 1.0 if c.w > 0 else 1.1, sec, sec)
		if f.k == "cocina":
			var q := Sim.rot(f, -.72, -.18); cosa("olla", pos(q.x, .915, q.y, f.r * PI / 2)); var o = f.get("oll")
			if o and o.t > 0 and randf() < dt * 14: chispas.append([Vector3(q.x + randf() * .16 - .08, 1.12, q.y + randf() * .16 - .08), Vector3(0, 1.3, 0), .5, Color(.5, .48, .42)])
			for i in (mini(f.pl[1], 8) if f.has("pl") else 0): var w := Sim.rot(f, .2 + (i % 4) * .22, .28 if i < 4 else -.12); cosa("plato", pos(w.x, .895, w.y, i))
	for g in X.gote:
		if g.b: cosa("balde", pos(g.x, 0, g.z, g.id))
		if randf() < dt * 3: agua(Vector3(g.x, 3.0, g.z))
	_segunda(sim, dt, ojo)
	alza = lerpf(alza, 1.0 if sim.raid else 0.0, 1 - exp(-dt * 4))
	if alza > .02:
		for i in 2:
			if X.barr[i] > 0: var v: float = X.barr[i] / maxf(1, pa.hp_barr()); cosa("barricada", Transform3D(Basis(Vector3.UP, 0.0 if i == 0 else PI) * Basis(Vector3.BACK, (1 - v) * .35), Vector3([-1.6, 13.4][i], -1.6 * (1 - alza) - (1 - v) * .15, 2.3)))
			if pa.nivel("puas"): cosa("puas", pos([-3.2, 15.2][i], -.32 * (1 - alza), 2.3))
		for i in X.minas.size(): cosa("mina", pos(X.minas[i], -.1 * (1 - alza), 2.2 + (i % 2) * .5, i))
	if pa.nivel("cerco"):
		for x in [2.6, 5.4]: cosa("cerco", pos(x, 0, .75))
	pers = move_toward(pers, 1.0 if pa.cerrado or pa.golpes else 0.0, dt * 1.7)
	if pers > .01: cosa("persiana", pos(4 + (sin(t * 47) * .012 if pa.golpes and fmod(pa.golpes.t, 1.1) < .25 else 0.0), 2.5 * (1 - pers), .12))
	cosa("tablero", pos(TAB.x, TAB.y, TAB.z))
	var h: Vector3 = manija if manija.is_finite() else TAB + Vector3(.0, -.5, -.12)
	cosa("manija", pos(h.x, h.y, h.z))
	var a := TAB + Vector3(0, -.13, -.16)
	var d := h - a
	if d.length() > .02: var y := d.normalized(); var x := y.cross(Vector3.RIGHT).normalized(); gotaL_cuerda = Transform3D(Basis(x * .006, d, x.cross(y) * .006), (a + h) / 2)
	cosa("soga", gotaL_cuerda); fuegoL.begin()
	for q in pa.fuegos: fuegoL.push(Transform3D(Basis.IDENTITY, Vector3(q.x, 0, q.z)), 1, 1, 1, .7 * q.s, 1.1 * q.s, 0, fposmod(q.id * 1.7, 10)); fuegoL.push(Transform3D(Basis.IDENTITY, Vector3(q.x + .2, 0, q.z + .1)), 1, 1, 1, .4 * q.s, .7 * q.s, 0, fposmod(q.id * 2.9, 10))
	for b in bombas:
		b.t += dt / 1.1; var o: Vector3 = b.a.lerp(b.b, minf(1, b.t)) + Vector3(0, sin(minf(1, b.t) * PI) * 1.2, 0); fuegoL.push(Transform3D(Basis.IDENTITY, o - Vector3(0, .1, 0)), 1, 1, 1, .22, .4, 0, 3)
		if b.t >= 1: pa.prende(b.b.x, b.b.z); chispazo(b.b, 24, Color(1, .5, .12), 4)
	bombas = bombas.filter(func(b): return b.t < 1); fuegoL.end(); _charcos(sim, sim.foes)
	apag = move_toward(apag, 1.0 if pa.apagon > 0 else 0.0, dt * 3); RenderingServer.global_shader_parameter_set("modo", Vector4(get_parent().adentro, apag, X.barrio / 6.0, 1.0 if get_parent().acc.en("refugio") else 0.0))
	if barrioN != X.barrio: _barrio(X.barrio)
const TAB := Vector3(1.75, 1.35, -.14); var manija := Vector3.INF; var gotaL_cuerda := Transform3D()
func _segunda(sim: Sim, dt: float, ojo: Vector3) -> void: # puerta tapiada, bestia y decoración de las fechas
	var pa = sim.pa; var X: Dictionary = pa.X; var q: Vector2i = sim.dim()
	if sim.S.dep and ojo.x < 6:
		cosa("puerta_sot", pos(-4.93, 0, -1.3, PI / 2))
		for i in X.tapia: cosa("tabla", Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, [.12, -.2, .08][i]), Vector3(-4.86 + i * .012, .55 + i * .5, -1.3)))
	var b = pa.vi.bes
	if b != null and (ojo.z > -.4 or absf(b.x - 4) < 22):
		var ca: float = minf(1, b.t / 2.5) if b.st == "cae" else 0.0; var an: float = t * 1.5 if b.st != "cae" else 0.0; var em: float = sin(minf(1, maxf(0, b.g)) * PI) * .7 if b.st == "ataca" else 0.0; var ro := Transform3D(Basis(Vector3.BACK, sin(an * 2) * .02) * Basis(Vector3.RIGHT, -em * .25), Vector3(b.x, 2.75 - ca * 1.9 + absf(sin(an)) * .12, ZB - em * 1.6)); var ro_: float = 1.0 + b.g * 1.5; cosa("bestia", ro, ro_, ro_ if b.st != "ataca" else 1.0, ro_ if b.st != "ataca" else 1.0)
		for i in 6: var e := 1.0 if i % 2 else -1.0; var f := an + i * 2.1; cosa("bestia_pata", ro * Transform3D(Basis(Vector3.UP, 0.0 if e > 0 else PI) * Basis(Vector3.BACK, sin(f) * .28 * e + ca * .6) * Basis(Vector3.RIGHT, -maxf(0, cos(f)) * .22 - ca * .5), Vector3(1.55 - (i / 2) * 1.5, -.3, e * 1.05)))
		if ca <= 0 and randf() < dt * 5: chispas.append([Vector3(b.x + randf() * 3 - 1.5, 4.2, ZB), Vector3(0, .8, 0), .9, Color(.5, 1.0, .2)])
	var k: String = pa.vi.fecha()
	if k == "": return
	var ve_ := ojo.z > -.4 or foco_.w >= 0
	if k != "invierno":
		for i in ceili(q.x / 5.5):
			for z in [-2.2, -q.y + 1.6]: cosa("b_guirnalda", pos(minf(q.x - 2.8, 2.8 + i * 5.5), 3.02, z), 1.0, .8 if k == "navidad" else 1.0, .8 if k == "navidad" else 1.0)
	if k == "navidad": cosa("arbol_nav", pos(1.1, 0, -1.1)); cosa("arbol_nav", pos(7.4, 0, 1.0, 1.0, 1.3, 1.3, 1.3))
	elif k == "carnaval":
		for x in [2.4, 5.8]: cosa("mascara_car", pos(x, 2.5, .2)); cosa("mascara_car", pos(x, 2.5, -.2, PI))
		if randf() < dt * 7: chispas.append([Vector3(ojo.x + randf() * 5 - 2.5, 2.9, ojo.z + randf() * 5 - 2.5), Vector3(randf() - .5, 5.5, randf() - .5), 1.6, Color(randf(), randf(), randf())])
	elif ve_: cosa("nieve", pos(8, .012, 2.0)); cosa("nieve", pos(8, -.105, 7.6, PI, 1, 1, 1.75))
func etiquetar(app) -> void: # redibuja en el atlas la marca propia y el producto de la fecha
	if lapiz == null: lapiz = SubViewport.new(); lapiz.size = Vector2i(410, 205); lapiz.disable_3d = true; lapiz.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(lapiz); var P: GDScript = load("res://src/pantalla.gd"); var p = P.new(); p.preparar(app, 410, 205, _rotulos); lapiz.add_child(p)
	var c: Image = tex.colores.get_image()
	for id in ["marca", "fecha"]: var q: Dictionary = Datos.BY[id]; c.set_pixel(q.i, 0, Color(q.bg)); c.set_pixel(q.i, 1, Color(q.fg))
	tex.colores.update(c)
	app.precios = true
	lapiz.get_child(0).queue_redraw()
	lapiz.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in 3: await get_tree().process_frame
	if DisplayServer.get_name() == "headless": return
	var im := lapiz.get_texture().get_image()
	if im == null or im.is_empty(): return
	im.convert(Image.FORMAT_RGBA8); var a: ImageTexture = textura("atlas"); var g: Image = a.get_image(); g.clear_mipmaps(); g.convert(Image.FORMAT_RGBA8); g.blit_rect(im, Rect2i(0, 0, 410, 205), Vector2i(1638, 1843)); g.generate_mipmaps(); a.update(g)
func _rotulos(s) -> void:
	for i in 2:
		var q: Dictionary = Datos.BY[["marca", "fecha"][i]]; var x := i * 205; s.draw_rect(Rect2(x, 0, 205, 205), Color(q.bg)); s.draw_rect(Rect2(x, 128, 205, 48), Color(q.fg)); s.draw_circle(Vector2(x + 102, 74), 50, Color(q.fg)); s.draw_circle(Vector2(x + 102, 74), 43, Color(q.bg)); var w: PackedStringArray = q.name.split(" ")
		for j in w.size(): s.title(w[j], x + 102, 74 + (j - (w.size() - 1) / 2.0) * 30, 32, q.fg, "center", 84)
		s.title(q.brand if q.brand else "SÚPER APOCALIPSIS", x + 102, 153, 30, q.bg, "center", 190); s.text("HECHO EN EL PÁRAMO", x + 102, 191, 12, q.fg, "center", 190, 700)
func cierra_cosas() -> void:
	for k in cos_: cos_[k].end(); cos_[k].begin()
func luz_mano(p: Vector3, d: Vector3, pot: float) -> void: RenderingServer.global_shader_parameter_set("linterna_p", Vector4(p.x, p.y, p.z, pot)); RenderingServer.global_shader_parameter_set("linterna_d", Vector4(d.x, d.y, d.z, 0))
func _barrio(n: int) -> void: # la calle mejora por etapas
	barrioN = n
	if barrioH: barrioH.queue_free()
	barrioH = Node3D.new(); add_child(barrioH); var L := {}
	var p := func(k: String, x: float, z: float, r := 0.0, y := -.12) -> void:
		if not L.has(k): L[k] = []
		L[k].append(pos(x, y, z, r))
	if n > 1:
		for x in [-4.5, .5, 7.5, 12.5, 17.5]: p.call("b_farol", x, 4.0, 0.0, 0.0)
	if n > 2:
		for e in [[-4.2, 3.3], [10.0, 3.3], [14.6, 3.3], [19.0, 3.3], [-3.0, 12.0], [20.5, 12.0]]: p.call("b_cantero", e[0], e[1], 0.0, 0.0 if e[1] < 5 else -.12)
	if n > 3: p.call("b_panaderia", 1.4, 13.0, PI)
	if n > 4: p.call("b_bicis", 7.4, 13.0, PI)
	if n > 5:
		p.call("b_plaza", 14.4, 13.2, PI)
		for i in 5: p.call("b_guirnalda", -3.0 + i * 5.0 + 1.0, 3.95, 0.0, 3.5)
	for k in L:
		var l := Lote.new(barrioH, mallas[k], mats.movil); l.begin()
		for m in L[k]: l.push(m)
		l.end()

# ---------- otros lugares: se esconde el local y se arma el lugar con sus piezas ----------
func entrar(v) -> void:
	viaje = v; visibles = {}; gotas = []; manchas = []; bombas = [];
	for c in get_children():
		if c is Node3D and not c in quedan(): visibles[c] = c.visible; c.visible = false
	sitio = Node3D.new(); add_child(sitio)
	for k in v.piezas:
		var l := Lote.new(sitio, mallas[k], mats.movil); l.begin()
		for e in v.piezas[k]: l.push(e[0], e[1].r, e[1].g, e[1].b)
		l.end()
func quedan() -> Array: return (gente.lotes.values() + dyn.values() + cos_.values() + [gente.sombra, gente.tocones, humoL, rayoL, chispaL, gotaL, sangreL, fuegoL]).map(func(l): return l.mi)
func salir() -> void:
	for c in visibles:
		if is_instance_valid(c): c.visible = visibles[c]
	sitio.queue_free(); sitio = null; viaje = null; manchas = []; gotas = []; var G := RenderingServer
	for i in 4: G.global_shader_parameter_set("tinte%d" % i, ProjectSettings.get_setting("shader_globals/tinte%d" % i).value)
func cuadrar_sitio(_sim: Sim, dt: float, ojo: Vector3, mira: Vector3, manos: Callable) -> void: # el sueño
	t += dt; piso_y = 0.0; var G := RenderingServer; G.global_shader_parameter_set("estilo", Vector4(ojo.x, ojo.y, ojo.z, estilo))
	for k in dyn: dyn[k].begin()
	manos.call(dyn)
	for k in dyn: dyn[k].end()
	gente.cuadrar(null, dt, ojo, mira, viaje.foes); fuegoL.begin(); fuegoL.end()
	for c in viaje.cofres: cosa("obj.telefono", Transform3D(Basis(Vector3.UP, sin(t * 60) * .03).scaled(Vector3.ONE * 1.6), Vector3(c.x, .88, c.z)))
	G.global_shader_parameter_set("ambiente", Vector4(fmod(t, 1000), .8, 0, 0)); G.global_shader_parameter_set("modo", Vector4(1, 0, 0, 0)); var l: Array = viaje.luces.duplicate(); l.sort_custom(func(a, b): return a[0].distance_squared_to(ojo) < b[0].distance_squared_to(ojo))
	for i in 4:
		var e: Array = l[i] if i < l.size() else [Vector3(0, -50, 0), Color.BLACK, 0.0]; var fl: float = 1.0 if sin(t * (19 + i * 3.7)) * sin(t * (2.3 + i)) < .75 else .25; G.global_shader_parameter_set("neon%d" % i, Vector4(e[0].x, e[0].y, e[0].z, e[2] * fl)); G.global_shader_parameter_set("tinte%d" % i, Vector4(e[1].r, e[1].g, e[1].b, 0))
	efectos(dt)
