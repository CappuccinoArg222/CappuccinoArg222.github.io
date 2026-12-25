extends RefCounted
## El vendedor ambulante: empuja su carro por la vereda de enfrente entre las 8 y las 20. Vende armas, balas y botellas. Su recorrido sale de la hora, así todos lo ven igual.
const E := preload("res://src/extra.gd"); const Mundo := preload("res://src/mundo.gd"); const Armas := preload("res://src/armas.gd")
const COSAS := [ # qué, precio en centavos, nivel
	["Pistola 9 mm, con 6 balas", {"arma": "pistola", "balas": 6}, 16000, 1], ["12 balas de pistola", {"mun": "pistola", "n": 12}, 3600, 1], ["Tres botellas vacías", {"bot": 3}, 900, 1], ["Caño de hierro", {"arma": "cano"}, 4500, 1],
	["Escopeta recortada", {"arma": "recortada", "balas": 2}, 42000, 4], ["6 cartuchos", {"mun": "recortada", "n": 6}, 5400, 4], ["Vendas", {"vd": 0.0}, 2500, 1], ["Machete", {"arma": "machete"}, 14000, 3],
	["Fusil de asalto casero", {"arma": "fusil", "balas": 30}, 120000, 9], ["30 balas de fusil", {"mun": "fusil", "n": 30}, 13500, 9], ["Lanzarrayos", {"arma": "rayos", "balas": 20}, 160000, 14], ["Celda de 20 rayos", {"mun": "rayos", "n": 20}, 12000, 14]]
var g; var acc; var v = null; var pag := 0; var _t := 0.0
func _init(main, a) -> void: g = main; acc = a
func donde(t: float) -> Array: # [x, z, ángulo, camina] según la hora
	var u := fposmod((t - 480) / 90.0, 4.0); var k := floorf(u); var f := u - k; var P := [-6.0, 6.0, 20.0, 8.0, -6.0]; var a: float = P[int(k)]; var b: float = P[int(k) + 1]; var w := clampf(f / .55, 0, 1); return [lerpf(a, b, w), 12.6, PI / 2 * signf(b - a) if w < 1 else PI, w < 1]
func cuadro(_dt: float) -> void:
	var S: Dictionary = g.sim.S; var hay: bool = S.t >= 480 and S.t < 1200 and acc.sitio == null and g.sim.raid == null and (S.get("event") == null or not S.event.has("storm"))
	if not hay:
		if v: v = null
		return
	var q := donde(S.t)
	if v == null: v = {"id": -77, "np": "ambulante", "name": "Rulo, el ambulante", "ofi": "Lleva de todo y no pregunta nada", "seed": 5121, "kind": "amigo", "x": q[0], "z": q[1], "ang": q[2], "st": "espera", "cam": [], "mov": false, "say": "", "look": {"cuerpo": "hombre", "ropa": "#5a4a34", "pan": "#3a3a30", "pelo": "#8d8d86", "barba": 1.0, "l": [["sombrero", 7, "#4a3a26"], ["mochila", 6], ["bufanda", 8, "#7a2a1a"]]}}
	var ha: bool = acc.pa.charla != null and is_same(acc.pa.charla.v, v)
	if not ha: v.x = q[0]; v.z = q[1]; v.ang = q[2]; v.mov = q[3]
	else: v.ang = atan2(g.cabeza.x - v.x, g.cabeza.z - v.z); v.mov = false
	var c := carro(); g.mundo.cosa("c_carro", c)
	for i in 4: g.mundo.cosa(["botella", "c_municion", "arma.pistola", "c_cano"][i], c * Transform3D(Basis.from_euler(Vector3(0 if i < 2 else 1.5, i * .7, 0)), Vector3(-.42 + i * .27, 1.1, 0)))
	if v.mov and int(g.t * 1.1) != int((g.t - _dt) * 1.1): g.snd.golpe("cruje", c.origin, .35)
func carro() -> Transform3D: var a: float = donde(g.sim.S.t)[2] if acc.pa.charla == null or not is_same(acc.pa.charla.v, v) else PI; return Mundo.pos(v.x + (sin(a) * 1.1 if absf(sin(a)) > .5 else .95), 0, v.z + (0.0 if absf(sin(a)) > .5 else -.1), a if absf(sin(a)) > .5 else 0.0)
func habla() -> void: pag = 0; _muestra("Shhh, no grites. Balas, fierros, botellas… lo que ves es lo que hay. Mañana puede que no.")
func _muestra(t: String) -> void:
	var S: Dictionary = g.sim.S; var l := COSAS.filter(func(c): return S.lvl >= c[3]); var o := []; pag = posmod(pag, ceili(l.size() / 4.0))
	for c in l.slice(pag * 4, pag * 4 + 4): o.append(["%s · %s" % [c[0], g.Datos.pesoK(c[2])], _vende.bind(c), S.money >= c[2]])
	if l.size() > 4: o.append(["Ver más", func(): pag += 1; _muestra(t), true])
	o.append(["Chau", acc.pa.despues, true]); acc.pa._dice(v, t, o)
func _vende(c: Array) -> void: # lo deja sobre el carro: hay que agarrarlo
	if g.sim.S.money < c[2]: return
	g.sim.pay(c[2], "compras"); g.snd.suena("cash"); var d: Dictionary = c[1]; var T := carro(); var n: int = d.bot if d.has("bot") else 1
	for i in n:
		var e: Dictionary = Armas.nueva(d.arma, d.get("balas", 0)) if d.has("arma") else ({"bot": 1} if d.has("bot") else d.duplicate()); g.fis.crea(e, T * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-.3 + i * .25, 1.2, .12)))
	g.sim.stat("ambulante"); _muestra("Ahí lo tenés, arriba del carro. Con esto no quiero problemas, ¿eh?")
