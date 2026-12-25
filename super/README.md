# Súper Barrio VR

Simulador de supermercado para Meta Quest 2 (y Quest 3), en el navegador y sin instalar nada. Se controla con los mandos o con las manos.

**Jugar:** abrí `https://cappuccinoarg222.github.io/super/` en el navegador de las Quest y tocá "Entrar en realidad virtual". También se puede probar en compu o celular.

## Qué tiene

- 98 productos en 17 licencias, con envases propios dibujados por código
- 13 muebles: góndolas, heladeras, freezers, exhibidor de frescos, cajas, caja automática, depósito y decoración
- 20 ampliaciones del salón, depósito en 4 etapas, 6 colores de pared y 4 pisos
- Cobro con tarjeta y en efectivo, con vuelto en billetes y monedas
- Clientes que comparan precios, hacen fila, se quejan o se van; ladrones; manchas para limpiar
- 5 tipos de empleados que suben de nivel, 8 mejoras, préstamos, 10 eventos del día, pedidos online y 51 objetivos
- Guardado automático en el visor

## Controles

| | Mandos | Manos |
|---|---|---|
| Agarrar, poner, tocar | Gatillo | Pellizcar |
| Reponer seguido | Mantener el gatillo sobre un estante | Mantener el pellizco |
| Soltar la caja | Botón de agarre, o gatillo en el piso cercano | Pellizcar en el piso cercano |
| Moverse | Palanca izquierda, o gatillo en el piso | Pellizcar en el piso |
| Girar | Palanca derecha | Girar el cuerpo |
| Tableta | Botón A, B, X o Y | Tocar el reloj de la muñeca izquierda con el índice |
| Girar un mueble | Palanca derecha | Pellizcar con la otra mano |

En compu: WASD, arrastrar para mirar, clic para actuar, E tableta, R girar mueble, G soltar.

## Código

Sin compilación, con el `three.js` de `../vendor`. `src/data.js` catálogo y números, `src/sim.js` reglas, `src/geo.js` mallas y etiquetas, `src/gfx.js` gráficos, `src/ui.js` pantallas, `src/audio.js` sonido, `src/main.js` mandos, manos y bucle.

- `node super/test.mjs` prueba las reglas.
- `node super/test.mjs --campana` hace que un robot juegue la campaña entera y mide cuánto dura.

Tipografías Lexend y Lilita One (OFL). Las marcas y los personajes son inventados.
