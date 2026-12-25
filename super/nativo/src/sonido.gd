extends Node
## Efectos, radio y ambiente. Los sonidos vienen grabados en sonidos.dat.
const Mundo := preload("res://src/mundo.gd")
var s := {}; var voces := []; var i := 0; var radio := {}; var vol := {"sfx": .8, "music": .4}; var listo := false
func cargar() -> void:
	var a: Array = Mundo.leer("sonidos")
	for k in a[0]:
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 24000; w.data = a[1].slice(a[0][k][0], a[0][k][0] + a[0][k][1])
		if k in ["radio", "asalto", "viento", "zumbido"]:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = w.data.size() / 2; var p := AudioStreamPlayer.new(); p.stream = w; p.volume_db = -80; add_child(p); radio[k] = p
		else: s[k] = w
	a = Mundo.leer("sonidos2")
	for k in a[0]: var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 24000; w.data = a[1].slice(a[0][k][0], a[0][k][0] + a[0][k][1]); s[k] = w
	for _i in 12: var p := AudioStreamPlayer.new(); add_child(p); voces.append(p)
	listo = true
func arrancar() -> void:
	for p in radio.values():
		if not p.playing: p.play()
func suena(k: String) -> void:
	if not listo or vol.sfx <= 0 or not s.has(k): return
	var p: AudioStreamPlayer = voces[i]; i = (i + 1) % voces.size(); p.stream = s[k]; p.volume_db = linear_to_db(vol.sfx); p.pitch_scale = randf_range(.92, 1.1) if k in ["put", "take", "step", "box", "carne", "tajo", "gruñe", "golpe", "tiro", "ladra", "motor"] else 1.0; p.play()
func ambiente(tormenta: float, asalto: bool, fuera: bool, t: float, dt: float) -> void:
	if not listo: return
	var m := {"radio": 0.0 if asalto else vol.music * .5, "asalto": vol.music * .5 if asalto else 0.0, "viento": vol.sfx * ((.10 if fuera else .035) + tormenta * .16) * (.7 + .3 * sin(t * .4) * sin(t * .17)), "zumbido": vol.sfx * (.03 if fuera else .14)}
	for k in m: radio[k].volume_db = linear_to_db(maxf(.0001, lerpf(db_to_linear(radio[k].volume_db), m[k], minf(1, dt * 2.5))))
