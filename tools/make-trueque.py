#!/usr/bin/env python3
"""Dibuja a Trueque y su icono, y los añade a las hojas de sprites de Godot.

    python3 tools/make-trueque.py

Necesita Pillow. Se puede repetir sin duplicar nada; hazlo si vuelves a usar
export-godot.mjs, que reescribe las hojas solo con el arte de la versión web.
"""
import re
from pathlib import Path
from PIL import Image

GODOT = Path(__file__).resolve().parent.parent / "godot"
ATLAS = GODOT / "scripts/view/atlas.gd"
INK = "#0d0c22"


def rgba(color):
    return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


class Brush:
    def __init__(self):
        self.image = Image.new("RGBA", (40, 40))

    def box(self, color, x, y, w, h=1):
        self.image.paste(rgba(color), (x, y, x + w, y + h))

    def rows(self, color, y, spans):
        for i, span in enumerate(spans):
            if span:
                self.box(color, span[0], y + i, span[1] - span[0])

    def outline(self):
        solid = [[self.image.getpixel((x, y))[3] > 0 for x in range(40)] for y in range(40)]
        for y in range(40):
            for x in range(40):
                near = [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]
                if not solid[y][x] and any(0 <= a < 40 and 0 <= b < 40 and solid[b][a] for a, b in near):
                    self.box(INK, x, y, 1)
        return self.image


def portrait(frame):
    """Media melena blanca y media negra, monóculo dorado y abrigo de dos colores."""
    b = Brush()
    # abrigo partido, solapas y broche
    b.rows("#2a2548", 31, [(9, 20), (6, 20), (4, 20), (3, 20), (3, 20), (3, 20), (3, 20), (3, 20), (3, 20)])
    b.rows("#dcd8f2", 31, [(20, 31), (20, 34), (20, 36), (20, 37), (20, 37), (20, 37), (20, 37), (20, 37), (20, 37)])
    b.box("#433c6e", 5, 33, 3, 7)
    b.box("#aaa5cf", 33, 33, 3, 7)
    b.rows("#c6ff5a", 31, [(14, 17), (15, 18), (16, 19), (17, 19)])
    b.rows("#6fae1e", 31, [(23, 26), (22, 25), (21, 24), (21, 23)])
    b.box("#ffd34c", 18, 36, 4, 3)
    b.box("#fff3b0", 18, 36, 2, 1)
    # cuello y melena
    b.box("#b98468", 16, 26, 8, 6)
    b.box("#8f5f4a", 16, 28, 8, 1)
    left = [(15, 20), (12, 20), (10, 20), (9, 20), (8, 20), (7, 20), (7, 20), (6, 20)] + [(6, 20)] * 12 + [(6, 14), (6, 13), (6, 13), (7, 12), (8, 11)]
    b.rows("#2a2548", 3, left)
    b.rows("#fdfbff", 3, [(20, 40 - a) for a, _ in left[:20]] + [(26, 34), (27, 34), (27, 34), (28, 33), (29, 32)])
    b.rows("#574f8c", 4, [(14, 18), (12, 16), (10, 14), (9, 12), (9, 11), (8, 10), (8, 10)])
    b.rows("#c4c2e0", 8, [(31, 33), (31, 33), (31, 34), (31, 34), (31, 34), (31, 34), (31, 34), (31, 34), (31, 34), (31, 34), (31, 34), (31, 34)])
    # cara
    b.rows("#e6b595", 10, [(15, 25), (13, 27), (12, 28), (11, 29), (11, 29), (11, 29), (11, 29), (11, 29), (11, 29), (11, 29), (11, 29), (11, 29), (12, 28), (12, 28), (13, 27), (14, 26), (16, 24)])
    b.rows("#c48f72", 19, [(27, 29), (27, 29), (26, 29), (26, 28), (25, 28), (23, 27), (20, 26), (18, 24)])
    b.rows("#2a2548", 9, [(13, 20), (12, 19), (11, 17), (11, 15), (11, 13)])
    b.rows("#fdfbff", 9, [(20, 27), (21, 28), (23, 29), (25, 29), (27, 29)])
    # ojos, monóculo y boca
    b.box("#2a2548", 12, 14, 6)
    b.box("#8d89b5", 22, 13, 6)
    if frame == "blink":
        b.box(INK, 13, 18, 4)
    else:
        b.box("#fffdf1", 13, 16, 4, 3)
        b.box("#6fae1e", 14, 16, 2, 3)
        b.box(INK, 13, 15, 4)
    b.rows("#ffd34c", 14, [(23, 27), (22, 28), (21, 29), (21, 29), (21, 29), (21, 29), (22, 28), (23, 27)])
    b.rows("#e6b595" if frame == "blink" else "#e8ffc0", 15, [(23, 27), (22, 28), (22, 28), (22, 28), (22, 28), (23, 27)])
    if frame == "blink":
        b.box(INK, 23, 18, 4)
    else:
        b.box("#6fae1e", 24, 16, 2, 3)
        b.box("#ffffff", 22, 16, 1, 2)
    b.box("#ffd34c", 28, 21, 1, 3)
    b.box("#ffd34c", 29, 24, 1, 5)
    b.box("#c48f72", 19, 19, 2, 2)
    if frame == "talk":
        b.box("#5a1c3a", 16, 23, 7, 3)
        b.box("#fffdf1", 17, 23, 5)
    else:
        b.box("#8a2747", 16, 23, 7)
        b.box("#8a2747", 23, 22, 1)
    # lo que da sube y lo que quita baja
    b.rows("#c6ff5a", 14, [(1, 3), (0, 4), (1, 3), (1, 3), (1, 3)])
    b.rows("#6fae1e", 20, [(37, 39), (37, 39), (37, 39), (36, 40), (37, 39)])
    return b.outline()


SWAP = """
................
..........##....
..........####..
.#############..
.##############.
.#############..
..........####..
..........##....
....##..........
..####..........
..#############.
.##############.
..#############.
..####..........
....##..........
................
"""


def icon():
    out = Image.new("RGBA", (16, 16))
    for y, row in enumerate(SWAP.split()):
        for x, c in enumerate(row):
            if c == "#":
                out.putpixel((x, y), (255, 255, 255, 255))
    return out


def place(sheet, names, name, tile, columns):
    """Sitio de `name` en la hoja; la agranda y la apunta en el atlas si es nuevo."""
    text = ATLAS.read_text(encoding="utf8")
    line = re.search(rf"const {names}: Array\[StringName\] = \[(.*)\]", text)
    ids = re.findall(r'&"(\w+)"', line[1])
    if name not in ids:
        ids.append(name)
        listed = ", ".join(f'&"{i}"' for i in ids)
        ATLAS.write_text(text.replace(line[0], f"const {names}: Array[StringName] = [{listed}]"), encoding="utf8")
    i = ids.index(name)
    path = GODOT / "assets/sprites" / sheet
    old = Image.open(path).convert("RGBA")
    grown = Image.new("RGBA", (old.width, max(old.height, (i // columns + 1) * tile)))
    grown.paste(old)
    return path, grown, (i % columns * tile, i // columns * tile)


path, sheet, at = place("portraits.png", "FACES", "trueque", 40, 1)
for n, frame in enumerate(["", "talk", "blink"]):
    sheet.paste(portrait(frame), (n * 40, at[1]))
sheet.save(path, optimize=True)
path, sheet, at = place("icons.png", "ICONS", "swap", 16, 8)
sheet.paste(icon(), at)
sheet.save(path, optimize=True)
print("Trueque añadida a", GODOT / "assets/sprites")
