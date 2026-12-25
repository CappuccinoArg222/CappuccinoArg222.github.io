extends Node3D
const Cuerpos := preload("res://src/cuerpos.gd")
## Un mando o una mano: dónde está, hacia dónde mira y si agarra (botón de agarre, puño o pellizco) o usa (gatillo o índice). No apunta: todo se hace tocando.
var i := 0; var lado := "left"; var rig: XROrigin3D; var mando := XRController3D.new(); var agarre := XRController3D.new(); var modelo: MeshInstance3D
var o := Vector3.ZERO; var d := Vector3.FORWARD; var pos := Vector3.ZERO; var tip := Vector3.ZERO; var on := false; var vivo := false; var es_mano := false; var tgt := {}; var scan = null; var press := false; var press_g := false; var g; var fis = null; var rep := 0.0; var nav = null; var drag = null; var poke := {}; var poked := 0.0; var near_ui = null; var limpio := 0; var antes := Vector3.ZERO
var J := PackedVector3Array(); var _perdida := 0.0; var _pin := false; var _so := Vector3.INF; var _sd := Vector3.ZERO
var marca: MeshInstance3D; var joy := Node3D.new(); var lab := Label3D.new()
signal baja; signal sube; signal usa; signal deja; signal menu; signal boton
var hold = null: # lo que tiene en la mano; al ponerlo o sacarlo, el cuerpo físico nace o desaparece
	set(v):
		if g and g.fis:
			if v == null: g.fis.vacia(self)
			elif hold == null or not is_same(v, hold): g.fis.vacia(self); hold = v; g.fis.toma(self, v); return
		hold = v
func toma(e: Dictionary) -> void: g.fis.vacia(self); var d: Dictionary = e.d; g.fis.toma(self, d, e); var f = fis; fis = null; hold = null; _fija(d, f) # agarrar algo que ya estaba suelto, sin que salte de lugar
func _fija(d: Dictionary, f) -> void: var G = g; g = null; hold = d; g = G; fis = f
func corre(d: Vector3) -> void: # la pared frenó la mano
	pos += d; o += d; tip += d
	for i_ in J.size(): J[i_] += d

static func plano(m: Mesh, c: Color, orden: int, encima := true) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = m; var t := ShaderMaterial.new(); t.shader = load("res://shaders/%s.gdshader" % ("encima" if encima else "plano")); t.set_shader_parameter("c", c); t.render_priority = orden; x.material_override = t; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return x
static func pinta(x: MeshInstance3D, c: Color) -> void: x.material_override.set_shader_parameter("c", c)
func preparar(i_: int, rig_: XROrigin3D, mundo) -> void:
	i = i_; lado = "left" if i == 0 else "right"; rig = rig_; J.resize(26); mando.tracker = lado + "_hand"; mando.pose = "aim"; agarre.tracker = lado + "_hand"; agarre.pose = "grip"; rig.add_child(mando); rig.add_child(agarre); modelo = mundo.pieza(mundo.mallas.mando, mundo.mats.movil, agarre)
	mando.button_pressed.connect(_boton.bind(true)); mando.button_released.connect(_boton.bind(false)); var e := SphereMesh.new(); e.radius = 1; e.height = 2; e.radial_segments = 10; e.rings = 6; marca = plano(BoxMesh.new(), Color(1, .88, .54, .2), 7, false)
	var j := TorusMesh.new(); j.inner_radius = .046; j.outer_radius = .054; j.rings = 28; j.ring_segments = 6; var k := CylinderMesh.new(); k.top_radius = 0; k.bottom_radius = .012; k.height = .026; k.radial_segments = 10; joy.add_child(plano(j, Color("#e8a92e"), 27)); var b := plano(e, Color("#ffe2a0"), 28); b.scale = Vector3.ONE * .014; joy.add_child(b); joy.add_child(plano(k, Color("#a8d84a"), 27)); joy.visible = false
	lab.font = mundo.fuente; lab.font_size = 56; lab.outline_size = 22; lab.outline_modulate = Color("#2a1f14"); lab.modulate = Color("#f2e3bd"); lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lab.no_depth_test = true; lab.render_priority = 30; lab.outline_render_priority = 29; lab.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	for x in [marca, joy, lab]: x.visible = false; add_child(x)
func _boton(n: String, v: bool) -> void:
	if es_mano: return
	match n:
		"grip_click": (baja if v else sube).emit(self)
		"trigger_click": (usa if v else deja).emit(self)
		"by_button", "ax_button":
			if v and hold and hold.has("arma"): boton.emit(self, "b" if n == "by_button" else "a")
			elif v: menu.emit()
