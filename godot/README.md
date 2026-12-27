# Quirk Rush en Godot

Proyecto para **Godot 4.8** (GDScript, renderizador Compatibility). Ábrelo desde el editor con *Importar* → `godot/project.godot` y pulsa F5.

La primera vez saldrán unos errores rojos sobre las fuentes y `theme.tres`: el tema se lee antes de que terminen de importarse. Cierra el proyecto, vuelve a abrirlo y desaparecen.

## Dónde tocar cada cosa

| Quiero cambiar… | Archivo |
| --- | --- |
| Dones, enemigos, mejoras, misiones, aliados, técnicas, amuletos, juramentos, tratos, precios y textos | `resources/catalog.tres`, desde el inspector |
| Colores, fuentes y botones de los menús | `resources/theme.tres` |
| Una pantalla | `scenes/ui/` y su script en `scripts/ui/` |
| Controles | Proyecto → Configuración → Mapa de entrada |
| Cómo ataca cada estilo y cada técnica | `scripts/core/arsenal.gd` |
| Reglas del combate y salas | `scripts/core/` |
| Animaciones y efectos | `scripts/view/` |
| Luces, reflejos y fondo de cada zona | `scripts/view/scenery.gd` y, para lo que se mueve, `scripts/view/ambience.gd` |
| Ondas de choque, charcos, rayos y resplandor | `shaders/` |
| Los escenarios | `art/arenas/` y `tools/make-arenas.py` |
| Sprites | `art/sprites/`, con Aseprite ([guía](../art/sprites/README.md)) |
| Música y efectos de sonido | `assets/audio/` |

## Cómo está organizado

- `scripts/core/`: las reglas. No conocen la pantalla, así que se pueden probar sin gráficos. Avanzan a 120 pasos por segundo y avisan de lo que pasa con eventos.
- `scripts/data/`: los tipos de recurso que rellenan el catálogo.
- `scripts/view/`: la arena. Lee el estado de la partida y convierte cada evento en animación.
- `scripts/ui/`: menús y marcadores. Avisan con señales y no se conocen entre sí.
- `scripts/app/`: `main.gd` dirige las pantallas y el reloj; el resto es progreso, carrera, controles y avisos.
- `autoload/`: `Log`, `Save` y `Sound`.

Reglas del proyecto, tomadas de las guías de Godot de [MonkeyMode](https://github.com/AidenKim923/MonkeyMode): llamar hacia abajo y avisar hacia arriba con señales, nada de rutas `../`, tipos en todas partes, datos en recursos y probar antes de afirmar.

## Pruebas

```sh
godot --path godot --headless -s tests/rules.gd                               # reglas, progreso y guardado
godot --path godot --headless --fixed-fps 60 -s tests/play.gd -- prisma 2     # un bot juega 2 partidas en el juego real
godot --path godot --headless -s tests/balance.gd -- 40 0.7 punos 4           # victorias por nivel de base
godot --path godot --headless -s tests/balance.gd -- 40 0.7 punos 0 martillo 1  # lo mismo con una técnica
```

En `balance.gd`, el estilo, el plan (de 0 a 4), la técnica y su rango son opcionales: con ellos puedes lanzar varias mediciones a la vez.

Las pruebas guardan en `user://pruebas` y no tocan tu partida.

## Exportar

Están preparados Web, Windows y Linux en `export_presets.cfg`; el editor te pedirá descargar las plantillas la primera vez. Para juntar la versión web en un solo HTML:

```sh
mkdir -p godot/build/web
godot --path godot --headless --export-release Web
node tools/pack-godot-web.mjs godot/build/web Quirk-Rush_v0.9.1.html
```

Con la plantilla oficial el HTML ocupa unos 21 MB. El publicado ocupa 12 MB porque usa un motor recortado, el mismo que lleva dentro el de la v0.6.0.
