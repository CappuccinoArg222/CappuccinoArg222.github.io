extends Node
## Las voces. Cada frase grabada se busca por su texto; lo que cambia en cada partida (números, productos) usa una frase general.
const Mundo := preload("res://src/mundo.gd")
const LINEAS := {
	"cliente": ["¡Gracias!", "¡Qué buen súper!", "Vuelvo mañana", "¡Todo fresquito!", "¡Qué caro!", "No hay lo que busco", "¿Me cobrás?", "¡Cuánta demora!", "¡Me voy!", "¡Perdón!", "Gracias por el techo", "Acá me quedo", "¡Qué tormenta!", "¡Un mutante!", "¡Lo más rico del páramo!", "Demasiado dulce para mí", "Le falta dulzura", "¡Pica como el demonio!", "Le falta picante", "¿Es normal que brille?", "Podría brillar un poco más", "Se nota que son sobras", "¡Hola, vecino!", "¡Chocala!", "Buenas", "¿Dónde estaban los fideos?", "Antes esto costaba la mitad", "Mmm, qué rico olor"],
	"clienta": ["¡Gracias!", "¡Qué buen súper!", "Vuelvo mañana", "¡Todo fresquito!", "¡Qué caro!", "No hay lo que busco", "¿Me cobrás?", "¡Cuánta demora!", "¡Me voy!", "¡Perdón!", "Gracias por el techo", "Acá me quedo", "¡Qué tormenta!", "¡Un mutante!", "¡Lo más rico del páramo!", "Demasiado dulce para mí", "Le falta dulzura", "¡Pica como el demonio!", "Le falta picante", "¿Es normal que brille?", "Podría brillar un poco más", "Se nota que son sobras", "¡Hola, vecino!", "¡Chocala!", "Buenas", "¿Dónde estaban los fideos?", "Antes esto costaba la mitad", "Mmm, qué rico olor"],
	"empleado": ["¿Viste el partido?", "Jaja, sos un caso", "Después tomamos mate", "Contá conmigo", "Buenísimo, che", "Correte", "¿Otra vez vos?", "Dejá de mirarme", "Eso lo hice yo", "Con vos no hablo", "¡Ay! ¡Me dieron!", "Gracias, jefe"],
	"empleada": ["¿Viste el partido?", "Jaja, sos un caso", "Después tomamos mate", "Contá conmigo", "Buenísimo, che", "Correte", "¿Otra vez vos?", "Dejá de mirarme", "Eso lo hice yo", "Con vos no hablo", "¡Ay! ¡Me dieron!", "Gracias, jefe"],
	"raider": ["¡Todo lo que tengas, a la bolsa!", "¡Rompan la vidriera!", "¡Ahí está el del súper!", "¡Agarren las latas!", "¡Me dio, me dio!", "¡Vámonos, vámonos!", "¡Soltame!", "¿Quién anda ahí?", "Se me escapó…", "¿Qué fue ese ruido?"],
	"patrona": ["Bienvenido al Mercado Cenit. Hoy la oferta sos vos.", "¿Sabés cuánta gente come gracias a mí?", "¡Nadie me va a volver a dejar afuera!", "Mi súper… es lo único que tengo…"],
	"trueque": ["Mirá lo que traigo. Agarralo, revisalo tranquilo. No muerde.", "Trato hecho. Cuidalo, que tiene historia.", "Ese es el precio, jefe.", "¿Trucho? ¡Era de mi abuelo!"],
	"bando": ["Vengo de parte de los míos. Necesitamos mercadería, y pagamos bien."],
	"buho": ["Shhh. Mirá rápido y elegí. Yo no estuve acá.", "Buena elección."],
	"inspectora": ["Mmm…", "Ajá", "A ver acá abajo", "Interesante"], "preso": ["¡Me rindo!"],
	"radio": ["Buenas noches, páramo. Acá Nené Ruda, en la única radio que queda. Si me escuchan, no están solos.", "Hoy el viento viene limpio, m'hijo. Aprovechen para tender la ropa.", "Escuché caravanas cerca del subte. Traen sal, traen clavos y traen chismes.", "Dicen que en el Cenit cobran hasta el aire. Yo compro en el barrio.", "Si oís rasguños en la farmacia, no son ratas.", "En el depósito militar todavía hay guardias. De los otros.", "Atención, atención: se viene tormenta. Entren a los chicos, a los perros y a los mutantes.", "Un oyente pregunta si se puede comer la luz verde. No, querido. No se puede.", "Y ahora un tema para los que barren solos a la noche.", "Me avisan que hay algo muy grande caminando cerca de la avenida. Apaguen todo. No hagan ruido.", "Hace veinte años que no escucho un colectivo. Anoche soñé que perdía uno.", "Para la señora del tercer piso: su gato está acá, y está más gordo que yo.", "¡Feliz carnaval, páramo! Si te mojan, que sea con agua limpia.", "Está nevando ceniza. Abríguense, y no saquen la lengua.", "Feliz Navidad, m'hijo. Este año somos más que el año pasado. Eso ya es un milagro."],
	"feria": ["¡Pasen y prueben su puntería! ¡Tres tiros, tres premios!", "¡Uy, por poquito!", "¡Tenemos un ganador!", "¡Otra vuelta, otra vuelta!"]}
const CASOS := [["¡qué caro!", "¡Qué caro!"], ["No hay ", "No hay lo que busco"]] # lo que cambia, y con qué se dice
var s := {}; var p := []; var vol := .9; var boca: AudioStreamPlayer; var antes := ""; var _d := PackedByteArray(); var _i := {}; var _n := 0

static func limpio(t: String) -> String: return t.split("\n\n")[0].strip_edges() if not "Gracias por aguantar" in t else t.replace("\n\n", " ")
static func clave(quien: String, t: String) -> String: return quien + "|" + limpio(t)
func cargar() -> void:
	if not FileAccess.file_exists("res://datos/voces.dat"): return
	var a: Array = Mundo.leer("voces"); _i = a[0]; _d = a[1]; boca = AudioStreamPlayer.new(); add_child(boca)
	for i in 4: var q := AudioStreamPlayer.new(); add_child(q); p.append(q)
func hay(quien: String, t: String) -> bool: return _i.has(clave(quien, t))
func _suena(quien: String, t: String) -> AudioStream:
	var k := clave(quien, t)
	if not _i.has(k): return null
	if not s.has(k): s[k] = AudioStreamOggVorbis.load_from_buffer(_d.slice(_i[k][0], _i[k][0] + _i[k][1]))
	return s[k]
func dice(quien: String, t: String) -> bool: # una charla: corta la anterior
	if vol <= 0 or boca == null: return false
	var a := _suena(quien, t)
	if a == null: return false
	boca.stream = a; boca.volume_db = linear_to_db(vol); boca.play(); return true
func calla() -> void:
	if boca: boca.stop()
func hablando() -> bool: return boca != null and boca.playing
func grita(quien: String, t: String, dist: float, tono := 1.0) -> void: # al pasar, más bajo cuanto más lejos
	if vol <= 0 or boca == null or dist > 11: return
	for c in CASOS:
		if c[0] in t: t = c[1]
	var a := _suena(quien, t)
	if a == null: return
	var q: AudioStreamPlayer = p[_n]; _n = (_n + 1) % p.size(); q.stream = a; q.pitch_scale = tono; q.volume_db = linear_to_db(vol * clampf(1.15 - dist / 11, .05, 1)); q.play()
