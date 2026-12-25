extends RefCounted
## Dibuja a los jugadores: cuerpo flotante, dos brazos que siguen las manos o los mandos, y la mochila. El propio se ve sin la cabeza.
const Lote := preload("res://src/lote.gd"); const Robot := preload("res://src/robot.gd")
const CUE := ["olla", "radio", "tele", "escafandra", "cafetera"]; const GOR := ["", "antena", "helice_b", "galera", "lampara", "periscopio", "corona", "mono"]; const INS := ["", "i_estrella", "i_corazon", "i_tuerca", "i_mate", "i_trebol"]
const TOPE := {"olla": Vector3(0, .23, 0), "radio": Vector3(0, .255, -.01), "tele": Vector3(0, .195, -.02), "escafandra": Vector3(0, .255, 0), "cafetera": Vector3(0, .272, 0)} # dónde apoya el gorro
const DEDOS := [[2, 3, 4, 5, .0125], [7, 8, 9, 10, .0118], [12, 13, 14, 15, .0118], [-1, 0, 0, 0, .0125]] # el cuarto dedo junta anular y meñique
var m; var L := {}; var sombra: Lote; var t := 0.0; var W := Color.WHITE
func _init(mundo) -> void:
	m = mundo; var mt: ShaderMaterial = m.mat("robot")
	for k in m.mallas:
		if k.begins_with("robot."): L[k.substr(6)] = Lote.new(m, m.mallas[k], mt)
	sombra = Lote.new(m, m.suelo, m.mat("calco", {"t": m.textura("sombra")}, 3))
func abre(dt: float) -> void:
	t += dt
	for k in L: L[k].begin()
	sombra.begin()
func cierra() -> void:
	for k in L: L[k].end()
	sombra.end()
static func tinta(look: Dictionary, vivo := 1.0) -> Array: # [principal, secundario, índice de luz + brillo]
	return [Color(Robot.COLORES[look.c1]).srgb_to_linear(), Color(Robot.COLORES[look.c2]).srgb_to_linear(), look.luz + clampf(vivo, 0, 1) * .9]
func pon(k: String, x: Transform3D, c: Array) -> void: L[k].push(x, c[0].r, c[0].g, c[0].b, c[1].r, c[1].g, c[1].b, c[2])
func suelta(k: String, x: Transform3D, c := Color("#8f9288"), luz := .9) -> void: # pilas, mejoras y la mochila abierta
	pon(k, x, [c.srgb_to_linear(), c.srgb_to_linear(), luz])
func pila(q: Dictionary, x: Transform3D) -> void:
	var c := Color(Robot.PILAS[q.t][2]); suelta("pila", x, c)
	if q.c > .02: suelta("pila_luz", x * Transform3D(Basis.from_scale(Vector3(1, q.c, 1)), Vector3(0, -.019 * (1 - q.c), 0)), c, 6.9 if q.c > .35 else (7.9 if q.c > .15 else 8.9))
static func tramo(a: Vector3, b: Vector3, g: float, z: Vector3) -> Transform3D: # malla de 1 de largo entre dos puntos, grosor g
	var y := b - a; var l := maxf(y.length(), .0001); y /= l; var x := y.cross(z); x = x.normalized() if x.length() > .01 else y.cross(Vector3.UP if absf(y.y) < .9 else Vector3.RIGHT).normalized(); return Transform3D(Basis(x * g, y * l, x.cross(y) * g), a)

## Manos a partir de un mando: 26 puntos como los del seguimiento de manos. "agarre" es la pose de agarre de OpenXR.
static func mano_de_mando(g: Transform3D, izq: bool, gat: float, ag: float) -> PackedVector3Array:
	var b := g.basis.orthonormalized(); var f := -b.y; var n := b.x * (-1.0 if izq else 1.0); var p := -b.z; var J := PackedVector3Array(); J.resize(26); var w := g.origin - f * .075 + n * .012; J[1] = w; J[0] = w + f * .045
	for d in 4:
		var lat: float = [.026, .005, -.015, -.034][d]; var k := gat if d == 0 else ag; var a: float = [.16, .30, .38, .46][d] + k * 1.15; var q := w + f * (.088 - absf(lat - .005) * .25) + p * lat; J[6 + d * 5] = w + f * .03 + p * lat * .8; J[7 + d * 5] = q; var l: Array = [[.040, .025, .020], [.044, .028, .021], [.041, .026, .020], [.032, .020, .018]][d]
		for i in 3: q += (f * cos(a) - n * sin(a)) * l[i]; J[8 + d * 5 + i] = q; a += [.35, .30][mini(i, 1)] + k * 1.0
	var c := maxf(gat, ag); var e := (f * (.75 - .1 * c) + p * (.55 - .35 * c) - n * (.35 + .55 * c)).normalized(); J[2] = w + f * .022 + p * .026 - n * .008; J[3] = J[2] + (f * .7 + p * .6 - n * .3).normalized() * .036; J[4] = J[3] + e * .032; J[5] = J[4] + (e - n * .3 * c).normalized() * .026
	return J