func vibra(a := .4, ms := 25) -> void:
	if not es_mano: mando.trigger_haptic_pulse("haptic", 0, a, ms / 1000.0, 0)
func palanca() -> Vector2: return mando.get_vector2("primary") if on and not es_mano else Vector2.ZERO
func giro() -> Basis: # cómo está girada la mano, para lo que se sostiene
	if not es_mano: return agarre.global_basis.orthonormalized()
	var f := (J[12] - J[1]).normalized(); var u := (J[7] - J[22]).cross(f).normalized() * (1.0 if i == 0 else -1.0); return Basis(f.cross(-u).normalized(), u, -f)
func ancla() -> Vector3: return J[1] if es_mano else pos # la muñeca no se corre al cerrar los dedos
func soltar_scan() -> void:
	if scan: scan.q.held = false; scan = null

func leer(cabeza: Transform3D, dt: float) -> void:
	var ht := XRServer.get_tracker("/user/hand_tracker/" + lado) as XRHandTracker; var ct := XRServer.get_tracker(lado + "_hand") as XRPositionalTracker; var perfil: String = ct.profile if ct else ""
	var mano := ht != null and ht.has_tracking_data and ht.hand_tracking_source != XRHandTracker.HAND_TRACKING_SOURCE_CONTROLLER and (ht.hand_tracking_source == XRHandTracker.HAND_TRACKING_SOURCE_UNOBSTRUCTED or "hand_interaction" in perfil or not mando.get_has_tracking_data()); var hay := mano or mando.get_has_tracking_data()
	if not hay: # se perdió de vista: medio segundo de gracia y suelta
		vivo = false; _perdida += dt
		if _perdida > .4 and on: on = false; _pin = false; modelo.visible = false; soltar_scan(); deja.emit(self); sube.emit(self)
		return
	_perdida = 0; on = true; vivo = true
	if mano != es_mano:
		if press: deja.emit(self)
		if press_g: sube.emit(self)
		es_mano = mano; _so = Vector3.INF; _pin = false
	modelo.visible = false # con mandos también se ven las manos del robot
	if not mano: J = Cuerpos.mano_de_mando(agarre.global_transform if agarre.get_has_tracking_data() else mando.global_transform, i == 0, mando.get_float("trigger") if hold or press_g else (1.0 if press else 0.0), mando.get_float("grip")); o = mando.global_position; d = -mando.global_basis.z.normalized(); pos = (agarre.global_position if agarre.get_has_tracking_data() else o) + d * .06; tip = J[10]; return
	var g := rig.global_transform
	for j in 26: J[j] = g * ht.get_hand_joint_transform(j).origin
	tip = J[10]; pos = (J[5] + J[10]) / 2; var ro := J[7].lerp(J[5], .3); var rd: Vector3
	if "hand_interaction" in perfil and mando.get_has_tracking_data(): ro = mando.global_position; rd = -mando.global_basis.z.normalized() # el rayo del propio visor, el mismo de los menús
	else: var f := -cabeza.basis.z; f.y = 0; f = f.normalized(); var hombro := cabeza.origin + Vector3(0, -.2, 0) + Vector3(-f.z, 0, f.x) * (-.17 if i == 0 else .17); rd = ((J[7] - hombro).normalized() * .65 + (J[12] - J[1]).normalized() * .35).normalized()
	var a := _sd.angle_to(rd) if _so.is_finite() else 9.0; var k := 1.0 if a > 8 or _so.distance_to(ro) > .3 else clampf(.14 + a * 7, 0, 1) # suaviza el temblor de la mano
	_so = ro if a > 8 else _so.lerp(ro, maxf(k, .4)); _sd = rd if a > 8 else _sd.lerp(rd, k).normalized(); o = _so; d = _sd
	var L := J[5].distance_to(J[10]); var pal := J[0]; var pu := (J[15].distance_to(pal) + J[20].distance_to(pal)) / 2 # pellizco, o puño cerrado
	if not _pin and (L < .02 or pu < .052): _pin = true; baja.emit(self)
	elif _pin and L > .036 and pu > .074: _pin = false; sube.emit(self)
	var ga: bool = _pin and hold != null and (hold.has("arma") or hold.has("mat") or hold.has("cam")) and J[10].distance_to(pal) < (.075 if press else .062) # con el índice se aprieta el gatillo
	if ga != press: (usa if ga else deja).emit(self)
