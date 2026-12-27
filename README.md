# Quirk Rush

Roguelite de acción en pixel art, en español. Hecho con Godot, y jugable también en el navegador. Eres alumno de la Academia Cénit: patrulla once salas, rescata civiles, llama a tus compañeros de clase, gana a tu rival en el Festival de Héroes, frena a la banda La Marea y derrota al Titán. Entre patrullas subes de licencia, cumples misiones y mejoras en la Base.

Inspirado en los animes de academias de héroes y en los roguelites de acción, con personajes, nombres e historia propios.

![Límite, definitiva y combate contra Prisma](docs/accion.gif)

![Combate contra Prisma en la versión de Godot](docs/godot.png)

![Lluvia y reflejos en el Distrito Neón](docs/barrio.png)

## Compañeros de clase

![Cometa, Farol, Tinta y Tictac](docs/aliados.png)

Elige uno en la Base, pestaña Aliados. Acude cuando lo llamas y se recarga en 30 s de combate.

| Aliado | Poder | Llega con |
| --- | --- | --- |
| Cometa | Tres ráfagas que empujan a los rivales y se llevan las balas | Desde el principio |
| Farol | Un círculo de luz que te cura y borra balas | Licencia provisional |
| Tinta | Manchas que frenan y marcan: un 20 % más de daño | Ayudante |
| Tictac | Detiene a los rivales y sus balas durante 3 s | Profesional |

## Antes de salir

![Juramento de Héroe](docs/juramento.png)

- **Técnicas:** cada estilo se puede pelear de cuatro maneras. La clásica es gratis; las otras tres se consiguen y se mejoran con núcleos, y eliges una por estilo.

  | Estilo | Técnicas |
  | --- | --- |
  | Puños | Torbellino (cinco golpes rápidos), Martillo (dos golpes enormes), Embestida (el especial te lanza a través de los rivales) |
  | Cañón | Dispersión (abanico de corto alcance), Rebote (los disparos saltan a otros rivales), Tiro largo (más daño cuanto más lejos) |
  | Cristal | Eco (las púas brotan dos veces), Jabalina (las lanzas salen volando), Reflejo (al esquivar dejas un cristal que estalla) |
- **Amuletos:** llevas uno por patrulla. Cuatro hacen que un mentor te dé el primer don, raro o mejor; los otros dan créditos, vida, un aliado más rápido o una segunda oportunidad. Se consiguen al conocer mentores, subir de licencia y ganar el Festival.
- **Juramento de Héroe:** se abre al vencer al Titán. Son ocho condiciones con rangos (rivales más duros, menos curas, límite de tiempo…) que suman hasta 25 puntos de peligro. Cada punto da un 8 % más de núcleos y un 6 % más de seguidores, y superar tu récord tiene premio.
- **Modo Apoyo:** en Opciones, si quieres una partida más llevadera. Recibes un 20 % menos de daño, y un 2 % menos con cada derrota, hasta el 80 %. No quita premios.

## Trueque

![Trueque ofrece tres tratos](docs/trueque.png)

Trueque puede esperarte en la sala 3 o en la 6, detrás de una puerta con dos flechas. No regala dones: aceptas una desventaja durante dos o tres combates y, cuando la cumples, ganas algo para el resto de la patrulla.

## Jugar

Descarga `Quirk-Rush_v0.9.1.html` y ábrelo en un navegador de escritorio reciente. Es un solo archivo de 12 MB y funciona sin conexión. Si tu equipo va justo, apaga «Resplandor y reflejos» en Opciones.

Para verlo por dentro o crear un ejecutable, abre `godot/project.godot` con Godot 4.8. El progreso desde la v0.6.0 se conserva; el de la v0.5.0 no pasa.

| Acción | Teclado y ratón | Mando |
| --- | --- | --- |
| Moverte | W A S D | Palanca izquierda |
| Ataque | Clic izquierdo o J | X |
| Especial | Clic derecho o K | Y |
| Esquivar | Espacio | A |
| Pulso | Q | B |
| Límite | E | LB |
| Aliado | F | RB |
| Definitiva | R | RT |
| Pausa | Esc | Start |

En el móvil aparecen una palanca y botones táctiles.

- **Límite:** más fuerza y velocidad mientras dura la barra. Suéltalo en la zona dorada y estalla; si llega a cero, te hiere y te frena.
- **Esquiva perfecta:** atraviesa un ataque al esquivar y tu próximo golpe será crítico.
- **Rango de D a S:** variar los golpes da más créditos y más carga.
- **Continuar:** la partida se guarda al entrar en cada sala.

## Editar

Desde la v0.6.0 el juego vive en `godot/`. Su [guía](godot/README.md) explica dónde está cada cosa, cómo probarlo y cómo exportarlo.

### Versión web anterior (v0.5.0)

- `src/sim.js`: reglas y equilibrio (mentores, dones, enemigos, salas, rival, aliados, jefe, misiones y mejoras).
- `src/art.js`: sprites, trajes, civiles, retratos e iconos.
- `src/rig.js`: esqueleto de héroes y villanos humanos, poses, bufanda con física y estirado de los personajes.
- `src/fx.js`: tajos, explosiones, rayos, cristales, onomatopeyas, partículas, luces, cámara y calidad automática.
- `src/render.js`: escena y bucle del juego; convierte cada evento de las reglas en animación.
- `src/show.js`: portada viva, retratos que hablan, rótulos y pantallas finales.
- `src/ui.js`: menús, controles, mando, opciones y guardado. `src/extra.css`: estilos nuevos.
- `assets/`: tus dos ilustraciones en AVIF, con el mismo aspecto y un peso ocho veces menor.
- `Quirk-Rush_v0.2.0.html` a `Quirk-Rush_v0.5.0.html`: versiones anteriores, para comparar.
- `tools/export-godot.mjs`: pasa el arte y el sonido de esta versión a `godot/assets/`. Después ejecuta `tools/make-trueque.py`, que añade el retrato de Trueque, y `tools/make-arenas.py`, que repone los escenarios, y `tools/sprites.mjs`, que repone los sprites.
- `original/Quirk-Rush_v0.1.0.html`: la primera versión. Aporta el logo, la música, los efectos y las fuentes.

Con Node instalado, desde la carpeta del proyecto:

```sh
node build.mjs                    # genera el HTML a partir de src/
node tools/bot.mjs 60 .4 punos    # un bot juega 60 partidas por configuración y resume el resultado
```

## Licencias de terceros

Las fuentes Jersey 10, Silkscreen y Space Grotesk (SIL OFL 1.1). El motor Godot (MIT). Los textos completos están en `godot/LICENCIAS.txt` y al final de cada HTML.