## R: {cab Transform3D, giro, look, manos [J o null, J o null], vivo 0 a 1, propio, moch si lleva la mochila puesta, caido}
func robot(R: Dictionary) -> void:
	var c := tinta(R.look, R.vivo); var cab: Transform3D = R.cab; var y0 := Basis(Vector3.UP, R.giro + PI); var fl := sin(t * 1.7 + R.giro) * .008; var o := cab.origin; var caido: bool = R.get("caido", false)
	var tilt := y0 if not caido else y0 * Basis(Vector3.RIGHT, .7); var base := Transform3D(tilt, o + Vector3(0, fl - (.55 if caido else 0.0), 0))
	if not R.get("propio", false):
		var h := Transform3D(cab.basis.orthonormalized() * Basis(Vector3.UP, PI), base.origin) if not caido else base; var k: String = CUE[R.look.cuerpo]; pon(k, h, c)
		if R.look.gorro:
			var g := h * Transform3D(Basis.IDENTITY, TOPE[k]); pon(GOR[R.look.gorro], g, c)
			if R.look.gorro == 2: pon("helice", g * Transform3D(Basis(Vector3.UP, t * 14 * R.vivo), Vector3(0, .1, 0)), c)
	var qui := base * Transform3D(Basis.IDENTITY, Vector3(0, -.04 if R.get("propio", false) else 0.0, -.06 if R.get("propio", false) else 0.0)); pon("quilla", qui, c)
	if R.look.insignia: pon(INS[R.look.insignia], qui * Transform3D(Basis.IDENTITY, Vector3(0, -.37, .09)), c)
	if R.get("moch", true): pon("mochila", qui * Transform3D(Basis.IDENTITY, Vector3(0, -.36, -.15)), c)
	var s := .85 if not caido else .5; sombra.push(Transform3D(Basis.from_scale(Vector3(s, 1, s)), Vector3(o.x, R.get("piso", 0.0) + .012, o.z)))
	for i in 2: # la malla mira a +z: la derecha del robot es -x
		var e := -1.0 if i else 1.0; var S := qui * Vector3(e * .185, -.33, 0); pon("hombro", Transform3D(qui.basis * Basis(Vector3.BACK, -e * .5), S), c); var J = R.manos[i]
		if J == null: # sin seguimiento: el brazo cuelga
			J = mano_de_mando(Transform3D(qui.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -.9), qui * Vector3(e * .27, -.70, .10)), i == 0, .15, .2)
		_brazo(S, J, i, qui.basis, c)
func _brazo(S: Vector3, J: PackedVector3Array, i: int, b: Basis, c: Array) -> void:
	var w := J[1]; var d := w - S; var D := maxf(d.length(), .02); var a := maxf(.25, D * .51); var h := sqrt(maxf(a * a - D * D / 4, 0)); d /= D; var polo := (Vector3(0, -1, 0) - b.z * .45 + b.x * (-.55 if i else .55)); polo = (polo - d * polo.dot(d)).normalized(); var E := S + d * D / 2 + polo * h; var z := polo
	pon("brazo", tramo(S, E, 1.0, z), c); pon("brazo", tramo(E, w, .86, z), c); pon("codo", Transform3D(tramo(S, E, 1, z).basis.orthonormalized(), E), c); mano(J, i, c)
func mano(J: PackedVector3Array, i: int, c: Array) -> void:
	var w := J[1]; var f := (J[12] - w).normalized(); var n := (J[7] - J[17]).cross(f).normalized() * (1.0 if i == 0 else -1.0); var x := f.cross(n); var k := clampf(w.distance_to(J[12]) / .09, .8, 1.25); pon("palma", Transform3D(Basis(x * k, f * k, n * k), w), c)
	for q in DEDOS:
		var P := [J[q[0]], J[q[1]], J[q[2]], J[q[3]]] if q[0] > 0 else [J[17].lerp(J[22], .5), J[18].lerp(J[23], .5), J[19].lerp(J[24], .5), J[20].lerp(J[25], .5)]
		for s in 3: pon("yema" if s == 2 else "falange", tramo(P[s], P[s + 1], q[4] * (1.0 - s * .06), n), c)
