extends Node3D
const Cuerpos := preload("res://src/cuerpos.gd")
## Un mando o una mano: de dónde sale el rayo, si está apretando y todo lo que se dibuja a su alrededor.
var i := 0; var lado := "left"; var rig: XROrigin3D; var mando := XRController3D.new(); var agarre := XRController3D.new(); var modelo: MeshInstance3D
var o := Vector3.ZERO; var d := Vector3.FORWARD; var pos := Vector3.ZERO; var tip := Vector3.ZERO; var on := false; var vivo := false; var es_mano := false; var hold = null; var tgt := {}; var scan = null; var press := false; var rep := 0.0; var nav = null; var drag = null; var tp := false; var mas := false; var poke := {}; var poked := 0.0; var near_ui = null; var kick := 0.0; var gun_tip = null; var limpio := 0; var arma := ""; var antes := Vector3.ZERO
var J := PackedVector3Array(); var _perdida := 0.0; var _pin := false; var _hist := []; var _so := Vector3.INF; var _sd := Vector3.ZERO
var gun: MeshInstance3D; var linea: MeshInstance3D; var punto: MeshInstance3D; var marca: MeshInstance3D; var aro: MeshInstance3D; var joy := Node3D.new(); var lab := Label3D.new()
signal baja; signal sube; signal suelta; signal menu; signal arma_

static func plano(m: Mesh, c: Color, orden: int, encima := true) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = m; var t := ShaderMaterial.new(); t.shader = load("res://shaders/%s.gdshader" % ("encima" if encima else "plano")); t.set_shader_parameter("c", c); t.render_priority = orden; x.material_override = t; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return x
static func pinta(x: MeshInstance3D, c: Color) -> void: x.material_override.set_shader_parameter("c", c)
func preparar(i_: int, rig_: XROrigin3D, mundo) -> void:
	i = i_; lado = "left" if i == 0 else "right"; rig = rig_; J.resize(26); mando.tracker = lado + "_hand"; mando.pose = "aim"; agarre.tracker = lado + "_hand"; agarre.pose = "grip"; rig.add_child(mando); rig.add_child(agarre); modelo = mundo.pieza(mundo.mallas.mando, mundo.mats.movil, agarre)
	mando.button_pressed.connect(_boton.bind(true)); mando.button_released.connect(_boton.bind(false)); gun = mundo.pieza(mundo.mallas["arma.rayos"], mundo.mats.movil, self); gun.visible = false
	var c := CylinderMesh.new(); c.top_radius = .0012; c.bottom_radius = .0025; c.height = 1; c.radial_segments = 5; c.rings = 1; c.cap_top = false; c.cap_bottom = false; linea = plano(c, Color(1, 1, 1, .5), 24, false); var e := SphereMesh.new(); e.radius = 1; e.height = 2; e.radial_segments = 10; e.rings = 6; punto = plano(e, Color.WHITE, 25); marca = plano(BoxMesh.new(), Color(1, .88, .54, .2), 7, false)
	var r := TorusMesh.new(); r.inner_radius = .2; r.outer_radius = .27; r.rings = 24; r.ring_segments = 4; aro = plano(r, Color(.31, .88, .54, .85), 9, false); aro.scale.y = .1
	var j := TorusMesh.new(); j.inner_radius = .046; j.outer_radius = .054; j.rings = 28; j.ring_segments = 6; var k := CylinderMesh.new(); k.top_radius = 0; k.bottom_radius = .012; k.height = .026; k.radial_segments = 10; joy.add_child(plano(j, Color("#e8a92e"), 27)); var b := plano(e, Color("#ffe2a0"), 28); b.scale = Vector3.ONE * .014; joy.add_child(b); joy.add_child(plano(k, Color("#a8d84a"), 27)); joy.visible = false
	lab.font = mundo.fuente; lab.font_size = 56; lab.outline_size = 22; lab.outline_modulate = Color("#2a1f14"); lab.modulate = Color("#f2e3bd"); lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lab.no_depth_test = true; lab.render_priority = 30; lab.outline_render_priority = 29; lab.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	for x in [linea, punto, marca, aro, joy, lab]: x.visible = false; add_child(x)
func _boton(n: String, v: bool) -> void:
	if es_mano: return
	if n == "trigger_click" or n == "grip_click":
		if not v: sube.emit(self)
		elif n == "grip_click" and hold: suelta.emit(self)
		else: baja.emit(self)
	elif v and n == "by_button" and gun.visible: arma_.emit() # B o Y cambia el arma
	elif v and (n == "ax_button" or n == "by_button"): menu.emit()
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
		if _perdida > .4 and on: on = false; _pin = false; modelo.visible = false; soltar_scan(); sube.emit(self)
		return
	_perdida = 0; on = true; vivo = true
	if mano != es_mano:
		if press: sube.emit(self)
		es_mano = mano; _so = Vector3.INF; _pin = false; _hist.clear()
	modelo.visible = false # con mandos también se ven las manos del robot
	if not mano: J = Cuerpos.mano_de_mando(agarre.global_transform if agarre.get_has_tracking_data() else mando.global_transform, i == 0, mando.get_float("trigger"), mando.get_float("grip")); o = mando.global_position; d = -mando.global_basis.z.normalized(); pos = (agarre.global_position if agarre.get_has_tracking_data() else o) + d * .06; tip = o; return
	var g := rig.global_transform
	for j in 26: J[j] = g * ht.get_hand_joint_transform(j).origin
	tip = J[10]; pos = (J[5] + J[10]) / 2; var ro := J[7].lerp(J[5], .3); var rd: Vector3
	if "hand_interaction" in perfil and mando.get_has_tracking_data(): ro = mando.global_position; rd = -mando.global_basis.z.normalized() # el rayo del propio visor, el mismo de los menús
	else: var f := -cabeza.basis.z; f.y = 0; f = f.normalized(); var hombro := cabeza.origin + Vector3(0, -.2, 0) + Vector3(-f.z, 0, f.x) * (-.17 if i == 0 else .17); rd = ((J[7] - hombro).normalized() * .65 + (J[12] - J[1]).normalized() * .35).normalized()
	var ahora := Time.get_ticks_msec(); var a := _sd.angle_to(rd) if _so.is_finite() else 9.0; var k := 1.0 if a > 8 or _so.distance_to(ro) > .3 else clampf(.14 + a * 7, 0, 1) # suaviza el temblor de la mano
	_so = ro if a > 8 else _so.lerp(ro, maxf(k, .4)); _sd = rd if a > 8 else _sd.lerp(rd, k).normalized(); o = _so; d = _sd; _hist.append([ahora, o, d])
	while _hist.size() > 2 and ahora - _hist[0][0] > 110: _hist.pop_front()
	var L := J[5].distance_to(J[10])
	if not _pin and L < .02:
		_pin = true; o = _hist[0][1]; d = _hist[0][2]; baja.emit(self) # al pellizcar el rayo salta: se usa la puntería de una décima antes
	elif _pin and L > .036: _pin = false; sube.emit(self)
