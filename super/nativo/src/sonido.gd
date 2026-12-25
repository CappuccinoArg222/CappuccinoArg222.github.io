extends Node
## Efectos, radio y ambiente. Los sonidos vienen grabados en sonidos.dat.
const Mundo := preload("res://src/mundo.gd")
var s := {}; var voces := []; var i := 0; var radio := {}; var vol := {"sfx": .8, "music": .4}; var listo := false; var _tema := "radio"; var sitios := []; var j := 0; var _pie := 0 # sitios: parlantes que se ponen donde pasa la cosa
func cargar() -> void:
	var a: Array = Mundo.leer("sonidos")
	for k in a[0]:
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 24000; w.data = a[1].slice(a[0][k][0], a[0][k][0] + a[0][k][1])
		if k in ["radio", "asalto", "viento", "zumbido"]:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = w.data.size() / 2; var p := AudioStreamPlayer.new(); p.stream = w; p.volume_db = -80; add_child(p); radio[k] = p
		else: s[k] = w
	a = Mundo.leer("sonidos2")
	for k in a[0]: var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 24000; w.data = a[1].slice(a[0][k][0], a[0][k][0] + a[0][k][1]); s[k] = w
	for f in ["sonidos3", "reales", "musica"]:
		if not FileAccess.file_exists("res://datos/%s.dat" % f): continue
		a = Mundo.leer(f)
		for k in a[0]:
			var b: PackedByteArray = a[1].slice(a[0][k][0], a[0][k][0] + a[0][k][1])
			if f == "musica" or k in ["viento", "caverna", "tension"]:
				if radio.has(k): radio[k].queue_free() # el viento de verdad reemplaza al sintetizado
				var w := AudioStreamOggVorbis.load_from_buffer(b); w.loop = true; var p := AudioStreamPlayer.new(); p.stream = w; p.volume_db = -80; add_child(p); radio[k] = p
			else: var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 24000; w.data = b; s[k] = w
	for _i in 12: var p := AudioStreamPlayer.new(); add_child(p); voces.append(p)
	for _i in 14: var p := AudioStreamPlayer3D.new(); p.unit_size = 3.2; p.max_distance = 45; p.attenuation_filter_cutoff_hz = 9000; add_child(p); sitios.append(p)
	listo = true
func arrancar() -> void:
	for p in radio.values():
		if not p.playing: p.play()
func tema(k: String) -> void: _tema = k if radio.has(k) else "radio" # lo que pasan por la radio
func suena(k: String) -> void:
	if not listo or vol.sfx <= 0 or not s.has(k): return
	var p: AudioStreamPlayer = voces[i]; i = (i + 1) % voces.size(); p.stream = s[k]; p.volume_db = linear_to_db(vol.sfx); p.pitch_scale = randf_range(.92, 1.1) if k in ["put", "take", "step", "box", "carne", "tajo", "gruñe", "golpe", "tiro", "ladra", "motor", "vidrio", "lata", "madera", "come", "rodillo", "bestia"] else 1.0; p.play()
func golpe(k: String, p: Vector3, v := .7) -> void: # un ruido en su lugar: se oye de qué lado viene
	if not listo or vol.sfx <= 0: return
	var q: String = k
	if not s.has(k):
		if not s.has(k + "1"): return
		var n := 1
		while s.has("%s%d" % [k, n + 1]): n += 1
		q = "%s%d" % [k, 1 + randi() % n]
	var a: AudioStreamPlayer3D = sitios[j]; j = (j + 1) % sitios.size(); a.stream = s[q]; a.position = p; a.volume_db = linear_to_db(vol.sfx * v * 1.6); a.pitch_scale = randf_range(.93, 1.08); a.play()
func paso(p: Vector3, piso: String) -> void: _pie += 1; golpe("p_" + piso, p - Vector3(randf() * .2, 1.4, 0), .35)
func ambiente(den: float, tormenta: float, asalto: bool, fuera: bool, lejos: bool, t: float, dt: float) -> void: # den: cuánto estoy adentro de un edificio; lejos: la radio del súper no llega
	if not listo: return
	var m := {"radio": 0.0, "tango": 0.0, "surf": 0.0, "marcha": 0.0, _tema: 0.0 if asalto or lejos else vol.music * .5, "asalto": vol.music * .5 if asalto and not lejos else 0.0, "tension": vol.music * .55 if asalto and lejos else 0.0, "caverna": vol.sfx * .34 * den, "viento": vol.sfx * ((.16 if lejos else .10) * (1 - den * .8) if fuera or lejos else .035 + tormenta * .16) * (.7 + .3 * sin(t * .4) * sin(t * .17)), "zumbido": vol.sfx * (0.0 if lejos else (.03 if fuera else .14))}
	for k in m:
		if radio.has(k): radio[k].volume_db = linear_to_db(maxf(.0001, lerpf(db_to_linear(radio[k].volume_db), m[k], minf(1, dt * 2.5))))
