# Súper Apocalipsis VR

(Antes, Súper Barrio VR. La versión web vieja conserva ese nombre.)

Simulador de supermercado postapocalíptico y retrofuturista para Meta Quest 2 (y Quest 3), en el navegador y sin instalar nada. Se juega parado o sentado, con los mandos o solo con las manos.

**Jugar:** abrí `https://cappuccinoarg222.github.io/super/` en el navegador de las Quest y tocá "Entrar en realidad virtual". También se puede probar en compu o celular.

**Descargar (versión nativa, la recomendada):** en [la página de descargas](https://github.com/CappuccinoArg222/CappuccinoArg222.github.io/releases/tag/super-apocalipsis).

- **Quest 2, 3 y 3S:** `super-apocalipsis-quest.apk`. Corre directo en el visor, sin PC ni internet. Se instala con el modo desarrollador y SideQuest. Si tenías Súper Barrio nativo, se actualiza encima y no se pierde la partida.
- **PC con visor (PCVR):** `super-apocalipsis-pc.zip`. Se descomprime y se abre con "Abrir con SteamVR".

**Jugar con otros:** hasta 4 en el mismo wifi, mezclando Quest y PC, todos con la misma versión. Tableta > Jugar con otros: uno abre la partida y los demás buscan. La partida se guarda en el visor del anfitrión.

**El robot:** cada jugador es un robot flotante con dos brazos que siguen los mandos o las manos (Tableta > Mi robot). Vive a pila: sin pila aguanta un minuto. La mochila se agarra por encima del hombro y se abre al traerla al frente; ahí va lo que se encuentra explorando.

La app anterior, [super-barrio.apk](https://github.com/CappuccinoArg222/CappuccinoArg222.github.io/releases/download/super-barrio/super-barrio.apk), abre la página web dentro del visor. Son apps separadas y no comparten la partida.

## Qué tiene

- 98 productos en 17 licencias, con envases gastados dibujados por código
- 16 muebles, entre ellos torreta automática, rocola atómica y generador de fusión
- 20 ampliaciones, depósito en 4 etapas, 6 colores de pared y 4 pisos
- Cobro con tarjeta y en efectivo, con vuelto en billetes y monedas
- Clientes sobrevivientes y robots que comparan precios, hacen fila, se quejan o se asustan
- Asaltos de saqueadores con jefe cada 10 días, bichos gigantes y tormentas radiactivas
- 5 tipos de empleados, 9 mejoras, préstamos, 11 eventos, pedidos online y 56 objetivos
- Guardado automático en el visor

## Controles de la versión nativa

| | Mandos | Manos |
|---|---|---|
| Agarrar y soltar | Mantener el botón de agarre | Cerrar el puño |
| Usar, disparar, poner en el estante | Gatillo | Pellizcar |
| Caminar | Palanca izquierda | Mano izquierda: pellizcar en el aire y arrastrar |
| Girar | Palanca derecha | Mano derecha: pellizcar en el aire y arrastrar a los lados |
| Menú | A, B, X o Y con la mano vacía | Tocar el reloj de la muñeca izquierda |
| Largar el cargador | B o Y | |
| Soltar la corredera | A o X, o tirarla con la otra mano | Tirarla con la otra mano |
| Guardar lo encontrado | Soltarlo detrás del hombro | Igual |

No hay puntero ni teletransporte: todo se alcanza con la mano, cada cosa pesa y cae, y las paredes frenan la cabeza, las manos y las balas. La versión web conserva sus controles viejos.

## Versión nativa

**La ciudad:** sin fin y armada sola a partir de una semilla, siempre igual dentro de una partida. Hospitales, shoppings, torres, mercados, subtes, fábricas, cuarteles, casas y cabañas, todos con interior, escaleras y al menos un cuarto escondido. Las balas, botellas y demás cosas están contadas: lo que se junta no vuelve a aparecer.

**Armas:** se empieza sin ninguna. Se encuentran, se hacen en el taller o se le compran al vendedor ambulante (de 8 a 20, por la vereda). Pistola, recortada, fusil, lanzarrayos, machete y caño, con cargador, corredera, retroceso y dos manos.

**También:** personajes con historia y final a elección, tres bandos, trueque, el Mercado Cenit como rival, refugio, huerta, cocina, taller, mascota, apagones, tormentas, obras del barrio, empleados con carácter, sucursal, feria, mutaciones, pesadillas, modo aguante, dificultad y partida nueva plus. La sangre y el estilo PlayStation 1 se apagan en Ajustes.

**Código** (`nativo/`): Godot 4.6 con OpenXR. `src/sim.gd` reglas, `src/ciudad.gd` la ciudad y sus enemigos, `src/fisica.gd` paredes, cosas sueltas y lo que se tiene en la mano, `src/armas.gd` armas, `src/ambulante.gd` el vendedor, `src/moch.gd` mochila, `src/mundo.gd` y `src/gente.gd` dibujo, `src/main.gd` manos, mandos y bucle, `src/robot.gd` pilas y mejoras, `src/cuerpos.gd` robots, `src/red.gd` partidas por wifi, `src/paramo.gd` historia, bandos, noches, huerta y cocina, `src/viaje.gd` la pesadilla, `src/accion.gd` lo que se hace con las manos fuera de atender, `src/manos.gd` golpes y señas, `src/vida.gd` reglas de la segunda tanda, `src/feria.gd` los juegos, `src/deco.gd` pintura, carteles y fotos, `src/historia.gd` y `src/extra.gd` textos y números, `src/tableta.gd` y `src/cajero.gd` pantallas, `shaders/` luz. Los modelos, texturas y números salen de la versión web con `python3 super/nativo/herramientas/exportar.py`; lo demás se modela por código en la misma carpeta (`ciudad.py`, `armas.py`, `personas.py`, `muebles.py`…). Los sonidos grabados salen de Freedoom y LibreQuake (BSD) con `reales.py`: ver `nativo/datos/LICENCIAS.txt`. GitHub la prueba, compila y publica (`.github/workflows/super-nativo.yml`) cuando cambia `super/nativo`. `firma.keystore` es pública a propósito: permite actualizar sin perder la partida. Instalá solo el APK de este repo.

- `godot --headless --path super/nativo -s pruebas/sim.gd` prueba las reglas (`-- campana` juega la campaña entera).
- `godot --headless --fixed-fps 72 --path super/nativo -s pruebas/juego.gd` juega con mandos y manos simulados.
- `godot --headless --path super/nativo -s pruebas/red.gd` abre dos juegos y los hace jugar juntos.

**Versión web:** sin compilación, con el `three.js` de `../vendor`. `src/data.js` catálogo y números, `src/sim.js` reglas, `src/geo.js` mallas y etiquetas, `src/mundo.js` luz, calle, local y cielo, `src/gente.js` personajes, `src/gfx.js` muebles, productos y dibujo, `src/ui.js` pantallas, `src/audio.js` sonido, `src/main.js` mandos, manos y bucle.

- La app web la compila GitHub (`.github/workflows/super-apk.yml`) cuando cambia `super/apk`.
- `node super/test.mjs` prueba las reglas.
- `node super/test.mjs --campana` hace que un robot juegue la campaña entera y mide cuánto dura.

Tipografías Lexend, Staatliches y Rubik Dirt (OFL). Las marcas y los personajes son inventados.
