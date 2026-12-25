# Súper Apocalipsis VR

(Antes, Súper Barrio VR. La versión web vieja conserva ese nombre.)

Simulador de supermercado postapocalíptico y retrofuturista para Meta Quest 2 (y Quest 3), en el navegador y sin instalar nada. Se juega parado o sentado, con los mandos o solo con las manos.

**Jugar:** abrí `https://cappuccinoarg222.github.io/super/` en el navegador de las Quest y tocá "Entrar en realidad virtual". También se puede probar en compu o celular.

**Descargar (versión nativa, la recomendada):** en [la página de descargas](https://github.com/CappuccinoArg222/CappuccinoArg222.github.io/releases/tag/super-apocalipsis).

- **Quest 2, 3 y 3S:** `super-apocalipsis-quest.apk`. Corre directo en el visor, sin PC ni internet. Se instala con el modo desarrollador y SideQuest. Si tenías Súper Barrio nativo, se actualiza encima y no se pierde la partida.
- **PC con visor (PCVR):** `super-apocalipsis-pc.zip`. Se descomprime y se abre con "Abrir con SteamVR".

**Jugar con otros:** hasta 4 en el mismo wifi, mezclando Quest y PC, todos con la misma versión. Tableta > Jugar con otros: uno abre la partida y los demás buscan. La partida se guarda en el visor del anfitrión.

**El robot:** cada jugador es un robot flotante con dos brazos que siguen los mandos o las manos (Tableta > Mi robot). Vive a pila: sin pila aguanta un minuto. La mochila se agarra por encima del hombro y se abre al traerla al frente.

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

## Controles

| | Mandos | Manos |
|---|---|---|
| Agarrar, poner, tocar | Gatillo | Pellizcar |
| Reponer seguido | Mantener el gatillo sobre un estante | Mantener el pellizco |
| Caminar | Palanca izquierda, hacia donde apunta el mando | Mano izquierda: pellizcar en el aire y arrastrar |
| Girar | Palanca derecha | Mano derecha: pellizcar en el aire y arrastrar a los lados. O las flechas del reloj |
| Avanzar con una sola mano | | Mano derecha: arrastrar adelante o atrás |
| Teletransporte (se apaga en Ajustes) | Gatillo en el piso | Pellizco corto en el piso |
| Soltar la caja | Botón de agarre, o gatillo en el piso cercano | Pellizco corto en el piso cercano |
| Tableta | Botón A, B, X o Y | Tocar el reloj de la muñeca izquierda con el índice |
| Mover la tableta | Gatillo en una zona vacía y arrastrar | Pellizcar una zona vacía y arrastrar |
| Disparar en un asalto | Gatillo | Pellizcar con la derecha |

La altura se ajusta sola si jugás sentado. En Ajustes se cambian la postura, la mano que camina, el giro, la velocidad y la viñeta, y se pueden apagar los asaltos.

En compu: WASD, arrastrar para mirar, clic para actuar, E tableta, R girar mueble, G soltar.

## Código

**Solo en la versión nativa:** personajes con historia y final a elección, tres bandos, trueque con piezas originales y truchas, el Búho de noche, el Mercado Cenit como rival, expediciones con linterna (Viajes en la tableta, desde el nivel 3), refugio, huerta, cocina, taller, mascota, apagones, golpes en la persiana, tormentas con refugiados, obras del barrio, jefes distintos, barricadas y trampas, machete y recortada. La sangre se apaga en Ajustes.

**Con el cuerpo:** en una pelea el lanzarrayos está en la cadera de la mano hábil, la recortada en la otra y el machete en el hombro: se acerca la mano y se aprieta. Los cartuchos están en la panza y se llevan al caño con la otra mano. Con la mano vacía se agarra a un saqueador y se lo revolea; lo que se tiene en la mano se tira soltándolo en pleno movimiento. La comida se lleva a la boca (las botellas se destapan con la otra mano) y la venda se frota en el otro brazo. Señas: saludar, chocar los cinco, levantar las dos manos para que se confíen, levantar una para llamar a la mascota y tirar el brazo adelante para que ataque. En Ajustes > Aventura se vuelve a las armas siempre en la mano.

**También:** voces, radio propia desde el refugio, camión que se maneja con el volante (o ir directo), sigilo con botellas y golpes por la espalda, el final adentro del Mercado Cenit, sótano detrás de la puerta tapiada del depósito, empleados con carácter que se hieren y acompañan en los viajes, clientes especiales, prisioneros, marca propia, sucursal, rodillo, carteles escritos a mano y fotos, feria con tiro al blanco, latas y maquinita, radiación y mutaciones, bestias en las tormentas (apagar todo en el tablero), Carnaval, invierno nuclear y Navidad, pesadillas, modo aguante, dificultad y partida nueva plus.

**Versión nativa** (`nativo/`): Godot 4.6 con OpenXR. `src/sim.gd` reglas, `src/mundo.gd` y `src/gente.gd` dibujo, `src/main.gd` manos, mandos y bucle, `src/robot.gd` pilas y mejoras, `src/moch.gd` mochila, `src/cuerpos.gd` dibujo de los robots, `src/red.gd` partidas por wifi, `src/paramo.gd` historia, bandos, noches, huerta y cocina, `src/viaje.gd` lugares para saquear, `src/accion.gd` lo que se hace con las manos fuera de atender, `src/manos.gd` cinturón, golpes, tiros y señas, `src/vida.gd` reglas de la segunda tanda, `src/ruta.gd` el camión, `src/feria.gd` los juegos, `src/deco.gd` pintura, carteles y fotos, `src/boca.gd` las voces, `src/historia.gd` y `src/extra.gd` textos y números nuevos, `src/tableta.gd` y `src/cajero.gd` pantallas, `shaders/` luz. Los modelos, texturas, sonidos y números salen de la versión web con `python3 super/nativo/herramientas/exportar.py`; si cambiás `src/data.js` o un modelo, volvé a correrlo. Personas, muebles, lugares, relieves y sonidos nuevos se modelan por código en la misma carpeta (`personas.py`, `muebles.py`, `cosas.py`, `cosas2.py`, `relieves.py`, `sonidos.py`, `sonidos2.py`). Las voces las graba `voces.py` con el modelo Supertonic 3 (licencia OpenRAIL-M; el modelo no se incluye) a partir de lo que junta `textos.gd`. GitHub la prueba, compila y publica (`.github/workflows/super-nativo.yml`) cuando cambia `super/nativo`. `firma.keystore` es pública a propósito: permite actualizar sin perder la partida. Instalá solo el APK de este repo.

- `godot --headless --path super/nativo -s pruebas/sim.gd` prueba las reglas (`-- campana` juega la campaña entera).
- `godot --headless --fixed-fps 60 --path super/nativo -s pruebas/juego.gd` juega con mandos y manos simulados.
- `godot --headless --path super/nativo -s pruebas/red.gd` abre dos juegos y los hace jugar juntos.

**Versión web:** sin compilación, con el `three.js` de `../vendor`. `src/data.js` catálogo y números, `src/sim.js` reglas, `src/geo.js` mallas y etiquetas, `src/mundo.js` luz, calle, local y cielo, `src/gente.js` personajes, `src/gfx.js` muebles, productos y dibujo, `src/ui.js` pantallas, `src/audio.js` sonido, `src/main.js` mandos, manos y bucle.

- La app web la compila GitHub (`.github/workflows/super-apk.yml`) cuando cambia `super/apk`.
- `node super/test.mjs` prueba las reglas.
- `node super/test.mjs --campana` hace que un robot juegue la campaña entera y mide cuánto dura.

Tipografías Lexend, Staatliches y Rubik Dirt (OFL). Las marcas y los personajes son inventados.
