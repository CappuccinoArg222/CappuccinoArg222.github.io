extends SceneTree
## Junta todo lo que se dice en voz alta y lo escribe en JSON para voces.py: [[quién, texto]…]
const H := preload("res://src/historia.gd"); const Vida := preload("res://src/vida.gd"); const E := preload("res://src/extra.gd"); const Boca := preload("res://src/boca.gd")
func _initialize() -> void:
	var o := []
	for k in H.P:
		for p in H.P[k].pasos:
			o.append([k, p.t])
			if p.has("si"): o.append([k, p.si])
			for q in p.get("ops", []): o.append([k, q[1]])
	o.append(["locutor", H.FIN.t])
	for q in H.FIN.ops: o.append(["locutor", q[2] + "\n\nGracias por aguantar. El súper sigue abierto."])
	for k in Vida.DICE: o.append([k.split("_")[0].trim_suffix("2"), Vida.DICE[k]])
	for n in Vida.NENE:
		o.append(["radio", n[0]])
		for q in n[1]: o.append(["radio", q[1]])
	o.append(["locutor", Vida.LOCUTOR])
	for t in E.SOTANO: o.append(["nena" if "Papá" in t[1] else "papel", t[1]])
	for t in E.SUENOS: o.append(["sueno", t])
	for k in Boca.LINEAS:
		for t in Boca.LINEAS[k]: o.append([k, t])
	FileAccess.open("user://textos.json", FileAccess.WRITE).store_string(JSON.stringify(o.map(func(e): return [e[0], Boca.limpio(e[1])]))); print(o.size(), " líneas en ", ProjectSettings.globalize_path("user://textos.json")); quit()
