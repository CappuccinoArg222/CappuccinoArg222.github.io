# Mano de Dios: Yermo

Juego de realidad mixta para Meta Quest. Una ciudad en ruinas aparece sobre tu mesa: levantás una colonia, la defendés de noche y rompés todo con los dedos. Sin mandos y sin punteros.

- **Jugar:** https://cappuccinoarg222.github.io/ en el navegador de las Quest, botón "Entrar en realidad mixta".
- **APK:** https://github.com/CappuccinoArg222/CappuccinoArg222.github.io/releases/latest/download/mano-de-dios.apk

## Manos

- **Mirar la palma izquierda:** abre la terminal. Se toca con el índice derecho.
- **Tocar a una persona con el índice:** cuenta qué piensa.
- **Bombas:** se elige una en Armas, se pellizca para sacarla y se lanza. Los misiles se marcan con el índice.
- **Pellizcar algo:** agarrarlo. Personas, enemigos, autos, barriles o un pedazo de edificio. Al soltar en movimiento, se lanza.
- **Puño rápido:** golpea ruinas y enemigos.
- **Construir:** el holograma sigue a tus dedos, girás la muñeca para rotarlo y pellizcás para apoyarlo.
- **Poderes:** se elige uno en la terminal y se toca el suelo con el índice.
- **Pellizcar con las dos manos:** mover, girar y agrandar la ciudad. Con una mano en el aire, arrastrarla.

## Código

Sin compilación. `src/vox.js` mundo destructible, `src/phys.js` cuerpos rígidos, `src/game.js` reglas, `src/mind.js` carácter, recuerdos y charlas de la gente, `src/gfx.js` gráficos, `src/ui.js` terminal, `src/audio.js` música y efectos, `src/main.js` manos y bucle.
Probar con `npm test`, correr con `npm start`. El APK abre este mismo sitio directo en las gafas; lo compila GitHub en la pestaña Actions.

Tipografía Chakra Petch (OFL) y three.js (MIT).
