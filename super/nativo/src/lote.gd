extends RefCounted
## Muchas copias de una malla en una sola llamada de dibujo. push() durante el cuadro, end() para mandarlas.
const VACIO := AABB(Vector3(-200, -50, -200), Vector3(400, 200, 400)) # sin recorte por cuadro
var mi := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); var buf := PackedFloat32Array(); var cap := 0; var n := 0
func _init(padre: Node, malla: Mesh, mat: Material) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = malla; mm.custom_aabb = VACIO
	mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; padre.add_child(mi)
func begin() -> void: buf.resize(0)
static func fila(t: Transform3D, r := 1.0, g := 1.0, b := 1.0, x := 0.0, y := 0.0, z := 0.0, w := 0.0) -> PackedFloat32Array:
	var a := t.basis.x; var c := t.basis.y; var d := t.basis.z; var o := t.origin
	return PackedFloat32Array([a.x, c.x, d.x, o.x, a.y, c.y, d.y, o.y, a.z, c.z, d.z, o.z, r, g, b, 1.0, x, y, z, w])
func push(t: Transform3D, r := 1.0, g := 1.0, b := 1.0, x := 0.0, y := 0.0, z := 0.0, w := 0.0) -> void: buf.append_array(fila(t, r, g, b, x, y, z, w))
func end() -> void:
	n = buf.size() / 20; mi.visible = n > 0
	if not n: return
	if n > cap: cap = maxi(n, cap * 2); mm.instance_count = cap
	buf.resize(cap * 20); mm.buffer = buf; mm.visible_instance_count = n
