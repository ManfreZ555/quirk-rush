# Sprites editables

Los dibujos del juego en formato [Aseprite](https://www.aseprite.org). Edítalos aquí y no en `godot/assets/sprites/`: esas hojas PNG se generan a partir de estos archivos.

1. Abre un archivo, cambia lo que quieras y guarda.
2. Ejecuta `node tools/sprites.mjs`. Si no encuentra Aseprite, escribe su ruta detrás: `node tools/sprites.mjs "C:/ruta/Aseprite.exe"`.
3. Abre el proyecto en Godot o pulsa F5: ya usa los dibujos nuevos.

| Archivo | Qué contiene | Cómo está organizado |
| --- | --- | --- |
| `piezas.aseprite` | Cabezas, brazos, piernas y armas de héroes, aliados y robots | Un solo dibujo y una paleta por fotograma: 12 trajes, cada uno normal, élite y congelado. Cada pieza es un recorte con su nombre |
| `retratos.aseprite` | Las caras de los mentores, de Prisma y de Trueque | Una etiqueta por personaje: quieto, hablando y parpadeando |
| `explosiones.aseprite` | Las explosiones | Una etiqueta de 13 fotogramas por animación, dos por color |
| `publico.aseprite` | El público del Festival | Dos fotogramas |
| `iconos.aseprite` | Los iconos de dones, controles y menús | Un recorte de 16 × 16 por icono |

En `piezas.aseprite` los fotogramas están enlazados: retocas una pieza una vez y cambia en los 36 trajes. Para cambiar solo los colores de un traje, ve a su fotograma y edita la paleta. La capa `furia` son las grietas del Titán en su segunda fase, en `cenit_furia` y `cenit_furia_b`.

![El Titán: normal, enfurecido y el latido de las grietas](../../docs/titan.png)

No muevas los recortes ni cambies su tamaño: el juego busca cada pieza en ese sitio (`godot/scripts/view/atlas.gd`). Los trozos que suelta un robot al romperse salen de otra hoja, `foes.png`, que no está aquí.

La licencia de Aseprite no deja repartir el programa, así que no lo subas a este repositorio.
