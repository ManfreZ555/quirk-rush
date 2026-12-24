# Quirk Rush

Roguelite de acción en pixel art, en español y para el navegador. Avanza por diez salas, elige puertas según su recompensa, combina los dones de cuatro mentores y derrota al Titán. Al caer conservas núcleos para mejorar en la Base.

![Combate en la azotea](docs/accion.gif)

![El Distrito Neón, con lluvia y suelo mojado](docs/captura.png)

## Jugar

Descarga `Quirk-Rush_v0.3.0.html` y ábrelo en el navegador. Es un solo archivo y funciona sin conexión.

| Acción | Teclado y ratón |
| --- | --- |
| Moverte | W A S D |
| Ataque | Clic izquierdo o J |
| Especial | Clic derecho o K |
| Esquivar | Espacio |
| Pulso | Q |
| Definitiva | R |
| Pausa | Esc |

En el móvil aparecen una palanca y botones táctiles.

## Editar

- `src/sim.js`: reglas y equilibrio (mentores, dones, enemigos, salas, jefe y mejoras).
- `src/art.js`: sprites, retratos e iconos.
- `src/rig.js`: esqueleto del héroe, poses, bufanda con física y estirado de los personajes.
- `src/fx.js`: tajos, explosiones, rayos, partículas, luces y cámara.
- `src/render.js`: escena; convierte cada evento de las reglas en animación.
- `src/show.js`: portada viva, retratos que hablan, rótulos y pantallas finales.
- `src/ui.js`: menús, controles y guardado. `src/extra.css`: estilos nuevos.
- `Quirk-Rush_v0.2.0.html`: la versión anterior, para comparar.
- `original/Quirk-Rush_v0.1.0.html`: la primera versión. Aporta la portada, la música, las fuentes y Phaser.

Con Node instalado, desde la carpeta del proyecto:

```sh
node build.mjs                    # genera el HTML a partir de src/
node tools/bot.mjs 60 .4 punos    # un bot juega 60 partidas por configuración y resume el resultado
```

## Licencias de terceros

Phaser y eventemitter3 (MIT) y las fuentes Jersey 10, Silkscreen y Space Grotesk (SIL OFL 1.1). Los textos completos están al final del HTML.
