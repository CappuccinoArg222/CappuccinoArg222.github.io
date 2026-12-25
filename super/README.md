# Súper Barrio VR

Simulador de supermercado postapocalíptico y retrofuturista para Meta Quest 2 (y Quest 3), en el navegador y sin instalar nada. Se juega parado o sentado, con los mandos o solo con las manos.

**Jugar:** abrí `https://cappuccinoarg222.github.io/super/` en el navegador de las Quest y tocá "Entrar en realidad virtual". También se puede probar en compu o celular.

**Instalar en las Quest:** [super-barrio.apk](https://github.com/CappuccinoArg222/CappuccinoArg222.github.io/releases/download/super-barrio/super-barrio.apk). Necesita el modo desarrollador y SideQuest o Meta Quest Developer Hub; después aparece en Biblioteca > Orígenes desconocidos. Se actualiza solo y, tras abrirlo una vez con internet, también anda sin conexión.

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

Sin compilación, con el `three.js` de `../vendor`. `src/data.js` catálogo y números, `src/sim.js` reglas, `src/geo.js` mallas y etiquetas, `src/mundo.js` luz, calle, local y cielo, `src/gente.js` personajes, `src/gfx.js` muebles, productos y dibujo, `src/ui.js` pantallas, `src/audio.js` sonido, `src/main.js` mandos, manos y bucle.

- El APK lo compila GitHub (`.github/workflows/super-apk.yml`) cuando cambia `super/apk`.
- `node super/test.mjs` prueba las reglas.
- `node super/test.mjs --campana` hace que un robot juegue la campaña entera y mide cuánto dura.

Tipografías Lexend, Staatliches y Rubik Dirt (OFL). Las marcas y los personajes son inventados.
