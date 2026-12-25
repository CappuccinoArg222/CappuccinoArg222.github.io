extends Control
## Pantalla con botones: se dibuja sola en un SubViewport cuando algo cambia. La usan la tableta, la caja, el reloj y la barra.
const Datos := preload("res://src/datos.gd")
static var cajas := {}; static var F := {}
var w := 0; var h := 0; var b := []; var hot := ""; var sucia := true; var dibujo: Callable; var app; var C := {}
func preparar(app_, w_: int, h_: int, dibujo_ := Callable()) -> void:
	app = app_; w = w_; h = h_; dibujo = dibujo_; size = Vector2(w, h); C = Datos.C; mouse_filter = MOUSE_FILTER_IGNORE
	if F.is_empty(): F = {500: Datos.fuente("lexend-latin-500-normal"), 700: Datos.fuente("lexend-latin-700-normal"), 0: Datos.fuente("staatliches-latin-400-normal")}
func _draw() -> void:
	b = []
	if dibujo: dibujo.call(self)
	else: pinta()
func pinta() -> void: pass
func col(c: Variant) -> Color: return c if c is Color else Color(c)
func fondo(c: Variant) -> void: draw_rect(Rect2(0, 0, w, h), col(c))
func rect(x: float, y: float, W: float, H: float, c: Variant, r := 14, borde = null) -> void:
	var k := "%s|%d|%s" % [c, r, borde]; var s: StyleBoxFlat = cajas.get(k)
	if s == null:
		s = StyleBoxFlat.new(); s.bg_color = col(c); s.set_corner_radius_all(r); s.anti_aliasing = true
		if borde: s.border_color = col(borde); s.set_border_width_all(5)
		cajas[k] = s
	draw_style_box(s, Rect2(x, y, W, H))
func text(t: Variant, x: float, y: float, px: int, c: Variant = null, al := "left", ancho := 9999.0, peso := 500) -> void:
	var s := str(t); var f: Font = F[peso]; var W := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if W > ancho: px = maxi(6, floori(px * ancho / W)); W = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, Vector2(x - (0.0 if al == "left" else (W if al == "right" else W / 2)), y + (f.get_ascent(px) - f.get_descent(px)) / 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col(c if c != null else C.ink))
func title(t: Variant, x: float, y: float, px: int, c: Variant = null, al := "left", ancho := 9999.0) -> void: text(t, x, y, px, c, al, ancho, 0)
func parrafo(t: String, x: float, y: float, W: float, px: int, c: Variant = null) -> float: # texto largo a la izquierda; devuelve dónde terminó
	for li in t.split("\n"):
		var l := ""
		for p in li.split(" "):
			if l and F[500].get_string_size(l + p, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > W: text(l, x, y, px, c); y += px * 1.36; l = ""
			l += p + " "
		text(l, x, y, px, c); y += px * (1.36 if li else .6)
	return y
func btn(id: String, t: String, x: float, y: float, W: float, H: float, fn: Callable, o := {}) -> void:
	var on: bool = o.get("on", true); rect(x, y, W, H, o.get("bg", C.green) if on else C.off, o.get("r", 14))
	if hot == id and on: rect(x, y, W, H, Color(1, 1, 1, .22), o.get("r", 14), C.gold)
	if t: text(t, x + W / 2, y + H / 2 + 1, o.get("px", 24), o.get("fg", "#ffffff") if on else "#8f8668", "center", W - 14, 700)
	b.append({"id": id, "x": x, "y": y, "w": W, "h": H, "fn": fn, "on": on})
func at(u: Vector2) -> Variant: # u: 0..1 desde arriba a la izquierda
	var x := u.x * w; var y := u.y * h
	for i in range(b.size() - 1, -1, -1):
		var q: Dictionary = b[i]
		if x >= q.x and x <= q.x + q.w and y >= q.y and y <= q.y + q.h: return q
	return null
func hover(q: Variant) -> void:
	var id: String = q.id if q else ""
	if id != hot: hot = id; sucia = true
func tap(q: Variant) -> void:
	if q == null: return
	if not q.on: app.snd.suena("error"); return
	app.snd.suena("click"); q.fn.call(); sucia = true
static func reloj(t: float) -> String: return "%02d:%02d" % [int(t) / 60, int(t) % 60 / 5 * 5]
