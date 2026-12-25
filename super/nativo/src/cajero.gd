extends "res://src/pantalla.gd"
## Pantalla de la caja registradora.
const CASH := [[10000, "#7a5aa0"], [5000, "#c9572f"], [2000, "#3f7fae"], [1000, "#4f9a5a"], [500, "#b08a3a"], [200, "#8a4a5a"], [100, "#d0a72e"], [50, "#c9b57a"], [25, "#b9bec4"], [10, "#a9aeb4"], [5, "#c98a5a"]]
var r = null; var aviso := ""; var avisoT := 0
func pinta() -> void:
	fondo("#14150e")
	if r == null: return
	var fase: String = r.get("_phase", "idle"); var sim = app.sim
	if fase == "scan":
		var n := 0; var by := {}; title("Escaneá los productos", 320, 40, 34, "#ffffff", "center", 600)
		for q in r._items:
			if q.ok:
				n += 1
				if by.has(q.p): by[q.p][0] += 1
				else: by[q.p] = [1, q.price]
		var ks := by.keys().slice(-8)
		for i in ks.size(): text("%d × %s" % [by[ks[i]][0], Datos.BY[ks[i]].name], 40, 100 + i * 42, 25, "#e0d2a8", "left", 380); text(Datos.peso(by[ks[i]][0] * by[ks[i]][1]), 600, 100 + i * 42, 25, "#ffffff", "right", 180)
		rect(30, 460, 580, 90, "#2b2a1c"); text("%d de %d" % [n, r._items.size()], 52, 506, 26, C.gold); title(Datos.peso(sim.total(r)), 588, 506, 44, "#ffffff", "right", 380); text("Tocá cada producto o pasalo por el lector", 320, 596, 21, "#b3a683", "center", 590)
	elif fase == "pay" and r._pay.card:
		var p: Dictionary = r._pay; title("Paga con tarjeta", 320, 34, 32, "#ffffff", "center"); text("Total", 40, 84, 24, "#b3a683"); title(Datos.peso(p.total), 600, 84, 40, C.gold, "right"); rect(30, 112, 580, 72, "#0d0e09"); title(Datos.peso(p.typed), 590, 149, 44, "#a8d84a" if p.typed == p.total else C.ink, "right"); var K := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "00", "0", "←"]
		for i in 12: var k: String = K[i]; btn("k%d" % i, "" if i == 11 else k, 30 + (i % 3) * 142, 198 + (i / 3) * 106, 134, 98, func(): p.typed = p.typed / 10 if i == 11 else mini(9999999, p.typed * (100 if i == 9 else 10) + int(k)), {"bg": "#3d3a26", "px": 42})
		var x := 30 + 2 * 142 + 67; draw_colored_polygon(PackedVector2Array([Vector2(x - 30, 565), Vector2(x - 6, 543), Vector2(x - 6, 587)]), Color.WHITE); draw_rect(Rect2(x - 6, 558, 34, 14), Color.WHITE); btn("ok", "Cobrar", 466, 198, 144, 416, cobrar, {"px": 32, "bg": C.green if p.typed == p.total else C.mute})
	elif fase == "pay":
		var p: Dictionary = r._pay; title("Paga en efectivo", 320, 32, 30, "#ffffff", "center"); var L := [["Total", p.total, "#ffffff"], ["Entrega", p.given, "#ffffff"], ["Vuelto", p.due, C.gold]]
		for i in 3: var x := 30 + i * 196; rect(x, 58, 188, 84, "#2b2a1c"); text(L[i][0], x + 94, 78, 19, "#b3a683", "center"); title(Datos.peso(L[i][1]), x + 94, 114, 32, L[i][2], "center", 176)
		text("Diste", 40, 172, 24, "#b3a683"); title(Datos.peso(p.back), 600, 172, 38, "#a8d84a" if p.back == p.due else ("#ff8f7a" if p.back > p.due else "#ffffff"), "right")
		for i in CASH.size():
			var v: int = CASH[i][0]; var c: String = CASH[i][1]; var x := 30 + (i % 4) * 147; var y := 202 + (i / 4) * 106; btn("d%d" % v, "", x, y, 139, 98, func(): p.back += v; app.snd.suena("coin" if v < 100 else "take"), {"bg": c if i < 7 else "#2b2a1c", "r": 12})
			if i < 7: draw_rect(Rect2(x + 9, y + 9, 121, 80), Color(1, 1, 1, .45), false, 3)
			else: draw_circle(Vector2(x + 69, y + 49), 42, Color(c), true, -1, true)
			title("$ %d" % (v / 100) if v >= 100 else "¢ %d" % v, x + 69, y + 51, 31, "#ffffff" if i < 7 else "#2a2a2a", "center", 116)
		btn("cl", "Borrar", 471, 414, 139, 98, func(): p.back = 0, {"bg": C.mute, "px": 25}); btn("ok", "Entregar vuelto", 30, 530, 580, 86, cobrar, {"px": 34, "bg": C.green if p.back == p.due else C.mute})
	else: title("Caja lista", 320, 270, 50, "#ffffff", "center"); text("Esperando clientes" if sim.S.phase == "open" else "El súper está cerrado", 320, 330, 25, "#b3a683", "center")
	if Time.get_ticks_msec() < avisoT: rect(60, 296, 520, 80, C.red); title(aviso, 320, 337, 32, "#ffffff", "center", 490)
func cobrar() -> void:
	var e: String = app.sim.charge(r)
	if e: aviso = e; avisoT = Time.get_ticks_msec() + 1600
	else: app.tut(4)
