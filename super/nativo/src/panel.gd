extends Node3D
## Una pantalla puesta en el mundo: SubViewport + rectángulo. Solo se redibuja cuando cambia algo.
var s; var vp := SubViewport.new(); var w := 1.0; var h := 1.0; var edad := 9.0; var quiere = null
var on := false: set = _on
func _on(v: bool) -> void:
	if v and not on: s.sucia = true
	on = v; visible = v
func preparar(pantalla, ancho: float) -> void:
	s = pantalla; w = ancho; h = ancho * s.h / s.w; vp.size = Vector2i(s.w, s.h); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp); vp.add_child(s)
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(w, h); m.mesh = q; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/pantalla.gdshader"); mt.set_shader_parameter("t", vp.get_texture()); mt.set_shader_parameter("px", Vector2(s.w, s.h)); m.material_override = mt; add_child(m)
	var b := MeshInstance3D.new(); var c := BoxMesh.new(); c.size = Vector3(w + .035, h + .035, .014); b.mesh = c; var mb := ShaderMaterial.new(); mb.shader = load("res://shaders/marco.gdshader"); b.material_override = mb; b.position.z = -.009; add_child(b); visible = false
func cuadrar(dt: float, cada := .5) -> void:
	if not on: return
	edad += dt
	if s.sucia or edad > cada: edad = 0; s.sucia = false; s.queue_redraw(); vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func toca(o: Vector3, d: Vector3) -> Variant: # {t, u} donde el rayo corta la pantalla
	if not on: return null
	var i := global_transform.affine_inverse(); var a := i * o; var v := i.basis * d
	if v.z >= -.01 or a.z < 0: return null
	var t := -a.z / v.z; var p := a + v * t
	return {"t": t, "u": Vector2(p.x / w + .5, .5 - p.y / h)} if absf(p.x) < w / 2 and absf(p.y) < h / 2 else null
